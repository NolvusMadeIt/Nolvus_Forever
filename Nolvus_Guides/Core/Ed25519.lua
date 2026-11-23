-- Nolvus Guides: Ed25519 signature check (RFC 8032), pure Lua 5.1.
-- Only verification is here; the private key never exists in the addon.
-- Written for the Nolvus tester unlock. The field and scalar arithmetic
-- follow the public-domain TweetNaCl layout (16 limbs of 16 bits held in
-- doubles, so every product stays exact below 2^53); SHA-512 runs on
-- 32-bit halves through WoW's bit library. Checked against the RFC 8032
-- test vectors and against Node's crypto (tools/test_ed25519.sh).
--
-- Ed25519.Verify(sig64, msg, pub32[, tick]) -> true/false
-- tick() is optional; it is called between heavy steps so a caller can
-- spread the work over frames inside a coroutine.

local _, ns = ...
ns = ns or {}

local bit = bit or bit32
local band, bor, bxor, bnot, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.bnot, bit.rshift, bit.lshift
local floor = math.floor
local byte, char, sub, concat = string.byte, string.char, string.sub, table.concat
local M32 = 4294967296

---------------------------------------------------------------------------
-- SHA-512 (FIPS 180-4)
---------------------------------------------------------------------------
local K = {
	0x428a2f98, 0xd728ae22, 0x71374491, 0x23ef65cd,
	0xb5c0fbcf, 0xec4d3b2f, 0xe9b5dba5, 0x8189dbbc,
	0x3956c25b, 0xf348b538, 0x59f111f1, 0xb605d019,
	0x923f82a4, 0xaf194f9b, 0xab1c5ed5, 0xda6d8118,
	0xd807aa98, 0xa3030242, 0x12835b01, 0x45706fbe,
	0x243185be, 0x4ee4b28c, 0x550c7dc3, 0xd5ffb4e2,
	0x72be5d74, 0xf27b896f, 0x80deb1fe, 0x3b1696b1,
	0x9bdc06a7, 0x25c71235, 0xc19bf174, 0xcf692694,
	0xe49b69c1, 0x9ef14ad2, 0xefbe4786, 0x384f25e3,
	0x0fc19dc6, 0x8b8cd5b5, 0x240ca1cc, 0x77ac9c65,
	0x2de92c6f, 0x592b0275, 0x4a7484aa, 0x6ea6e483,
	0x5cb0a9dc, 0xbd41fbd4, 0x76f988da, 0x831153b5,
	0x983e5152, 0xee66dfab, 0xa831c66d, 0x2db43210,
	0xb00327c8, 0x98fb213f, 0xbf597fc7, 0xbeef0ee4,
	0xc6e00bf3, 0x3da88fc2, 0xd5a79147, 0x930aa725,
	0x06ca6351, 0xe003826f, 0x14292967, 0x0a0e6e70,
	0x27b70a85, 0x46d22ffc, 0x2e1b2138, 0x5c26c926,
	0x4d2c6dfc, 0x5ac42aed, 0x53380d13, 0x9d95b3df,
	0x650a7354, 0x8baf63de, 0x766a0abb, 0x3c77b2a8,
	0x81c2c92e, 0x47edaee6, 0x92722c85, 0x1482353b,
	0xa2bfe8a1, 0x4cf10364, 0xa81a664b, 0xbc423001,
	0xc24b8b70, 0xd0f89791, 0xc76c51a3, 0x0654be30,
	0xd192e819, 0xd6ef5218, 0xd6990624, 0x5565a910,
	0xf40e3585, 0x5771202a, 0x106aa070, 0x32bbd1b8,
	0x19a4c116, 0xb8d2d0c8, 0x1e376c08, 0x5141ab53,
	0x2748774c, 0xdf8eeb99, 0x34b0bcb5, 0xe19b48a8,
	0x391c0cb3, 0xc5c95a63, 0x4ed8aa4a, 0xe3418acb,
	0x5b9cca4f, 0x7763e373, 0x682e6ff3, 0xd6b2b8a3,
	0x748f82ee, 0x5defb2fc, 0x78a5636f, 0x43172f60,
	0x84c87814, 0xa1f0ab72, 0x8cc70208, 0x1a6439ec,
	0x90befffa, 0x23631e28, 0xa4506ceb, 0xde82bde9,
	0xbef9a3f7, 0xb2c67915, 0xc67178f2, 0xe372532b,
	0xca273ece, 0xea26619c, 0xd186b8c7, 0x21c0c207,
	0xeada7dd6, 0xcde0eb1e, 0xf57d4f7f, 0xee6ed178,
	0x06f067aa, 0x72176fba, 0x0a637dc5, 0xa2c898a6,
	0x113f9804, 0xbef90dae, 0x1b710b35, 0x131c471b,
	0x28db77f5, 0x23047d84, 0x32caab7b, 0x40c72493,
	0x3c9ebe0a, 0x15c9bebc, 0x431d67c4, 0x9c100d4c,
	0x4cc5d4be, 0xcb3e42b6, 0x597f299c, 0xfc657e2a,
	0x5fcb6fab, 0x3ad6faec, 0x6c44198c, 0x4a475817,
}
local H0 = { 0x6a09e667, 0xf3bcc908, 0xbb67ae85, 0x84caa73b, 0x3c6ef372, 0xfe94f82b, 0xa54ff53a, 0x5f1d36f1, 0x510e527f, 0xade682d1, 0x9b05688c, 0x2b3e6c1f, 0x1f83d9ab, 0xfb41bd6b, 0x5be0cd19, 0x137e2179 }

