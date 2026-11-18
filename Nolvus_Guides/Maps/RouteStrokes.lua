local ADDON, ns = ...

local sqrt, ceil, min, max, abs, cos, sin = math.sqrt, math.ceil, math.min, math.max, math.abs, math.cos, math.sin

local Strokes = {}
ns.RouteStrokes = Strokes

local THICKNESS, DOT, RIM, SPACING = 2, 4, 1, 9
local SMALL_DOT, SMALL_SPACING = 3, 7
local UNDER_THICKNESS = THICKNESS + 2
local LATER_ALPHA = 0.4
local STOP_GAP = 2
local DOT_ART = 64 / 42
local LIMIT = 4096
local BOW = 0.2
local CURVE_STEPS = 12

Strokes.THICKNESS, Strokes.DOT, Strokes.RIM, Strokes.SPACING = THICKNESS, DOT, RIM, SPACING
Strokes.SMALL_DOT, Strokes.SMALL_SPACING, Strokes.STOP_GAP = SMALL_DOT, SMALL_SPACING, STOP_GAP
Strokes.LATER_ALPHA, Strokes.DOT_ART, Strokes.LIMIT = LATER_ALPHA, DOT_ART, LIMIT

function Strokes.New(limit)
	return {
		n = 0, limit = min(limit or LIMIT, LIMIT),
		x1 = {}, y1 = {}, x2 = {}, y2 = {}, ux = {}, uy = {},
		width = {}, under = {}, alpha = {}, color = {}, dot = {},
	}
end

local function push(path, c, wx, wy)
	local n = path.n + 1
	path.n, path.c[n], path.x[n], path.y[n] = n, c, wx, wy
end

local function trackOf(tracks, a, b)
	local from = tracks and a and b and tracks[a]
	return from and from[b]
end

local function cutCorners(path)
	for _ = 1, 3 do
		local n, c, x, y = path.n, path.c, path.x, path.y
		if n < 3 then return end
		local nc, nx, ny = { c[1] }, { x[1] }, { y[1] }
		local k = 1
		for i = 2, n - 1 do
			if c[i - 1] == c[i] and c[i + 1] == c[i] then
				nc[k + 1], nx[k + 1], ny[k + 1] = c[i], x[i] * 0.75 + x[i - 1] * 0.25, y[i] * 0.75 + y[i - 1] * 0.25
				nc[k + 2], nx[k + 2], ny[k + 2] = c[i], x[i] * 0.75 + x[i + 1] * 0.25, y[i] * 0.75 + y[i + 1] * 0.25
				k = k + 2
			else
				nc[k + 1], nx[k + 1], ny[k + 1] = c[i], x[i], y[i]
				k = k + 1
			end
		end
		nc[k + 1], nx[k + 1], ny[k + 1] = c[n], x[n], y[n]
		path.n, path.c, path.x, path.y = k + 1, nc, nx, ny
	end
end

function Strokes.Path(kind, pts, later, tracks, nodes)
	local path = { kind = kind, n = 0, c = {}, x = {}, y = {}, later = later and true or false }
	for i = 1, #pts do
		local p = pts[i]
		local track = kind == "flight" and i > 1 and nodes and trackOf(tracks, nodes[i - 1], nodes[i])
		if track and p[1] == pts[i - 1][1] then
			for k = 3, #track - 3, 2 do push(path, p[1], track[k], track[k + 1]) end
		end
		push(path, p[1], p[2], p[3])
	end
	if kind == "flight" then cutCorners(path) end
	return path
end

---------------------------------------------------------------------------
-- The pen: one drawing at a time.
---------------------------------------------------------------------------

local out, limit
local scale, width, height, dot, spacing, walked
local fade
local circles, circleCount, near = {}, 0, {}

local function Begin(buffer, viewScale, small)
	out, scale, limit = buffer, viewScale, buffer.limit or LIMIT
	out.n = 0
	dot, spacing = small and SMALL_DOT or DOT, small and SMALL_SPACING or SPACING
	walked, fade, circleCount = 0, 1, 0
