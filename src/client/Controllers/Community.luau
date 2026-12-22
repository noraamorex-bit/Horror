--[[
	Community (v175, the owner: "Make a join the community pop up in game", then "Cant you just do this Roblox prompt
	automatically. And I want it to pop up right when they start playing (after teleport)") — the owner's Roblox community
	(Config.Community). Who's in it, who may be asked and the coins are the server's (CommunityService).
	• The house: Roblox's own join window (PromptJoinAsync) opens by itself as the night starts and you're in your own
	  eyes (a first-timer's opening shot is over). Not on a night that starts in the dark (ENDLESS, skip to the blackout):
	  he's seconds away there.
	• Until they're in: a small 👥 icon in the lobby beside 🏆 and ⚙️, and a "Join us" pill on the result card in the
	  Favorite pill's place.
]]

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")

local Community = {}
local ctx
local player = Players.LocalPlayer
local prompting = false

local function conf(): any
	return ctx.Config.Community
end

-- not in it, as far as Roblox says (unknown counts as in: nothing to show)
function Community.outside(): boolean
	return (conf().Id or 0) > 0 and player:GetAttribute("InCommunity") == false
end

function Community.due(): boolean
	return Community.outside() and player:GetAttribute("CommunityAsk") == true
end

local function toast(text: string)
	if ctx.ShopUI and ctx.ShopUI.toast then
		ctx.ShopUI.toast(text)
	end
end

-- Roblox's own join window
function Community.prompt()
	if prompting then
		return
	end
	prompting = true
	ctx.Remotes.Community:FireServer("Asked")
	task.spawn(function()
		local ok, status = pcall(function()
			return (GroupService :: any):PromptJoinAsync(conf().Id)
		end)
		prompting = false
		local name = ok and typeof(status) == "EnumItem" and status.Name or ""
		if name == "Joined" or name == "AlreadyMember" then
			ctx.Remotes.Community:FireServer("Joined")
		elseif not ok then
			toast("Roblox couldn't open the join window. Try again later.")
		end
	end)
end

-- the night has started for you: Roblox's window, by itself. True if it opened
function Community.nightStart(): boolean
	-- (the opening shot's message and Roblox's answer about the community are on their way)
	local t0 = os.clock()
	task.wait(0.5)
	while player:GetAttribute("InCommunity") == nil and os.clock() - t0 < 10 do
		task.wait(0.2)
	end
	local act = workspace:GetAttribute("Act")
	if not Community.due() or act == "SomeoneElse" or act == "Guest" then
		return false
	end
	ctx.Notice.whenClear(Community.prompt)
	return true
end

function Community.init(c)
	ctx = c
	ctx.Community = Community
end

function Community.start()
	if ctx.Mode ~= "Lobby" then
		local function started()
			if player:GetAttribute("InGame") == true then
				Community.nightStart()
			end
		end
		player:GetAttributeChangedSignal("InGame"):Connect(started)
		task.spawn(started)
	end
	ctx.Remotes.Community.OnClientEvent:Connect(function(coins)
		toast("Welcome to " .. conf().Name .. "!  +" .. tostring(coins) .. " coins")
	end)
end

return Community
