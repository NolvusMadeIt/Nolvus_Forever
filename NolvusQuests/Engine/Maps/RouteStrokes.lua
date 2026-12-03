






























local ADDON, ns = (...), NolvusQuests
local sqrt, ceil, floor, min, max, abs, cos, sin = math.sqrt, math.ceil, math.floor, math.min, math.max, math.abs, math.cos, math.sin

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







local SHADOW, JOINT_COS, STRAIGHT_COS = 3, 0.97, 0.9999
local CHEVRON_SPACING, CHEVRON_ARM, CHEVRON_WIDTH, CHEVRON_ALPHA = 90, 3.5, 1.5, 0.6
local DASH, DASH_GAP = 7, 5


local LINE_MIN = 8
local WALKED_ALPHA, TAIL, TAIL_STEP = 0.45, 120, 12

local LINE_WIDTH, LINE_WIDTHS = 4, { 2, 12 }

local DOTS, SPACINGS, UNIT = { 2, 10 }, { 5, 24 }, { 0, 1 }









local PLAYER_GAP = 9




local GUESS_ALPHA = 0.55

Strokes.THICKNESS, Strokes.DOT, Strokes.RIM, Strokes.SPACING = THICKNESS, DOT, RIM, SPACING
Strokes.SMALL_DOT, Strokes.SMALL_SPACING, Strokes.STOP_GAP = SMALL_DOT, SMALL_SPACING, STOP_GAP
Strokes.LATER_ALPHA, Strokes.DOT_ART, Strokes.LIMIT = LATER_ALPHA, DOT_ART, LIMIT
Strokes.SHADOW, Strokes.CHEVRON_SPACING, Strokes.DASH, Strokes.DASH_GAP = SHADOW, CHEVRON_SPACING, DASH, DASH_GAP
Strokes.WALKED_ALPHA, Strokes.TAIL, Strokes.LINE_WIDTH, Strokes.LINE_WIDTHS = WALKED_ALPHA, TAIL, LINE_WIDTH, LINE_WIDTHS
Strokes.PLAYER_GAP = PLAYER_GAP
Strokes.GUESS_ALPHA = GUESS_ALPHA
Strokes.DOTS, Strokes.SPACINGS = DOTS, SPACINGS











