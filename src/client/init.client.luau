--[[
	Client bootstrap — builds the client context and starts every controller.
	The client only draws and sends intents; the server decides everything.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controllers = script:WaitForChild("Controllers")

local ctx: any = { Player = Players.LocalPlayer }
ctx.Config = require(Shared.Config)
ctx.Remotes = require(Shared.Remotes)
ctx.Rooms = require(Shared.Rooms)
ctx.Sounds = require(Shared.Sounds)
ctx.Story = require(Shared.Story)
require(Shared.Winter).apply(ctx.Story)
ctx.Util = require(Shared.Util)
ctx.WeaponFit = require(Shared.WeaponFit)
ctx.CreaturePose = require(Shared.CreaturePose)
ctx.SkinPose = require(Shared.SkinPose)
ctx.ActPose = require(Shared.ActPose)
ctx.Corners = require(Shared.Corners)

-- the server tells us whether this is the lobby or a night in the house
local mode = workspace:GetAttribute("Mode")
while not mode do
	workspace:GetAttributeChangedSignal("Mode"):Wait()
	mode = workspace:GetAttribute("Mode")
end
ctx.Mode = mode

local ORDER = if mode == "Lobby"
	then { "UI", "ChatDodge", "Input", "Notice", "Social", "Community", "Effects", "Settings", "Atmosphere", "NewYear", "Dock", "Shop", "Starter", "Store", "Locker", "Rewards", "Codes", "Prank", "WeaponRoll", "Troll", "Winter", "LobbyHub", "Admin", "Diagnostics", "ChatTags", "Creature", "Friends" }
	else {
		"UI", "ChatDodge", "Input", "Notice", "Social", "Community", "Thoughts", "Effects", "Foley", "Settings", "Moonlight", "Lens", "Atmosphere", "NewYear", "Dread", "HouseVoice", "Acoustics", "Movement", "Prompts", "HUD", "Monster", "Offers", "WeaponRoll", "Prank", "Troll", "Starter", "Gear", "NightVision",
		"Documents", "Phone", "HidingCam", "Lobby", "Ending", "MobileControls", "Markers", "Ambience", "Dialogue", "Spectate", "Creature", "Peeker", "Actions", "Intro", "Vote", "Friends", "Admin", "TVVoice", "Voices", "Cutscene", "HeartbeatGame", "Puzzle", "Finale", "Diagnostics", "ChatTags",
	}

local modules = {}
for _, name in ORDER do
	modules[name] = require(Controllers:WaitForChild(name))
end
for _, name in ORDER do
	local m = modules[name]
	if m.init then
		m.init(ctx)
	end
end
for _, name in ORDER do
	local m = modules[name]
	if m.start then
		local ok, err = pcall(m.start)
		if not ok then
			warn("[HomeAlone] " .. name .. " failed to start: " .. tostring(err))
		end
	end
end

-- Core UI: no health bar and no reset (it would break captures and hiding). Roblox's backpack
-- (hotbar) stays off: in the house client Gear draws its own, with room for every item
task.spawn(function()
	if mode == "Lobby" then
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, mode == "Lobby")
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)