local function u32(x) return x % M32 end

local function sha512(msg)
	local len = #msg
	local pad = 128 - ((len + 17) % 128)
	if pad == 128 then pad = 0 end
	local bits = len * 8
	local tail = { "\128", string.rep("\0", pad), string.rep("\0", 8) }
	for i = 7, 0, -1 do tail[#tail + 1] = char(floor(bits / 2 ^ (i * 8)) % 256) end
	msg = msg .. concat(tail)
	local h = {}
	for i = 1, 16 do h[i] = H0[i] end
	local wh, wl = {}, {}
	for pos = 1, #msg, 128 do
		for i = 0, 15 do
			local a, b, c, d = byte(msg, pos + i * 8, pos + i * 8 + 3)
			local e, f, g, k = byte(msg, pos + i * 8 + 4, pos + i * 8 + 7)
			wh[i] = ((a * 256 + b) * 256 + c) * 256 + d
			wl[i] = ((e * 256 + f) * 256 + g) * 256 + k
		end
		for i = 16, 79 do
			-- s0 = rotr1 ^ rotr8 ^ shr7 of w[i-15]
			local xh, xl = wh[i - 15], wl[i - 15]
			local s0h = bxor(bor(rshift(xh, 1), lshift(xl, 31)), bor(rshift(xh, 8), lshift(xl, 24)), rshift(xh, 7))
			local s0l = bxor(bor(rshift(xl, 1), lshift(xh, 31)), bor(rshift(xl, 8), lshift(xh, 24)), bor(rshift(xl, 7), lshift(xh, 25)))
			-- s1 = rotr19 ^ rotr61 ^ shr6 of w[i-2]
			xh, xl = wh[i - 2], wl[i - 2]
			local s1h = bxor(bor(rshift(xh, 19), lshift(xl, 13)), bor(rshift(xl, 29), lshift(xh, 3)), rshift(xh, 6))
			local s1l = bxor(bor(rshift(xl, 19), lshift(xh, 13)), bor(rshift(xh, 29), lshift(xl, 3)), bor(rshift(xl, 6), lshift(xh, 26)))
			local lo = u32(wl[i - 16]) + u32(s0l) + u32(wl[i - 7]) + u32(s1l)
			local hi = u32(wh[i - 16]) + u32(s0h) + u32(wh[i - 7]) + u32(s1h) + floor(lo / M32)
			wh[i], wl[i] = hi % M32, lo % M32
		end
		local ah, al, bh, bl, ch, cl, dh, dl = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
		local eh, el, fh, fl, gh, gl, hh, hl = h[9], h[10], h[11], h[12], h[13], h[14], h[15], h[16]
		for i = 0, 79 do
			-- S1 = rotr14 ^ rotr18 ^ rotr41 of e
			local S1h = bxor(bor(rshift(eh, 14), lshift(el, 18)), bor(rshift(eh, 18), lshift(el, 14)), bor(rshift(el, 9), lshift(eh, 23)))
			local S1l = bxor(bor(rshift(el, 14), lshift(eh, 18)), bor(rshift(el, 18), lshift(eh, 14)), bor(rshift(eh, 9), lshift(el, 23)))
			local chh = bxor(band(eh, fh), band(bnot(eh), gh))
			local chl = bxor(band(el, fl), band(bnot(el), gl))
			local t1l = u32(hl) + u32(S1l) + u32(chl) + K[i * 2 + 2] + wl[i]
			local t1h = u32(hh) + u32(S1h) + u32(chh) + K[i * 2 + 1] + wh[i] + floor(t1l / M32)
			t1l, t1h = t1l % M32, t1h % M32
			-- S0 = rotr28 ^ rotr34 ^ rotr39 of a
			local S0h = bxor(bor(rshift(ah, 28), lshift(al, 4)), bor(rshift(al, 2), lshift(ah, 30)), bor(rshift(al, 7), lshift(ah, 25)))
			local S0l = bxor(bor(rshift(al, 28), lshift(ah, 4)), bor(rshift(ah, 2), lshift(al, 30)), bor(rshift(ah, 7), lshift(al, 25)))
			local mjh = bxor(band(ah, bh), band(ah, ch), band(bh, ch))
			local mjl = bxor(band(al, bl), band(al, cl), band(bl, cl))
			local t2l = u32(S0l) + u32(mjl)
			local t2h = u32(S0h) + u32(mjh) + floor(t2l / M32)
			t2l = t2l % M32
			hh, hl, gh, gl, fh, fl = gh, gl, fh, fl, eh, el
			local nel = u32(dl) + t1l
			eh, el = (u32(dh) + t1h + floor(nel / M32)) % M32, nel % M32
			dh, dl, ch, cl, bh, bl = ch, cl, bh, bl, ah, al
			local nal = t1l + t2l
			ah, al = (t1h + t2h + floor(nal / M32)) % M32, nal % M32
		end
		local v = { ah, al, bh, bl, ch, cl, dh, dl, eh, el, fh, fl, gh, gl, hh, hl }
		for i = 1, 16, 2 do
			local lo = h[i + 1] + u32(v[i + 1])
			h[i] = (h[i] + u32(v[i]) + floor(lo / M32)) % M32
			h[i + 1] = lo % M32
		end
	end
	local out = {}
	for i = 1, 16 do
		local x = h[i]
		out[i] = char(floor(x / 16777216) % 256, floor(x / 65536) % 256, floor(x / 256) % 256, x % 256)
	end
	return concat(out)
end

---------------------------------------------------------------------------
-- Field GF(2^255 - 19): 16 limbs of 16 bits, little-endian, indices 1..16
---------------------------------------------------------------------------
local function gf(v)
	local r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	if v then r[1] = v end
	return r
end
local function cpy(o, a) for i = 1, 16 do o[i] = a[i] end end

local function car(o)
	for i = 1, 16 do
		local c = floor(o[i] / 65536)
		o[i] = o[i] - c * 65536
		if i < 16 then o[i + 1] = o[i + 1] + c else o[1] = o[1] + 38 * c end
	end
end
local function A(o, a, b) for i = 1, 16 do o[i] = a[i] + b[i] end end
local function Z(o, a, b) for i = 1, 16 do o[i] = a[i] - b[i] end end

local T = {}
for i = 1, 31 do T[i] = 0 end
local function M(o, a, b)
	local t = T
	for i = 1, 31 do t[i] = 0 end
	for i = 1, 16 do
		local ai = a[i]
		if ai ~= 0 then
			for j = 1, 16 do t[i + j - 1] = t[i + j - 1] + ai * b[j] end
		end
	end
	for i = 1, 15 do t[i] = t[i] + 38 * t[i + 16] end
	for i = 1, 16 do o[i] = t[i] end
	car(o); car(o)
end
local function S(o, a) M(o, a, a) end

local function inv(o, x)
	local c = gf(); cpy(c, x)
	for a = 253, 0, -1 do
		S(c, c)
		if a ~= 2 and a ~= 4 then M(c, c, x) end
	end
	cpy(o, c)
end
local function pow2523(o, x)
	local c = gf(); cpy(c, x)
	for a = 250, 0, -1 do
		S(c, c)
		if a ~= 1 then M(c, c, x) end
	end
	cpy(o, c)
end

local P = { 0xffed, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff,
	0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0x7fff }
-- Canonical 32-byte little-endian encoding of a field element.
local function pack(n)
	local t = gf(); cpy(t, n)
	car(t); car(t); car(t)
	for _ = 1, 2 do -- value < 2^256 < 3p, so at most two subtractions of p
		local m, borrow = {}, 0
		for i = 1, 16 do
			local d = t[i] - P[i] - borrow
			if d < 0 then d = d + 65536; borrow = 1 else borrow = 0 end
			m[i] = d
		end
		if borrow == 0 then t = m end
	end
	local out = {}
	for i = 1, 16 do out[i] = char(t[i] % 256, floor(t[i] / 256)) end
	return concat(out)
end
local function unpack(s)
	local o = gf()
	for i = 1, 16 do
		local lo, hi = byte(s, 2 * i - 1, 2 * i)
		o[i] = lo + 256 * hi
	end
	o[16] = o[16] % 32768
	return o
end
local function parity(a) return byte(pack(a), 1) % 2 end

---------------------------------------------------------------------------
-- Curve constants, derived at load instead of pasted
---------------------------------------------------------------------------
local gf0, gf1 = gf(0), gf(1)
local D, D2, I = gf(), gf(), gf()
do
	local t = gf(121666); inv(t, t)
	M(D, t, gf(121665)); Z(D, gf0, D)       -- d = -121665/121666
	A(D2, D, D); car(D2)
	-- I = sqrt(-1) = 2^((p-1)/4); (p-1)/4 = 2^253 - 5: bits 252..0 set except bit 2
	local r, two = gf(1), gf(2)
	for b = 252, 0, -1 do
		S(r, r)
		if b ~= 2 then M(r, r, two) end
	end
	cpy(I, r)
end

---------------------------------------------------------------------------
-- Points in extended coordinates {X, Y, Z, T}
---------------------------------------------------------------------------
local ta, tb, tc, td, te, tf, tg, th, tt = gf(), gf(), gf(), gf(), gf(), gf(), gf(), gf(), gf()
local function padd(p, q) -- p = p + q (complete formula, also used for doubling)
	Z(ta, p[2], p[1]); Z(tt, q[2], q[1]); M(ta, ta, tt)
	A(tb, p[1], p[2]); A(tt, q[1], q[2]); M(tb, tb, tt)
	M(tc, p[4], q[4]); M(tc, tc, D2)
	M(td, p[3], q[3]); A(td, td, td)
	Z(te, tb, ta); Z(tf, td, tc); A(tg, td, tc); A(th, tb, ta)
	M(p[1], te, tf); M(p[2], th, tg); M(p[3], tg, tf); M(p[4], te, th)
end
local function pcopy(p)
	local r = { gf(), gf(), gf(), gf() }
	for k = 1, 4 do cpy(r[k], p[k]) end
	return r
end
local function encode(p)
	local zi, tx, ty = gf(), gf(), gf()
	inv(zi, p[3]); M(tx, p[1], zi); M(ty, p[2], zi)
	local s = pack(ty)
	local last = byte(s, 32) + 128 * parity(tx)
	return sub(s, 1, 31) .. char(last)
end
-- Decode a 32-byte point; nil when it is not a valid canonical point.
local function decode(s)
	if #s ~= 32 then return nil end
	local y = unpack(s)
	local sign = floor(byte(s, 32) / 128)
	if pack(y) ~= sub(s, 1, 31) .. char(byte(s, 32) % 128) then return nil end -- y >= p
	local num, den, den2, den4, den6, t, chk, x = gf(), gf(), gf(), gf(), gf(), gf(), gf(), gf()
	S(num, y); M(den, num, D); Z(num, num, gf1); A(den, gf1, den)    -- u = y^2-1, v = d*y^2+1
	S(den2, den); S(den4, den2); M(den6, den4, den2); M(t, den6, num); M(t, t, den)
	pow2523(t, t); M(t, t, num); M(t, t, den); M(t, t, den); M(x, t, den)
	S(chk, x); M(chk, chk, den)
	if pack(chk) ~= pack(num) then M(x, x, I) end
	S(chk, x); M(chk, chk, den)
	if pack(chk) ~= pack(num) then return nil end
	local xp = pack(x)
	if xp == pack(gf0) and sign == 1 then return nil end
	if parity(x) ~= sign then Z(x, gf0, x) end
	local tt2 = gf(); M(tt2, x, y)
	return { x, y, gf(1), tt2 }
end

local function hexbytes(h) return (h:gsub("%x%x", function(c) return char(tonumber(c, 16)) end)) end
local BASE = decode(hexbytes("5866666666666666666666666666666666666666666666666666666666666666"))

---------------------------------------------------------------------------
-- Scalars mod L = 2^252 + 27742317777372353535851937790883648493
---------------------------------------------------------------------------
local L = { 0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10 }
-- 64 little-endian bytes -> 32-byte array (0-based) reduced mod L.
local function modL(h)
	local x = {}
	for i = 0, 63 do x[i] = byte(h, i + 1) end
	for i = 63, 32, -1 do
		local carry, j = 0, i - 32
		while j < i - 12 do
			x[j] = x[j] + carry - 16 * x[i] * L[j - (i - 32) + 1]
			carry = floor((x[j] + 128) / 256)
			x[j] = x[j] - carry * 256
			j = j + 1
		end
		x[j] = x[j] + carry
		x[i] = 0
	end
	local carry = 0
	for j = 0, 31 do
		x[j] = x[j] + carry - floor(x[31] / 16) * L[j + 1]
		carry = floor(x[j] / 256)
		x[j] = x[j] % 256
	end
	for j = 0, 31 do x[j] = x[j] - carry * L[j + 1] end
	local r = {}
	for i = 0, 31 do
		x[i + 1] = (x[i + 1] or 0) + floor(x[i] / 256)
		r[i] = x[i] % 256
	end
	return r
end
local function lessThanL(s) -- s: 32-byte string, little-endian
	for i = 32, 1, -1 do
		local a, b = byte(s, i), L[i]
		if a < b then return true elseif a > b then return false end
	end
	return false
end

---------------------------------------------------------------------------
-- Verify: accept iff encode([S]B - [h]A) == R, with S < L and A, R valid.
---------------------------------------------------------------------------
local function verify(sig, msg, pub, tick)
	if type(sig) ~= "string" or type(pub) ~= "string" or #sig ~= 64 or #pub ~= 32 then return false end
	local Rs, Ss = sub(sig, 1, 32), sub(sig, 33, 64)
	if not lessThanL(Ss) then return false end
	local Ap = decode(pub)
	if not Ap or not decode(Rs) then return false end
	if tick then tick() end
	local h = modL(sha512(Rs .. pub .. msg))
	-- -A
	Z(Ap[1], gf0, Ap[1]); Z(Ap[4], gf0, Ap[4])
	local BA = pcopy(BASE); padd(BA, Ap)
	local Q = { gf(0), gf(1), gf(1), gf(0) }
	for i = 255, 0, -1 do
		padd(Q, Q)
		local bi = floor(i / 8)
		local sb = floor(byte(Ss, bi + 1) / 2 ^ (i % 8)) % 2
		local hb = floor(h[bi] / 2 ^ (i % 8)) % 2
		if sb == 1 and hb == 1 then padd(Q, BA)
		elseif sb == 1 then padd(Q, BASE)
		elseif hb == 1 then padd(Q, Ap) end
		if tick and i % 16 == 0 then tick() end
	end
	return encode(Q) == Rs
end

local Ed25519 = { Verify = verify, SHA512 = sha512 }
ns.Ed25519 = Ed25519
return Ed25519