function Strokes.New(limit)
	return {
		n = 0, limit = min(limit or LIMIT, LIMIT),
		x1 = {}, y1 = {}, x2 = {}, y2 = {}, ux = {}, uy = {},
		width = {}, under = {}, alpha = {}, color = {}, dot = {}, soft = {},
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





function Strokes.Path(kind, pts, later, tracks, nodes, guess)
	local path = { kind = kind, n = 0, c = {}, x = {}, y = {}, later = later and true or false, guess = guess and kind == "walk" or false }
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





local out, limit
local scale, width, height, dot, spacing, walked
local fade

local lined, lineWidth, chevrons, chevronColor


local laterAlpha, tailOn, dashFlights = LATER_ALPHA, true, true


local jointX, jointY, jointDx, jointDy

local circles, circleCount, near = {}, 0, {}

local function within(v, range, default)
	v = tonumber(v) or default
	return v < range[1] and range[1] or v > range[2] and range[2] or v
end

local function Begin(buffer, view, small)
	out, scale, limit = buffer, view.scale, buffer.limit or LIMIT
	out.n = 0


	dot, spacing = within(view.dot, DOTS, DOT), within(view.spacing, SPACINGS, SPACING)
	if small then dot, spacing = dot * SMALL_DOT / DOT, spacing * SMALL_SPACING / SPACING end
	walked, fade, circleCount = 0, 1, 0
	lined = view.style == "line"
	lineWidth = within(view.lineWidth, LINE_WIDTHS, LINE_WIDTH)

	if small then lineWidth = max(LINE_WIDTHS[1], lineWidth - 1) end
	chevronColor = view.chevronColor
	chevrons = lined and view.chevrons and chevronColor ~= nil or false
	laterAlpha = within(view.laterAlpha, UNIT, LATER_ALPHA)
	tailOn, dashFlights = view.tail ~= false, view.dash ~= false
	jointX = nil
end




local function Put(x1, y1, x2, y2, ux, uy, core, outline, alpha, color, isDot, soft)
	local n = out.n
	if n >= limit or alpha <= 0 then return end
	n = n + 1
	out.n = n
	out.x1[n], out.y1[n], out.x2[n], out.y2[n], out.ux[n], out.uy[n] = x1, y1, x2, y2, ux, uy
	out.width[n], out.under[n], out.alpha[n], out.color[n] = core, outline, alpha, color
	out.dot[n], out.soft[n] = isDot or false, soft or false
end

local function Stroke(x1, y1, x2, y2, color, isDot)
	local ux, uy = 0, 0
	if isDot then

		local length = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		ux, uy = (x2 - x1) / length * RIM * DOT_ART / scale, (y2 - y1) / length * RIM * DOT_ART / scale
	end
	Put(x1, y1, x2, y2, ux, uy, (isDot and dot * DOT_ART or THICKNESS) / scale,
		(isDot and (dot + RIM * 2) * DOT_ART or UNDER_THICKNESS) / scale, fade, color, isDot, false)
end


local function Wide(x1, y1, x2, y2, color)
	Put(x1, y1, x2, y2, 0, 0, lineWidth / scale, (lineWidth + SHADOW * 2) / scale, fade, color, false, true)
end



local function Joint(x, y, dx, dy, color)
	local length = sqrt(dx * dx + dy * dy)
	local half = lineWidth * DOT_ART / 2 / scale
	local ex, ey = dx / length * half, dy / length * half
	Put(x - ex, y - ey, x + ex, y + ey, 0, 0, lineWidth * DOT_ART / scale, 0, fade, color, true, false)
end



local CHEVRON_COS, CHEVRON_SIN = cos(0.7), sin(0.7)
local function Chevron(x, y, dx, dy)
	local arm = CHEVRON_ARM / scale
	local tx, ty = x + dx * arm / 2, y + dy * arm / 2
	for side = -1, 1, 2 do
		local rx = -dx * CHEVRON_COS + dy * CHEVRON_SIN * side
		local ry = -dx * CHEVRON_SIN * side - dy * CHEVRON_COS
		Put(tx, ty, tx + rx * arm, ty + ry * arm, 0, 0, CHEVRON_WIDTH / scale, 0, CHEVRON_ALPHA * fade, chevronColor, false, false)
	end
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





local function LineSegment(x1, y1, dx, dy, length, start, low, high, color)

	if not low or (high - low) * length < 0.5 then
		jointX = nil
		return
	end





	local back = 0
	if low == 0 and jointX == x1 and jointY == y1 then
		local turn = (jointDx * dx + jointDy * dy) / sqrt((jointDx * jointDx + jointDy * jointDy) * (dx * dx + dy * dy))
		if turn < STRAIGHT_COS then back = lineWidth / 2 / length end
		if fade == 1 and turn < JOINT_COS then Joint(x1, y1, dx, dy, color) end
	end
	Wide(x1 + (low - back) * dx, y1 + (low - back) * dy, x1 + high * dx, y1 + high * dy, color)
	if high == 1 then
		jointX, jointY, jointDx, jointDy = x1 + dx, y1 + dy, dx, dy
	else
		jointX = nil
	end
	if not chevrons or fade < 1 then return end
	local half = CHEVRON_SPACING / 2

	local first = ceil((start + low * length - half - 0.001) / CHEVRON_SPACING) * CHEVRON_SPACING + half - start
	if first > high * length - 0.001 then return end
	local count = Near(x1, y1, x1 + dx, y1 + dy)
	local ux, uy = dx / length * scale, dy / length * scale
	for distance = first, high * length - 0.001, CHEVRON_SPACING do
		local t = distance / length
		local x, y = x1 + t * dx, y1 + t * dy
		if count == 0 or Clear(count, x, y) then Chevron(x, y, ux, uy) end
	end
end



local function DashSegment(x1, y1, dx, dy, length, start, low, high, color, wide)
	if not low then return end
	local on = wide and DASH * 2 or DASH
	local period = on + DASH_GAP
	local from, to = start + low * length, start + high * length
	local k = floor(from / period) * period
	while k < to do
		local a, b = max(k, from), min(k + on, to)
		if b - a > 0.5 then
			local ta, tb = (a - start) / length, (b - start) / length
			if wide then
				Wide(x1 + ta * dx, y1 + ta * dy, x1 + tb * dx, y1 + tb * dy, color)
			else
				Stroke(x1 + ta * dx, y1 + ta * dy, x1 + tb * dx, y1 + tb * dy, color)
			end
		end
		k = k + period
	end
end




local function Dots(x1, y1, dx, dy, length, start, low, high, color)



	local half = dot * DOT_ART / 2 / length
	local first = ceil((start + low * length - 0.001) / spacing) * spacing - start
	local count = Near(x1, y1, x1 + dx, y1 + dy)
	for distance = first, high * length - 0.001, spacing do
		local t = distance / length
		if count == 0 or Clear(count, x1 + t * dx, y1 + t * dy) then
			Stroke(x1 + (t - half) * dx, y1 + (t - half) * dy, x1 + (t + half) * dx, y1 + (t + half) * dy, color, true)
		end
	end
end






local rec = { on = false, n = 0, ok = false, phase = 0, from = 1, circles = {},
	kind = {}, a = {}, b = {}, x1 = {}, y1 = {}, dx = {}, dy = {}, length = {}, start = {}, low = {}, high = {}, color = {}, fade = {} }

local function recordStill(upTo)
	if upTo < rec.from then return end
	local n = rec.n + 1
	rec.n, rec.kind[n], rec.a[n], rec.b[n] = n, false, rec.from, upTo
end







local function Segment(x1, y1, x2, y2, low, high, color, mode)
	local dx, dy = x2 - x1, y2 - y1
	local length = sqrt(dx * dx + dy * dy) * scale
	if length == 0 then return end
	if mode ~= "dots" and mode ~= "line" and mode ~= "dash" and mode ~= "guess" then
		walked = 0
		if low then Stroke(x1 + low * dx, y1 + low * dy, x1 + high * dx, y1 + high * dy, color) end
		return
	end
	local start = walked
	walked = start + length
	if mode == "line" then return LineSegment(x1, y1, dx, dy, length, start, low, high, color) end
	if mode == "dash" or mode == "guess" then return DashSegment(x1, y1, dx, dy, length, start, low, high, color, mode == "guess") end
	if not low then return end
	if rec.on then
		recordStill(out.n)
		local n = rec.n + 1
		rec.n, rec.kind[n] = n, true
		rec.x1[n], rec.y1[n], rec.dx[n], rec.dy[n], rec.length[n] = x1, y1, dx, dy, length
		rec.start[n], rec.low[n], rec.high[n], rec.color[n], rec.fade[n] = start, low, high, color, fade
		Dots(x1, y1, dx, dy, length, start, low, high, color)
		rec.from = out.n + 1
		return
	end
	Dots(x1, y1, dx, dy, length, start, low, high, color)
end



local vLo, vHi = 0, 1
local function Line(x1, y1, x2, y2, color, mode)
	local dashed = mode == "dots"
	local reach = dot / 2 + RIM
	local mx = dashed and reach / scale / width or 0
	local my = dashed and reach / scale / height or 0
	local low, high = ClipAxis(x1, x2 - x1, 0, 1, vLo + mx, vHi - mx)
	if low then low, high = ClipAxis(y1, y2 - y1, low, high, vLo + my, vHi - my) end
	Segment(x1 * width, -y1 * height, x2 * width, -y2 * height, low, high, color, mode)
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
	return path.n == 2 and (path.kind == "boat" or path.kind == "zeppelin" or path.kind == "airship")
end


local function modeOf(path)
	local kind = path.kind
	fade = path.later and laterAlpha or 1
	if path.guess then
		fade = fade * GUESS_ALPHA
		return "guess"
	end
	if kind == "walk" then return lined and "line" or "dots" end

	if kind == "flight" and lined then return dashFlights and "dash" or "line" end
	return "solid"
end





local function Tail(path, index, bx, by, point, kx, ky, line, color)
	local behind = 0
	for i = index - 1, 1, -1 do
		local ax, ay = point(path, i)
		if not ax then return end
		local dx, dy = ax - bx, ay - by
		local length = sqrt((dx * kx) ^ 2 + (dy * ky) ^ 2)

		if length >= LINE_MIN or i == 1 then
			local pieces = ceil(length / TAIL_STEP)
			for j = 1, pieces do
				local t0, t1 = (j - 1) / pieces, j / pieces
				local alpha = WALKED_ALPHA * (1 - (behind + length * (t0 + t1) / 2) / TAIL)
				if alpha <= 0.02 then return end
				fade = alpha
				line(bx + dx * t0, by + dy * t0, bx + dx * t1, by + dy * t1, color, "line")
			end
			behind = behind + length
			if behind >= TAIL then return end
			bx, by = ax, ay
		end
	end
end





















local vc, vLeft, vTop, vKx, vKy, vProject

local function position(c, wx, wy)
	if vProject then return vProject(c, wx, wy) end
	if c ~= vc then return nil end
	return (wy - vLeft) * vKx, (wx - vTop) * vKy
end

local function mapPoint(path, i)
	return position(path.c[i], path.x[i], path.y[i])
end

local MapLine = Line

function Strokes.Map(buffer, paths, view)
	Begin(buffer, view, view.small)
	width, height = view.width, view.height
	vc, vLeft, vTop, vKx, vKy, vProject = view.c, view.left, view.top, view.kx, view.ky, view.project
	vLo, vHi = view.project and view.lo or 0, view.project and view.hi or 1
	if not ((vc or vProject) and width > 0 and height > 0) then return end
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
			walked, jointX = 0, nil
			local mode = modeOf(path)
			local merges = mode == "line" or mode == "guess"
			local strength = fade
			local first = 1
			local px, py, pc
			if p == 1 and view.from then
				first, pc, px, py = view.fromIndex, view.fromC, position(view.fromC, view.fromX, view.fromY)
				if mode == "line" and px and tailOn then
					Tail(path, first, px, py, mapPoint, width * scale, height * scale, Line, color)
					fade, walked, jointX = strength, 0, nil
				end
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



					local least = kind == "flight" and 3 or merges and LINE_MIN
					local short = least and px and x and i < n and c == pc
						and ((x - px) * width) ^ 2 + ((y - py) * height) ^ 2 < (least / scale) ^ 2
					if not short then
						if px and x and c == pc then Line(px, py, x, y, color, mode) end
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

local mmSquare, mmInset, mmWithin, mmLine, mmGap
local mmC, mmX, mmY, mmRadius, mmCos, mmSin




local function MinimapSegment(ax, ay, bx, by, color, mode)
	local inset = mode == "dots" and mmWithin or mode == "line" and mmLine or mmInset
	local dx, dy = bx - ax, by - ay
	local low, high = ClipMinimap(ax, ay, dx, dy, inset, mmSquare)
	local x1, y1, x2, y2 = (ax + 1) * width / 2, (ay - 1) * height / 2, (bx + 1) * width / 2, (by - 1) * height / 2
	if low and mode ~= "dots" then
		local a, b, c = dx * dx + dy * dy, ax * dx + ay * dy, ax * ax + ay * ay - mmGap * mmGap
		local discriminant = b * b - a * c
		if a > 0 and discriminant > 0 then
			local root = sqrt(discriminant)
			local inside, outside = (-b - root) / a, (-b + root) / a
			if inside < high and outside > low then
				if inside > low and outside < high then
					local before = walked
					Segment(x1, y1, x2, y2, low, inside, color, mode)
					walked = before
					low = outside
				elseif inside <= low then
					low = outside
				else
					high = inside
				end
				if low >= high then low = nil end
			end
		end
	end
	Segment(x1, y1, x2, y2, low, high, color, mode)
end

local function MinimapLine(ax, ay, bx, by, color)
	MinimapSegment(ax, ay, bx, by, color, "solid")
end

local function minimapPoint(path, i)
	if path.c[i] ~= mmC then return nil end
	return Project(path.x[i], path.y[i], mmX, mmY, mmRadius, mmCos, mmSin)
end

function Strokes.Minimap(buffer, paths, view)
	Begin(buffer, view)
	rec.on, rec.ok = false, false
	local x, y, c, radius, facing = view.x, view.y, view.c, view.radius, view.facing
	width, height = view.width, view.height
	local border = UNDER_THICKNESS / scale
	if not (x and c and radius and radius > 0 and width > border and height > border) then return nil end
	local cosine, sine = cos(facing or 0), sin(facing or 0)
	mmC, mmX, mmY, mmRadius, mmCos, mmSin = c, x, y, radius, cosine, sine
	mmSquare = view.square
	mmInset = 1 - border / min(width, height)
	mmWithin = mmInset - (dot + RIM * 2) * DOT_ART / scale / min(width, height)
	mmLine = 1 - (lineWidth + SHADOW * 2) / scale / min(width, height)
	mmGap = PLAYER_GAP / scale / (min(width, height) / 2)
	Circle(width / 2, -height / 2, PLAYER_GAP / scale)
	local markX, markY
	if view.goalC == c then
		local gx, gy = Project(view.goalX, view.goalY, x, y, radius, cosine, sine)
		if abs(gx) <= 1 and abs(gy) <= 1 and (mmSquare or gx * gx + gy * gy <= 1) then
			markX, markY = gx, gy
			Circle((gx + 1) * width / 2, (gy - 1) * height / 2, view.goalRadius or 0)
		end
	end

	if view.record then
		rec.on, rec.n, rec.from, rec.phase, rec.buffer = true, 0, 1, view.phase or 0, buffer
		rec.scale, rec.limit, rec.dot, rec.spacing, rec.circleCount = scale, limit, dot, spacing, circleCount
		for i = 1, circleCount do rec.circles[i] = circles[i] end
	end
	local colors = view.colors
	for p = 1, #paths do
		local path = paths[p]
		local kind = path.kind
		local color = colors[kind]
		if color and kind ~= "hearth" then
			walked, jointX = 0, nil
			local mode = modeOf(path)
			local strength = fade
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
					if mode == "line" and px and tailOn then
						Tail(path, first, px, py, minimapPoint, width / 2 * scale, height / 2 * scale, MinimapSegment, color)
						fade, walked, jointX = strength, 0, nil
					end
				elseif pc == c then
					px, py = Project(xs[1], ys[1], x, y, radius, cosine, sine)
				end
				if mode == "dots" then

					local left, ax, ay = 0, nil, nil
					if p == 1 and view.from and pc == c then ax, ay = view.fromX, view.fromY end
					for i = ax and first or first - 1, path.n do
						if i >= 1 and cs[i] == c then
							if ax then left = left + sqrt((xs[i] - ax) ^ 2 + (ys[i] - ay) ^ 2) end
							ax, ay = xs[i], ys[i]
						end
					end
					walked = (-(left * (width / 2) / radius * scale) - (view.phase or 0) * spacing) % spacing
				end

				local merges, n = mode == "line" or mode == "guess", path.n
				local least = (LINE_MIN / scale) ^ 2
				for i = first, n do
					local ci = cs[i]
					local bx, by
					if ci == c then bx, by = Project(xs[i], ys[i], x, y, radius, cosine, sine) end
					if not (merges and px and bx and pc == ci and i < n
						and ((bx - px) * width / 2) ^ 2 + ((by - py) * height / 2) ^ 2 < least) then
						if px and bx and pc == ci then MinimapSegment(px, py, bx, by, color, mode) end
						pc, px, py = ci, bx, by
					end
				end
			end
		end
	end
	fade = 1

	if markX and out.n == 0 then
		local distance = markX * markX + markY * markY
		if distance > mmGap * mmGap and distance < 0.25 and colors.walk then
			local k = mmGap / sqrt(distance)
			Stroke((markX * k + 1) * width / 2, (markY * k - 1) * height / 2, (markX + 1) * width / 2, (markY - 1) * height / 2, colors.walk)
		end
	end
	if rec.on then
		recordStill(out.n)
		rec.on, rec.ok, rec.fresh, rec.count = false, true, true, out.n
	end
	return markX, markY
end

local function copy(from, i, to, k)
	to.x1[k], to.y1[k], to.x2[k], to.y2[k], to.ux[k], to.uy[k] = from.x1[i], from.y1[i], from.x2[i], from.y2[i], from.ux[i], from.uy[i]
	to.width[k], to.under[k], to.alpha[k], to.color[k] = from.width[i], from.under[i], from.alpha[i], from.color[i]
	to.dot[k], to.soft[k] = from.dot[i], from.soft[i]
end






function Strokes.Flow(buffer, phase)
	if not (rec.ok and rec.buffer == buffer) then return false end
	local still = rec.still
	if rec.fresh then

		if buffer.n ~= rec.count then
			rec.ok = false
			return false
		end
		if not still then
			still = Strokes.New(LIMIT)
			rec.still = still
		end
		local k = 0
		for i = 1, rec.n do
			if not rec.kind[i] then
				local a, b = rec.a[i], rec.b[i]
				rec.a[i] = k + 1
				for j = a, b do
					k = k + 1
					copy(buffer, j, still, k)
				end
				rec.b[i] = k
			end
		end
		rec.fresh = false
	end
	out, scale, limit, dot, spacing = buffer, rec.scale, rec.limit, rec.dot, rec.spacing
	circleCount = rec.circleCount
	for i = 1, circleCount do circles[i] = rec.circles[i] end
	out.n = 0

	local shift = (rec.phase - (phase or 0)) * spacing
	for i = 1, rec.n do
		if rec.kind[i] then
			fade = rec.fade[i]
			Dots(rec.x1[i], rec.y1[i], rec.dx[i], rec.dy[i], rec.length[i], rec.start[i] + shift, rec.low[i], rec.high[i], rec.color[i])
		else
			for j = rec.a[i], rec.b[i] do
				local n = out.n
				if n >= limit then break end
				out.n = n + 1
				copy(still, j, out, n + 1)
			end
		end
	end
	fade = 1
	return true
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
