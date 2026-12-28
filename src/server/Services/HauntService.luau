--[[
	HauntService — dead, not gone (v183).

	Caught twice and out of the night, there was nothing to do but watch: of 223 deaths (v181's logs) 141 came with friends still in
	the house and 45 s of night to go (up to two and a half minutes), and a third of those players left. Now the dead can help:
	from the spectator's view, HAUNT HIM makes a noise somewhere far from everyone who's left, and he goes to look
	(Intruder.lure). Not when he can see someone, not once the police are at the door, not in ENDLESS (its times are records).

	Player attributes for the client (Spectate): HauntAt = server time from which they can do it again (nil: they can't at all),
	Haunts = how many times he fell for it tonight. If a friend gets out of a night they haunted, they're paid for it
	(Economy.nightRewards: Night.Haunted).
]]

local Haunt = {}
local ctx

local lastSpot: { [Player]: Vector3 } = {}

local function cfg()
	return ctx.Config.Haunt
end

-- could this player haunt him at all right now?
function Haunt.able(player: Player): boolean
	if not cfg().Enabled or player:GetAttribute("Dead") ~= true or player:GetAttribute("Monster") or not player.Parent then
		return false
	end
	if workspace:GetAttribute("EndingActive") ~= nil or (ctx.Endless and ctx.Endless.active and ctx.Endless.active()) then
		return false
	end
	if ctx.Monster and ctx.Monster.active() then
		return false -- (a friend is him: a noise means nothing to them)
	end
	return #ctx.Util.activePlayers() > 0 and ctx.Intruder.canLure()
end

-- where: nobody living near it, far from them rather than from him, and not the last place again
function Haunt.spot(player: Player?): Vector3?
	local C = cfg()
	local best, bestScore = nil, -math.huge
	local him = ctx.Intruder.position()
	for _, at in ctx.Layout.CandySpots do
		local near = math.huge
		local past = false -- (his way there goes right by one of them)
		for _, p in ctx.Util.activePlayers() do
			local r = ctx.Util.getRoot(p)
			if r then
				-- (another floor is farther than it looks: he has the stairs to take)
				local d = (r.Position - at).Magnitude + (ctx.Rooms.floorOf(r.Position) ~= ctx.Rooms.floorOf(at) and 14 or 0)
				near = math.min(near, d)
				if him then
					local way = at - him
					local k = math.clamp((r.Position - him):Dot(way) / math.max(way:Dot(way), 1), 0, 1)
					past = past or (him + way * k - r.Position).Magnitude < 14
				end
			end
		end
		if near >= C.FromFriends and not (player and lastSpot[player] and (lastSpot[player] - at).Magnitude < 12)
			and not (him and (him - at).Magnitude < 14) then
			local score = math.min(near, 60) + math.random() * 18 - (past and 40 or 0)
			if score > bestScore then
				best, bestScore = at, score
			end
		end
	end
	return best
end

local function ready(player: Player, seconds: number)
	player:SetAttribute("HauntAt", workspace:GetServerTimeNow() + seconds)
end

function Haunt.use(player: Player): boolean
	local C = cfg()
	if not Haunt.able(player) or workspace:GetServerTimeNow() < (tonumber(player:GetAttribute("HauntAt")) or 0) then
		return false
	end
	local at = Haunt.spot(player)
	if not at then
		ready(player, C.Retry)
		ctx.Remotes.Notify:FireClient(player, "Nowhere far enough from your friends. Try again in a moment.", "info")
		return false
	end
	-- the noise itself: always heard, whether he falls for it or not
	local kinds = C.Sounds
	local sound = kinds[math.random(1, #kinds)]
	ctx.Audio.playAt(sound, at + Vector3.new(0, 2, 0), { Caption = false })
	local room = ctx.Rooms.find(at + Vector3.new(0, 1, 0))
	local where = room and room.Display or "house"
	local went = ctx.Intruder.lure(at)
	if ctx.Journey then
		ctx.Journey.event(player, "Haunt", went and (room and room.Name or "?") or "Busy")
	end
	if not went then
		ready(player, C.Retry)
		ctx.Remotes.Notify:FireClient(player, "He's got eyes on someone. He didn't fall for it.", "danger")
		return false
	end
	lastSpot[player] = at
	ready(player, C.Every)
	player:SetAttribute("Haunts", (tonumber(player:GetAttribute("Haunts")) or 0) + 1)
	ctx.Remotes.Notify:FireClient(player, "He's going to look in the " .. where .. ".", "done")
	for _, p in ctx.Util.activePlayers() do
		ctx.Remotes.Notify:FireClient(p, string.format("👻 %s made a noise in the %s. Move!", player.DisplayName, where), "info")
	end
	return true
end

-- (the button appears and goes with what's possible; the first one comes a moment after the death card)
function Haunt._tick()
	for _, p in ctx.Util.sessionPlayers() do
		if Haunt.able(p) then
			if p:GetAttribute("HauntAt") == nil then
				ready(p, cfg().First)
			end
		elseif p:GetAttribute("HauntAt") ~= nil then
			p:SetAttribute("HauntAt", nil)
		end
	end
end

function Haunt.reset()
	table.clear(lastSpot)
	for _, p in game:GetService("Players"):GetPlayers() do
		p:SetAttribute("HauntAt", nil)
		p:SetAttribute("Haunts", nil)
	end
end

function Haunt.init(c)
	ctx = c
end

function Haunt.start()
	ctx.Remotes.Haunt.OnServerEvent:Connect(function(player)
		Haunt.use(player)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastSpot[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			Haunt._tick()
		end
	end)
end

return Haunt
