local ns = select(2, ...)

local Path = ns.Path
local Grid, Search = ns.PathGrid, ns.PathSearch
local clock, Deadline, Expansions = Grid.clock, Grid.Deadline, Grid.Expansions
local start, scratch, Spare, options = Search.start, Search.scratch, Search.Spare, Search.options

local queue = {}
local scheduled, pumped = false, false
local pump, combatWait

local function notify(job, callback, points, cost)
	if callback then
		table.insert(queue, 1, {
			co = coroutine.create(start),
			notify = callback,
			owner = job,
			points = points,
			cost = cost,
			frames = 0,
			cpu = 0,
		})
	end
end

local function schedule()
	if not scheduled and #queue > 0 then
		scheduled = true
		Path.after(pump)
	end
end

local function foreground(job)
	return job.notify ~= nil or job.prefetch or (job.targets == nil and not job.costOnly)
end

local function nextJob()
	local first
	for i = 1, #queue do
		if foreground(queue[i]) then
			if first then
				return first, true
			end
			first = i
		end
	end
	if first then
		return first, false
	end
	return 1, #queue > 1
end

Path.restSeconds = 60
Path.spareSeconds = 15
local rests = 0
local function rest()
	Grid.Rest()
	rests = rests + 1
	local mine = rests
	if C_Timer and C_Timer.After then
		C_Timer.After(Path.spareSeconds, function()
			if mine == rests and #queue == 0 then
				Spare(nil)
			end
		end)
		C_Timer.After(Path.restSeconds, function()
			if mine == rests and #queue == 0 then
				Grid.Idle()
			end
		end)
	else
		Grid.Idle()
		Spare(nil)
	end
end

pump = function()
	scheduled, pumped = false, true
	if InCombatLockdown and InCombatLockdown() then
		if not combatWait then
			combatWait = CreateFrame("Frame")
			combatWait:SetScript("OnEvent", function(self)
				self:UnregisterEvent("PLAYER_REGEN_ENABLED")
				schedule()
			end)
		end
		combatWait:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	local now = clock()
	local budget = Path.budget
	local finish = now + budget
	repeat
		if #queue == 0 then
			break
		end
		local at, shared = nextJob()
		local job = table.remove(queue, at)
		local t0 = clock()
		Deadline(math.min(finish, t0 + (not job.notify and shared and budget / 2 or budget)))
		Expansions(job.expansions or 0)
		local saved = not job.notify and scratch(job.scratch)
		local ok, points, cost = coroutine.resume(job.co, job)
		if saved then
			job.scratch = scratch(saved)
		end
		job.expansions = Expansions()
		job.frames = job.frames + 1
		job.cpu = job.cpu + clock() - t0
		Deadline(math.huge)
		if not ok or coroutine.status(job.co) == "dead" then
			if job.scratch then
				Spare(job.scratch)
			end
			job.done, job.scratch, job.co = true, nil, nil
			if not ok then
				geterrorhandler()(points)
				points, cost = nil, "error"
			end
			job.reason = type(cost) == "string" and cost or nil
			if not job.cancelled then
				notify(job, job.callback, points, cost)
			end
		else
			if points == "load" then
				finish = 0
			end
			if job.notify then
				table.insert(queue, 1, job)
			else
				queue[#queue + 1] = job
			end
			if job.progress then
				notify(job, job.progress, job.costs)
			end
		end
	until clock() >= finish
	if #queue == 0 then
		rest()
	end
	schedule()
end

function Path.Busy()
	local busy = pumped or #queue > 0
	pumped = false
	return busy
end

function Path.after(fn)
	C_Timer.After(0, fn)
end

local function enqueue(job)
	job.co, job.frames, job.cpu = coroutine.create(start), 0, 0
	queue[#queue + 1] = job
	schedule()
	return job
end

function Path.Find(map, from, to, callback, opts)
	local waterWalking, profile, style, danger, report = options(opts)
	return enqueue({
		map = map,
		from = from,
		to = to,
		waterWalking = waterWalking,
		profile = profile,
		style = style,
		danger = danger,
		report = report,
		callback = callback,
	})
end

function Path.FindCoarse(map, from, to, callback, opts, whole)
	local waterWalking, profile, style, danger, report = options(opts)
	return enqueue({
		map = map,
		from = from,
		to = to,
		waterWalking = waterWalking,
		profile = profile,
		style = style,
		danger = danger,
		report = report,
		callback = callback,
		coarseOnly = true,
		whole = whole and true or nil,
	})
end

local prefetching
function Path.Prefetch(map, x, y)
	local st = Grid.State(map)
	local k = st and Grid.locate(st, x, y)
	if not k or st.cl[k] ~= nil then
		return nil
	end
	local p = prefetching
	if p and not p.done and not p.cancelled then
		if p.st == st and p.k == k then
			return p
		end
		Path.Cancel(p)
	end
	prefetching = enqueue({ map = map, prefetch = true, st = st, k = k })
	return prefetching
end

function Path.ReleaseSurfaces()
	local p = prefetching
	prefetching = nil
	if p and not p.done and not p.cancelled then
		Path.Cancel(p)
	end
	Grid.dropRead()
end

function Path.FindCost(map, from, to, callback, opts)
	local job = Path.Find(map, from, to, callback, opts)
	job.costOnly = true
	return job
end

function Path.FindMany(map, from, targets, callback, opts, reverse, progress)
	local waterWalking, profile, style, danger = options(opts)
	return enqueue({
		map = map,
		from = from,
		targets = targets,
		waterWalking = waterWalking,
		profile = profile,
		style = style,
		danger = danger,
		reverse = reverse,
		progress = progress,
		costs = {},
		yards = {},
		radius = 0,
		revision = 0,
		callback = callback,
	})
end

function Path.Pause(job)
	job.paused = true
	for i = #queue, 1, -1 do
		local queued = queue[i]
		if queued == job or queued.owner == job then
			table.remove(queue, i)
		end
	end
end

function Path.Resume(job)
	if job.paused and not job.done and not job.cancelled then
		job.paused = false
		job.co = job.co or coroutine.create(start)
		queue[#queue + 1] = job
		schedule()
	end
end

function Path.ReleaseMany(job)
	Path.Pause(job)
	job.co, job.scratch, job.callback, job.progress = nil, nil, nil, nil
end

function Path.ClearCaches()
	if #queue > 0 then
		return
	end
	Grid.Reset()
	Spare(nil)
end

function Path.Cancel(job)
	Path.Pause(job)
	job.cancelled, job.scratch, job.co = true, nil, nil
end
