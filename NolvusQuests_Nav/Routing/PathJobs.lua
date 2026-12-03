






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






Path.pumpLate = 1
local generation, arm = 0, nil
local function newArm()
	generation = generation + 1
	local mine = generation
	arm = function()
		if mine == generation then
			pump()
		end
	end
end
newArm()

local function schedule()
	if #queue == 0 then
		return
	end
	local t = GetTime and GetTime() or 0
	if scheduled then
		if t - scheduled < Path.pumpLate then
			return
		end
		newArm()
	end
	scheduled = t
	local ok, err = pcall(Path.after, arm)
	if not ok then
		newArm()
		geterrorhandler()(err)
	end
end


local watch
if CreateFrame then
	watch = CreateFrame("Frame")
	watch:Hide()
	watch:SetScript("OnUpdate", function(self)
		if #queue == 0 then
			self:Hide()
		elseif scheduled then
			schedule()
		end
	end)
end


local function foreground(job)
	return job.notify ~= nil or job.prefetch or (job.targets == nil and not job.costOnly)
end








local function nextJob()
	local first, urgent
	for i = 1, #queue do
		local job = queue[i]
		if job.notify then
			return i, false
		end
		if job.urgent and not job.cancelled and (not urgent or (job.coarseOnly and not queue[urgent].coarseOnly)) then
			urgent = i
		end
	end
	if urgent then
		return urgent, false
	end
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









Path.slowScale = 2
Path.sliceMax = 6
local function frameBudget(ms)
	local fps = GetFramerate and GetFramerate()
	if type(fps) ~= "number" or fps >= 60 or fps <= 0 then return ms end
	return math.min(ms * math.min(60 / fps, Path.slowScale), Path.sliceMax)
end






Path.jobBudget = 1000000
Path.calmBudget = 1
Path.calmSeconds = 1
local calmUntil = 0
if CreateFrame then
	local calm = CreateFrame("Frame")
	calm:RegisterEvent("PLAYER_REGEN_ENABLED")
	calm:SetScript("OnEvent", function()
		calmUntil = (GetTime and GetTime() or 0) + Path.calmSeconds
	end)
end







Path.rushBudget = 6
Path.rushSeconds = 2
Path.rushHold = 30
local rushAsked, rushUntil
function Path.Rush(on)
	rushAsked, rushUntil = on and GetTime and GetTime() or nil, nil
end
local function rushing(t)
	if not rushAsked or t - rushAsked > Path.rushHold then return false end
	rushUntil = rushUntil or t + Path.rushSeconds
	return t < rushUntil
end




















Path.frameMs = 1000 / 60
Path.headroomMargin = 0.5
Path.sliceMin = 0.5
Path.lockTolerance = 0.25
Path.lockGrow = 1.25
Path.lockHold = 2
Path.roomSeconds = 30

local lastAt, lastSpent, prevSpent, lastDelta
local lockSlice, lockHeld = nil, 0
local probeAt = 0
local room, roomAt = math.huge, -math.huge
Path.burstEvery, Path.burstBudget = 4, 4.5
local lastBurst, rushFrames = false, 0
local function headroom(budget, now, t)
	local at, spent, before = lastAt, lastSpent, lastDelta
	local period, tol, low = Path.frameMs, Path.lockTolerance, Path.sliceMin
	if not at then
		lastDelta = nil
		if t - roomAt > Path.roomSeconds then return math.min(budget, low) end
		return room == math.huge and budget or math.max(low, math.min(budget, room))
	end
	local delta = now - at
	lastDelta, roomAt = delta, t
	local abs = math.abs
	local fitted = before and abs(before - period) <= tol
	if abs(delta - period) <= tol and (lockSlice or fitted and prevSpent
		and abs(spent - prevSpent) > 0.2 and abs(delta - before) < abs(spent - prevSpent) / 2) then
		local slice = lockSlice or math.max(low, spent)
		if t >= lockHeld then slice = slice * Path.lockGrow end
		lockSlice = math.min(slice, budget)
		room = lockSlice
		return math.max(low, lockSlice)
	end
	if lockSlice and abs(delta - 2 * period) <= 2 * tol and spent > 0 then

		if not lastBurst then lockSlice, lockHeld = math.max(low, spent / 2), t + Path.lockHold end
		room = lockSlice
		return lockSlice
	end
	lockSlice = nil
	if abs(delta - period) <= tol and fitted and t >= probeAt then
		probeAt = t + Path.lockHold
		room = math.max(low, spent) * 2
		return math.min(budget, room)
	end
	local game = delta - spent
	if game > period and (not before or before > period + tol) then


		if abs(delta - 2 * period) <= 2 * tol and spent > low and t >= probeAt then
			probeAt = t + Path.lockHold
			room = low
			return low
		end
		room = math.huge
		return frameBudget(budget)
	end
	room = period - game - Path.headroomMargin
	return math.max(low, math.min(budget, room))