end

local function Stroke(x1, y1, x2, y2, color, isDot)
	local n = out.n
	if n >= limit then return end
	n = n + 1
	out.n = n
	local ux, uy = 0, 0
	if isDot then
		local length = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		ux, uy = (x2 - x1) / length * RIM * DOT_ART / scale, (y2 - y1) / length * RIM * DOT_ART / scale
	end
	out.x1[n], out.y1[n], out.x2[n], out.y2[n], out.ux[n], out.uy[n] = x1, y1, x2, y2, ux, uy
	out.width[n] = (isDot and dot * DOT_ART or THICKNESS) / scale
	out.under[n] = (isDot and (dot + RIM * 2) * DOT_ART or UNDER_THICKNESS) / scale
	out.alpha[n], out.color[n], out.dot[n] = fade, color, isDot or false
end

local function ClipAxis(start, delta, low, high, minimum, maximum)
	if delta == 0 then
		if start < minimum or start > maximum then return nil end
	else
		local a, b = (minimum - start) / delta, (maximum - start) / delta
		low, high = max(low, min(a, b)), min(high, max(a, b))
	end
	if low < high then return low, high end
end

local function Near(x1, y1, x2, y2)
	local count = 0
	local dx, dy = x2 - x1, y2 - y1
	local lengthSquared = dx * dx + dy * dy
	for i = 1, circleCount, 3 do
		local cx, cy, reach = circles[i], circles[i + 1], circles[i + 2]
		local t = max(0, min(1, ((cx - x1) * dx + (cy - y1) * dy) / lengthSquared))
		local ex, ey = x1 + t * dx - cx, y1 + t * dy - cy
		if ex * ex + ey * ey < reach * reach then
			near[count + 1], near[count + 2], near[count + 3] = cx, cy, reach
			count = count + 3
		end
	end
	return count
end

local function Clear(count, x, y)
	for i = 1, count, 3 do
		local dx, dy = x - near[i], y - near[i + 1]
		if dx * dx + dy * dy < near[i + 2] * near[i + 2] then return false end
	end
	return true
end

local function Circle(x, y, radius)
	circles[circleCount + 1], circles[circleCount + 2] = x, y
	circles[circleCount + 3] = radius + (STOP_GAP + dot / 2 + RIM) / scale
	circleCount = circleCount + 3
end

local function Segment(x1, y1, x2, y2, low, high, color, dashed)
	local dx, dy = x2 - x1, y2 - y1
	local length = sqrt(dx * dx + dy * dy) * scale
	if length == 0 then return end
	if not dashed then
		walked = 0
		if low then Stroke(x1 + low * dx, y1 + low * dy, x1 + high * dx, y1 + high * dy, color) end
		return
	end
	local start = walked
	walked = start + length
	if not low then return end
	local half = dot * DOT_ART / 2 / length
	local first = ceil((start + low * length - 0.001) / spacing) * spacing - start
	local count = Near(x1, y1, x2, y2)
	for distance = first, high * length - 0.001, spacing do
		local t = distance / length
		if count == 0 or Clear(count, x1 + t * dx, y1 + t * dy) then
			Stroke(x1 + (t - half) * dx, y1 + (t - half) * dy, x1 + (t + half) * dx, y1 + (t + half) * dy, color, true)
		end
	end
end

local function Line(x1, y1, x2, y2, color, dashed)
	local reach = dot / 2 + RIM
	local mx = dashed and reach / scale / width or 0
	local my = dashed and reach / scale / height or 0
	local low, high = ClipAxis(x1, x2 - x1, 0, 1, mx, 1 - mx)
	if low then low, high = ClipAxis(y1, y2 - y1, low, high, my, 1 - my) end
	Segment(x1 * width, -y1 * height, x2 * width, -y2 * height, low, high, color, dashed)
end

