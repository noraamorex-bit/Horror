--[[
	CommunityService (v175, the owner: "Make a join the community pop up in game") — the owner's Roblox community
	(Config.Community). Runs in the lobby and in the house.
	• Who's in it: the player attribute InCommunity (true / false; nil while Roblox hasn't said: nothing is shown then).
	• Who may be asked: CommunityAsk, true when they aren't in it, the last ask is AskEvery back and there were fewer than
	  AskMax (saved with their coins: Economy.communityDue). The client (Community) opens Roblox's window as a night starts and says so.
	• The thank-you: a few coins, once per player, members who joined on the website too. Small on purpose: Roblox's own
	  advice, since anyone can join, take it and leave. Checked here, never taken from the client's word.
]]

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")

local Community = {}
local ctx
local checking: { [Player]: boolean } = {}

local function conf(): any
	return ctx.Config.Community
end

-- (their coins are loaded: the thank-you and the asks are saved with them)
local function ready(player: Player): boolean
	for _ = 1, 60 do
		if not player.Parent then
			return false
		end
		if ctx.Economy.communityReady(player) then
			return true
		end
		task.wait(0.5)
	end
	return false
end

local function member(player: Player)
	player:SetAttribute("InCommunity", true)
	player:SetAttribute("CommunityAsk", nil)
	if ready(player) then
		ctx.Economy.communityJoined(player, conf().Coins)
	end
end

function Community.check(player: Player)
	local ok, is
	for attempt = 1, 3 do
		ok, is = pcall(function()
			return (player :: any):IsInGroupAsync(conf().Id)
		end)
		if ok or not player.Parent then
			break
		end
		task.wait(attempt * 2)
	end
	if not ok or not player.Parent then
		return
	end
	if is then
		member(player)
		return
	end
	-- (a join while we waited for Roblox's answer wins)
	if player:GetAttribute("InCommunity") then
		return
	end
	if ready(player) and not player:GetAttribute("InCommunity") then
		player:SetAttribute("CommunityAsk", ctx.Economy.communityDue(player, conf()) or nil)
	end
	if not player:GetAttribute("InCommunity") then
		player:SetAttribute("InCommunity", false)
	end
end

-- they say they've just joined. IsInGroupAsync remembers its old answer for a minute; GetGroupsAsync doesn't
function Community.verify(player: Player)
	if checking[player] or player:GetAttribute("InCommunity") == true then
		return
	end
	checking[player] = true
	for attempt = 1, 4 do
		local ok, groups = pcall(function()
			return GroupService:GetGroupsAsync(player.UserId)
		end)
		for _, g in (ok and type(groups) == "table" and groups or {}) do
			if g.Id == conf().Id then
				checking[player] = nil
				member(player)
				return
			end
		end
		if attempt < 4 then
			task.wait(attempt * 2)
		end
	end
	checking[player] = nil
end

local function log(player: Player, what: string)
	if not ctx.Journey then
		return
	end
	if workspace:GetAttribute("Mode") == "Lobby" then
		ctx.Journey.lobbyMark(player, "Comm" .. what)
	else
		ctx.Journey.event(player, "Comm", what)
	end
end

function Community.init(c)
	ctx = c
	ctx.Community = Community
end

function Community.start()
	if (conf().Id or 0) <= 0 then
		return
	end
	local last: { [Player]: number } = {}
	ctx.Remotes.Community.OnServerEvent:Connect(function(player, what)
		if what == "Asked" then
			if player:GetAttribute("CommunityAsk") then
				player:SetAttribute("CommunityAsk", nil)
				ctx.Economy.communityAsked(player)
				log(player, "Asked")
			end
		elseif what == "Joined" then
			local now = os.clock()
			if (last[player] and now - last[player] < 5) or player:GetAttribute("InCommunity") == true then
				return
			end
			last[player] = now
			Community.verify(player)
			if player:GetAttribute("InCommunity") == true then
				log(player, "Joined")
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
		checking[player] = nil
	end)
	Players.PlayerAdded:Connect(function(player)
		Community.check(player)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(Community.check, p)
	end
end

return Community