end














Path.restSeconds = 300
Path.spareSeconds = 15
local rests = 0
local function rest()
	Search.Rest()
	Grid.Rest(Search.Release)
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


local inHand


local function slices()
	if InCombatLockdown and InCombatLockdown() then
		if not combatWait then
			combatWait = CreateFrame("Frame")
			combatWait:SetScript("OnEvent", function(self)
				self:UnregisterEvent("PLAYER_REGEN_ENABLED")
				schedule()
			end)
		end
		combatWait:RegisterEvent("PLAYER_REGEN_ENABLED")
		lastAt = nil
		return true
	end
	local now = clock()
	local t = GetTime and GetTime() or 0
	local rush = rushing(t)
	local budget = headroom(rush and Path.rushBudget or t < calmUntil and Path.calmBudget or Path.budget, now, t)




	lastBurst = false
	if rush then
		rushFrames = rushFrames + 1
		if rushFrames % Path.burstEvery == 0 and budget < Path.burstBudget then
			budget, lastBurst = math.min(Path.burstBudget, Path.rushBudget), true
		end
	end
	Path.lastSlice = budget
	local finish = now + budget
	repeat
		if #queue == 0 then
			break
		end
		local at, shared = nextJob()
		local job = table.remove(queue, at)
		inHand = job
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
			inHand = nil
			if not job.cancelled then
				notify(job, job.callback, points, cost)
			end
		elseif not job.notify and not job.prefetch and (job.expansions or 0) > Path.jobBudget then




			job.done, job.scratch, job.co, job.reason, inHand = true, nil, nil, "budget", nil
			if not job.cancelled then
				if job.targets then
					job.capped = true
					notify(job, job.callback, job.costs, nil)
				else
					notify(job, job.callback, nil, "budget")
				end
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
			inHand = nil
			if job.progress then
				notify(job, job.progress, job.costs)
			end
		end
	until clock() >= finish
	if #queue == 0 then
		lastAt = nil
		rest()
	else
		prevSpent = lastAt and lastSpent or nil
		lastAt, lastSpent = now, clock() - now
	end
end




pump = function()
	scheduled, pumped = false, true
	local ok, waiting = pcall(slices)
	if ok then
		if not waiting then
			schedule()
		end
		return
	end
	Deadline(math.huge)
	lastAt = nil
	local job = inHand
	inHand = nil
	if job and not job.cancelled then
		job.done, job.scratch, job.co, job.reason = true, nil, nil, "error"
		notify(job, job.callback, nil, "error")
	end
	schedule()
	error(waiting, 0)
end


function Path.Busy()
	local busy = pumped or #queue > 0
	pumped = false
	return busy
end







local due, spare = {}, {}
local ticker
if CreateFrame then
	ticker = CreateFrame("Frame")
	ticker:Hide()
	ticker:SetScript("OnUpdate", function(self)
		self:Hide()
		local list = due
		due, spare = spare, list
		for i = 1, #list do
			local fn = list[i]
			list[i] = nil
			local ok, err = pcall(fn)
			if not ok then
				geterrorhandler()(err)
			end
		end
	end)
end

function Path.after(fn)
	if not ticker then
		return C_Timer.After(0, fn)
	end
	due[#due + 1] = fn
	ticker:Show()
end

local function enqueue(job)
	job.co, job.frames, job.cpu = coroutine.create(start), 0, 0
	queue[#queue + 1] = job
	if watch then
		watch:Show()
	end
	schedule()
	return job
end


























function Path.Find(map, from, to, callback, opts)
	local waterWalking, profile, style, danger, report, walkLevel = options(opts)
	return enqueue({
		map = map,
		from = from,
		to = to,
		waterWalking = waterWalking,
		profile = profile,
		style = style,
		danger = danger,
		report = report,
		walkLevel = walkLevel,
		callback = callback,
	})
end















function Path.FindCoarse(map, from, to, callback, opts, whole)
	local waterWalking, profile, style, danger, report, walkLevel = options(opts)
	return enqueue({
		map = map,
		from = from,
		to = to,
		waterWalking = waterWalking,
		profile = profile,
		style = style,
		danger = danger,
		report = report,
		walkLevel = walkLevel,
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
	local waterWalking, profile, style, danger, report, walkLevel = options(opts)
	return enqueue({
		map = map,
		from = from,
		targets = targets,
		waterWalking = waterWalking,
		profile = profile,
		style = style,
		danger = danger,
		report = report,
		walkLevel = walkLevel,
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
		if watch then
			watch:Show()
		end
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