local function Crossing(ax, ay, bx, by, color, line)
	local dx, dy = bx - ax, by - ay
	local side = dx < 0 and -1 or 1
	local cx, cy = (ax + bx) / 2 + dy * side * BOW, (ay + by) / 2 - dx * side * BOW
	local px, py = ax, ay
	for step = 1, CURVE_STEPS do
		local t = step / CURVE_STEPS
		local x = (1 - t) ^ 2 * ax + 2 * (1 - t) * t * cx + t ^ 2 * bx
		local y = (1 - t) ^ 2 * ay + 2 * (1 - t) * t * cy + t ^ 2 * by
		line(px, py, x, y, color)
		px, py = x, y
	end
end

local function bows(path)
	return path.n == 2 and (path.kind == "boat" or path.kind == "zeppelin")
end

local vc, vLeft, vTop, vKx, vKy

local function position(c, wx, wy)
	if c ~= vc then return nil end
	return (wy - vLeft) * vKx, (wx - vTop) * vKy
end

local MapLine = Line

function Strokes.Map(buffer, paths, view)
	Begin(buffer, view.scale, view.small)
	width, height = view.width, view.height
	vc, vLeft, vTop, vKx, vKy = view.c, view.left, view.top, view.kx, view.ky
	if not (vc and width > 0 and height > 0) then return end
	local marks = view.marks
	for i = 1, (view.markCount or 0) * 3, 3 do
		Circle(marks[i] * width, -marks[i + 1] * height, marks[i + 2])
	end
	local colors = view.colors
	for p = 1, #paths do
		local path = paths[p]
		local kind = path.kind
		local color = colors[kind]
		if color and kind ~= "hearth" then
			fade = path.later and LATER_ALPHA or 1
			walked = 0
			local dashed = kind == "walk"
			local first = 1
			local px, py, pc
			if p == 1 and view.from then
				first, pc, px, py = view.fromIndex, view.fromC, position(view.fromC, view.fromX, view.fromY)
			end
			if bows(path) then
				local ax, ay = position(path.c[1], path.x[1], path.y[1])
				local bx, by = position(path.c[2], path.x[2], path.y[2])
				if ax and bx then Crossing(ax, ay, bx, by, color, MapLine) end
			else
				local cs, xs, ys = path.c, path.x, path.y
				local n = path.n
				for i = first, n do
					local c = cs[i]
					local x, y = position(c, xs[i], ys[i])
					local short = kind == "flight" and px and x and i < n and c == pc
						and ((x - px) * width) ^ 2 + ((y - py) * height) ^ 2 < (3 / scale) ^ 2
					if not short then
						if px and x and c == pc then Line(px, py, x, y, color, dashed) end
						pc, px, py = c, x, y
					end
				end
			end
		end
	end
	fade = 1
end

local function ClipMinimap(x, y, dx, dy, inset, square)
	if square then
		local low, high = ClipAxis(x, dx, 0, 1, -inset, inset)
		if low then return ClipAxis(y, dy, low, high, -inset, inset) end
		return nil
	end
	local a, b, c = dx * dx + dy * dy, x * dx + y * dy, x * x + y * y - inset * inset
	local discriminant = b * b - a * c
	if a == 0 or discriminant <= 0 then return nil end
	local root = sqrt(discriminant)
	local low, high = max(0, (-b - root) / a), min(1, (-b + root) / a)
	if low < high then return low, high end
end

function Strokes.Project(wx, wy, x, y, radius, cosine, sine)
	local east, north = y - wy, wx - x
	return (east * cosine + north * sine) / radius, (north * cosine - east * sine) / radius
end
local Project = Strokes.Project

local mmSquare, mmInset, mmWithin

local function MinimapSegment(ax, ay, bx, by, color, dashed)
	local low, high = ClipMinimap(ax, ay, bx - ax, by - ay, dashed and mmWithin or mmInset, mmSquare)
	Segment((ax + 1) * width / 2, (ay - 1) * height / 2, (bx + 1) * width / 2, (by - 1) * height / 2, low, high, color, dashed)
