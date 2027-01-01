--[[
	Peeks (v188) — rarely, he looks at you round a corner (the owner: "Make it so like we see him rarely peeking at us from a turn and
	when we look at him he slowly goes away. And we can't see him after that"). This says when and to whom; the player's own device
	finds the corner and shows him (client Peeker), because it knows where they're looking.

	One in act I, one in act II, and at most one in the hunt (Config.Director.Peek), each to one player: the one who has seen him
	least, and who isn't hiding, tied up or out. In the hunt only while the real one is far from them: there's one of him. If they
	never noticed, or no corner fitted, someone gets another chance after Retry seconds, until the act is over.
]]

local Peeks = {}
local ctx
local corners: { any }? = nil

local state: any = {}

function Peeks.init(c)
	ctx = c
	Peeks.reset()
end

function Peeks.reset()
	state = { Act = nil, Due = nil, Asked = nil, Seen = {}, Line = {} }
end

local function ts(): number
	return math.max(ctx.Config.TimeScale, 0.25)
end

-- an act begins: when the first chance comes (nil: none in this act)
function Peeks.onAct(act: string)
	local cfg = ctx.Config.Director.Peek
	if act == "Guest" and state.Act == "SomeoneElse" then
		state.Act = act -- (the same dark)
		return
	end
	if state.Asked then
		ctx.Remotes.Peeker:FireClient(state.Asked.Player, nil)
		state.Asked = nil
	end
	state.Act = act
	-- (ENDLESS: he's always on his way to you)
	local at = cfg and not (ctx.Endless and ctx.Endless.active and ctx.Endless.active()) and cfg.At[act]
	state.Due = at and os.clock() + at * ts() or nil
end

local function fits(p: Player, hunting: boolean): boolean
	if p:GetAttribute("Hiding") or p:GetAttribute("Captured") or p:GetAttribute("Escaped") or not ctx.Util.isAlive(p) then
		return false
	end
	local root = ctx.Util.getRoot(p)
	if not root or not ctx.Rooms.find(root.Position) then
		return false
	end
	if hunting then
		local at = ctx.Intruder.position()
		if not at or (at - root.Position).Magnitude < ctx.Config.Director.Peek.HuntFar then
			return false
		end
	end
	return true
end

-- who gets it: whoever has seen him least so far
function Peeks.pick(): Player?
	local hunting = ctx.Intruder.isHunting()
	local best, bestN = nil, math.huge
	for _, p in ctx.Util.activePlayers() do
		if fits(p, hunting) then
			local n = (state.Seen[p] or 0) + math.random() * 0.5
			if n < bestN then
				best, bestN = p, n
			end
		end
	end
	return best
end

function Peeks.ask(p: Player, seconds: number?)
	local L = ctx.Layout
	if not ctx.Corners then
		return
	end
	corners = corners or ctx.Corners.list(L)
	local cfg = ctx.Config.Director.Peek
	state.Asked = { Player = p, T = os.clock() }
	ctx.Remotes.Peeker:FireClient(p, { Corners = corners, For = seconds or cfg.For })
end

-- once a second (Director). `calm`: nothing else going on; `scared`: he's been seen
function Peeks.tick(calm: () -> boolean)
	local cfg = ctx.Config.Director.Peek
	if not cfg then
		return
	end
	local now = os.clock()
	local asked = state.Asked
	if asked then
		-- (no answer: they left, or went to hide)
		if not asked.Player.Parent or now - asked.T > cfg.For + 25 then
			if ctx.Journey and ctx.Journey.event and asked.Player.Parent then
				ctx.Journey.event(asked.Player, "Corner", "NoAnswer") -- (v189: what v188's broken devices would have shown)
			end
			state.Asked = nil
			state.Due = now + cfg.Retry * ts()
		elseif ctx.Intruder.isHunting() and not fits(asked.Player, true) and now - asked.T < cfg.For then
			-- the real one is on his way to them
			ctx.Remotes.Peeker:FireClient(asked.Player, nil)
			state.Asked = nil
			state.Due = now + cfg.Retry * ts()
		end
		return
	end
	if not state.Due or now < state.Due or not calm() then
		return
	end
	local p = Peeks.pick()
	if p then
		Peeks.ask(p)
	end
end

-- their device says how it went
function Peeks.answer(p: Player, what: any, scared: () -> ())
	local asked = state.Asked
	if not asked or asked.Player ~= p then
		return
	end
	state.Asked = nil
	if what ~= "Seen" and what ~= "Missed" then
		what = "None"
	end
	if ctx.Journey and ctx.Journey.event then
		ctx.Journey.event(p, "Corner", what)
	end
	if what ~= "Seen" then
		state.Due = os.clock() + ctx.Config.Director.Peek.Retry * ts()
		return
	end
	state.Due = nil
	state.Seen[p] = (state.Seen[p] or 0) + 1
	scared()
	ctx.PlayerState.addNerve(p, -6)
	-- (they say something the first time only)
	if state.Seen[p] == 1 then
		task.delay(2.2, function()
			if p.Parent and not p:GetAttribute("Captured") then
				ctx.Director.think(p, ctx.Story.Thoughts.Events.Corner)
			end
		end)
	end
	ctx.Director.logTruth("Corner")
end

return Peeks