end

local function MinimapLine(ax, ay, bx, by, color)
	MinimapSegment(ax, ay, bx, by, color, false)
end

function Strokes.Minimap(buffer, paths, view)
	Begin(buffer, view.scale)
	local x, y, c, radius, facing = view.x, view.y, view.c, view.radius, view.facing
	width, height = view.width, view.height
	local border = UNDER_THICKNESS / scale
	if not (x and c and radius and radius > 0 and width > border and height > border) then return nil end
	local cosine, sine = cos(facing or 0), sin(facing or 0)
	mmSquare = view.square
	mmInset = 1 - border / min(width, height)
	mmWithin = mmInset - (dot + RIM * 2) * DOT_ART / scale / min(width, height)
	local markX, markY
	if view.goalC == c then
		local gx, gy = Project(view.goalX, view.goalY, x, y, radius, cosine, sine)
		if abs(gx) <= 1 and abs(gy) <= 1 and (mmSquare or gx * gx + gy * gy <= 1) then
			markX, markY = gx, gy
			Circle((gx + 1) * width / 2, (gy - 1) * height / 2, view.goalRadius or 0)
		end
	end
	local colors = view.colors
	for p = 1, #paths do
		local path = paths[p]
		local kind = path.kind
		local color = colors[kind]
		if color and kind ~= "hearth" then
			fade = path.later and LATER_ALPHA or 1
			walked = 0
			local dashed = kind == "walk"
			local cs, xs, ys = path.c, path.x, path.y
			if bows(path) then
				if cs[1] == c and cs[2] == c then
					local ax, ay = Project(xs[1], ys[1], x, y, radius, cosine, sine)
					local bx, by = Project(xs[2], ys[2], x, y, radius, cosine, sine)
					Crossing(ax, ay, bx, by, color, MinimapLine)
				end
			else
				local first, pc, px, py = 2, cs[1], nil, nil
				if p == 1 and view.from then
					first, pc = view.fromIndex, view.fromC
					if pc == c then px, py = Project(view.fromX, view.fromY, x, y, radius, cosine, sine) end
				elseif pc == c then
					px, py = Project(xs[1], ys[1], x, y, radius, cosine, sine)
				end
				for i = first, path.n do
					local ci = cs[i]
					local bx, by
					if ci == c then bx, by = Project(xs[i], ys[i], x, y, radius, cosine, sine) end
					if px and bx and pc == ci then MinimapSegment(px, py, bx, by, color, dashed) end
					pc, px, py = ci, bx, by
				end
			end
		end
	end
	fade = 1
	if markX and out.n == 0 then
		local distance = markX * markX + markY * markY
		if distance > 0 and distance < 0.25 and colors.walk then
			Stroke(width / 2, -height / 2, (markX + 1) * width / 2, (markY - 1) * height / 2, colors.walk)
		end
	end
	return markX, markY
end

function Strokes.Live(path, c, wx, wy, from, reach)
	if not (path and c and path.n >= 2) then return nil end
	local cs, xs, ys = path.c, path.x, path.y
	local best, bestI, bestX, bestY = reach * reach, nil, nil, nil
	for i = max(2, from or 2), path.n do
		if cs[i] == c and cs[i - 1] == c then
			local ax, ay = xs[i - 1], ys[i - 1]
			local dx, dy = xs[i] - ax, ys[i] - ay
			local l2 = dx * dx + dy * dy
			local t = l2 > 0 and max(0, min(1, ((wx - ax) * dx + (wy - ay) * dy) / l2)) or 0
			local nx, ny = ax + t * dx, ay + t * dy
			local d2 = (wx - nx) ^ 2 + (wy - ny) ^ 2
			if d2 < best then best, bestI, bestX, bestY = d2, i, nx, ny end
		end
	end
	return bestI, bestX, bestY
end
