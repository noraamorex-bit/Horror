-- ui_dump: the game's own HUD, built by the real client controllers (as client_test does), put in
-- a scene and written out as JSON for tools/ui_preview.mjs to draw at phone and PC sizes. There is no
-- Roblox client here: this is how we look at the layout (what shows on which device, what overlaps).
--   lune run ui_dump <scene> <pc|touch> <out.json>
-- scenes: lobby, night (act I with an objective, items, a thought), hunt (the blackout: stamina, a notice,
-- captions), heartbeat (the minigame at your hiding spot), hiding, captured
local H = require("./env")
local roblox = H.roblox
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local SCENE = process.args[1] or "night"
local touch = process.args[2] == "touch"
local OUT = process.args[3] or "ui.json"

local S = H.services
local player = H.wrap(roblox.Instance.new("Player"))
player.Name = "Tester"
local pg = H.wrap(roblox.Instance.new("PlayerGui"))
pg.Parent = player
S.Players.LocalPlayer = player
S.Players.GetPlayers = function() return { player } end
S.UserInputService = {
	TouchEnabled = touch, KeyboardEnabled = not touch, MouseBehavior = nil,
	LastInputTypeChanged = H.signal(), InputBegan = H.signal(), InputEnded = H.signal(), InputChanged = H.signal(),
	GetLastInputType = function() return touch and roblox.Enum.UserInputType.Touch or roblox.Enum.UserInputType.Keyboard end,
	GetMouseDelta = function() return roblox.Vector2.new() end,
}
S.GuiService = { GetGuiInset = function() return roblox.Vector2.new(0, 36), roblox.Vector2.new() end }
S.ProximityPromptService = { PromptShown = H.signal(), PromptHidden = H.signal(), PromptTriggered = H.signal(), Enabled = true }
S.MarketplaceService = { PromptGamePassPurchaseFinished = H.signal(), PromptProductPurchaseFinished = H.signal(), PromptGamePassPurchase = function() end, PromptProductPurchase = function() end }
S.SoundService = H.wrap(roblox.Instance.new("SoundService"))
S.Lighting = H.wrap(roblox.Instance.new("Lighting"))
-- (tweens land at once, so a panel is drawn as it ends up)
S.TweenService = { Create = function(_, inst, _, props)
	return { Play = function() for k, v in props do pcall(function() inst[k] = v end) end end, Cancel = function() end, Completed = H.signal() }
end }
S.StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end }
S.RunService.IsServer = function() return false end

H.services.HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, v) return serde.decode("json", v) end }
local LOBBY = string.sub(SCENE, 1, 5) == "lobby" -- (lobby, lobby_codes, lobby_queue, lobby_back, lobby_endings)
player:SetAttribute("InCommunity", false) -- (v175: the Join icon and pill)
player:SetAttribute("StarterOffer", true) -- (v120: the Starter Pack on the side, while it's on offer)
local ctx: any = { Player = player, Mode = LOBBY and "Lobby" or "Game" }
ctx.Config = H.load("RS/Shared/Config")
ctx.Rooms = H.load("RS/Shared/Rooms")
ctx.Sounds = H.load("RS/Shared/Sounds")
ctx.Story = H.load("RS/Shared/Story")
ctx.Util = H.load("RS/Shared/Util")
ctx.CreaturePose = H.load("RS/Shared/CreaturePose")
ctx.Remotes = setmetatable({}, { __index = function(t, k)
	local r = { OnClientEvent = H.signal(), FireServer = function() end }
	rawset(t, k, r)
	return r
end })
local ORDER = LOBBY and { "UI", "ChatDodge", "Input", "Notice", "Social", "Community", "Effects", "Settings", "Atmosphere", "Dock", "Shop", "Starter", "Store", "Locker", "Rewards", "Codes", "Prank", "Winter", "LobbyHub" } or { "UI", "ChatDodge", "Input", "Notice", "Social", "Community", "Thoughts", "Effects", "Atmosphere", "Dread", "HouseVoice", "Movement", "Prompts", "HUD", "Monster", "Offers", "WeaponRoll", "Prank", "Starter", "Gear", "Documents", "Phone", "HidingCam", "Lobby", "Ending", "MobileControls", "Markers", "Acoustics", "Ambience", "Dialogue", "Spectate", "Creature", "Intro", "Vote", "Friends", "Settings", "TVVoice", "Cutscene", "HeartbeatGame", "Puzzle", "Finale", "Admin" }
local mods = {}
for _, n in ORDER do mods[n] = H.load("Client/Controllers/" .. n) end
ctx.LobbyHubMod = mods.LobbyHub
for _, n in ORDER do if mods[n].init then mods[n].init(ctx) end end
for _, n in ORDER do
	if mods[n].start then
		local ok, e = pcall(mods[n].start)
		if not ok then print("start failed: " .. n .. ": " .. tostring(e)) end
	end
end
local R = ctx.Remotes
local function frames(n)
	for _ = 1, n or 10 do
		S.RunService.Heartbeat:Fire(0.1)
		S.RunService.RenderStepped:Fire(0.1)
		H.task.wait(0.05)
	end
end

if LOBBY then
	player:SetAttribute("Coins", 1234)
	player:SetAttribute("Level", 4)
	frames(10)
	if SCENE == "lobby_codes" then
		ctx.Codes.open()
	elseif SCENE == "lobby_queue" then
		R.Queue.OnClientEvent:Fire({ Size = 2, Count = 1, Status = "Starting", Countdown = 7 })
	elseif SCENE == "lobby_back" then
		player:SetAttribute("StatNights", 6)
		player:SetAttribute("StatEscapes", 2)
		player:SetAttribute("StatEndless", 254)
		player:SetAttribute("PresentDay", -1)
		player:SetAttribute("Eco", '{"Daily":{"CanClaim":true},"Quests":[{"Text":"Survive a night","Progress":0,"Goal":1,"Coins":60,"Done":false}]}')
		H.task.spawn(ctx.LobbyHubMod.welcomeBack)
	elseif SCENE == "lobby_store" then
		ctx.StoreUI.open("Items")
	elseif SCENE == "lobby_shop" then
		ctx.ShopUI.open()
	elseif SCENE == "lobby_locker" then
		ctx.LockerUI.open()
	elseif SCENE == "lobby_rewards" then
		ctx.RewardsUI.open()
	elseif SCENE == "lobby_settings" then
		ctx.Settings.open()
	elseif SCENE == "lobby_endings" then
		H.wrap(H.unwrap(pg):FindFirstChild("Endings", true)).Activated:Fire()
	end
	frames(5)
else
-- into the house, a night under way
R.Lobby.OnClientEvent:Fire({ Phase = "InGame" })
player:SetAttribute("InGame", true)
player:SetAttribute("Role", "Observer")
player:SetAttribute("RoleName", "Casey Brooks")
player:SetAttribute("Item_Flashlight", 1)
if process.env.ADMIN then -- (v186: the ADMIN pill and its debug line in any house scene)
	player:SetAttribute("IsOwner", true)
	player:SetAttribute("IsAdmin", true)
	mods.Admin.start() -- (attribute signals don't fire here)
	H.workspaceRoot:SetAttribute("Act", "SomeoneElse")
	H.workspaceRoot:SetAttribute("IntruderState", "Investigate")
end
-- (v109) a full set of items in our own hotbar (client Gear), the taser in your hand
do
	local bp = H.Instance.new("Backpack")
	bp.Parent = player
	local me = H.Instance.new("Model", H.workspaceRoot)
	H.unwrap(player).Character = H.unwrap(me)
	for _, id in { "Flashlight", "Taser", "PepperSpray", "Rocket", "EnergyDrink", "Firecracker", "NightVision" } do
		local t = H.Instance.new("Tool")
		t.Name = id
		t:SetAttribute("ItemId", id)
		t:SetAttribute("Label", id)
		t:SetAttribute("Count", (id == "Taser" and 3) or (id == "Firecracker" and 2) or nil)
		t.TextureId = "rbxassetid://1"
		t.Parent = id == "Taser" and me or bp
	end
	player:SetAttribute("NVLeft", 60)
end
player:SetAttribute("Battery", 72)
player:SetAttribute("Nerve", 80)
player:SetAttribute("Stamina", 100)
H.unwrap(H.workspaceRoot):SetAttribute("Act", SCENE == "night" and "SmallThings" or "Guest")
H.unwrap(H.workspaceRoot):SetAttribute("Clock", "9:42 PM")
R.Chapter.OnClientEvent:Fire("II. Small Things", "sub")
H.camera = { ViewportSize = touch and roblox.Vector2.new(844, 390) or roblox.Vector2.new(1920, 1080), CFrame = roblox.CFrame.new(0, 5, 0),
	WorldToScreenPoint = function() return roblox.Vector3.new(400, 200, 10), true end, WorldToViewportPoint = function() return roblox.Vector3.new(400, 200, 10), true end }
R.Objectives.OnClientEvent:Fire(SCENE == "night" and {
	{ Id = "OrderPizza", Text = "Order pizza", Done = false, Steps = { { Text = "Read the pizza menu on the fridge", Done = false }, { Text = "Order from the kitchen phone", Done = false } }, StepsDone = 0,
		Current = "Read the pizza menu on the fridge", Targets = { roblox.Vector3.new(8, 5, -9) } },
	{ Id = "Popcorn", Text = "Make popcorn", Done = false, Steps = { { Text = "Get popcorn from the kitchen cupboard", Done = false }, { Text = "Put it in the microwave", Done = false } }, StepsDone = 0, Current = "Get popcorn from the kitchen cupboard", Targets = {} },
	{ Id = "Windows", Text = "Close the upstairs windows", Done = false, Steps = {}, Targets = {} },
} or {
	{ Id = "Call911", Text = "He's in the house", Done = false, Steps = { { Text = "Call 911: upstairs bathroom window", Done = false } }, StepsDone = 0,
		Current = "Call 911: upstairs bathroom window", Targets = { roblox.Vector3.new(20, 18, -30) } },
	{ Id = "Car", Text = "Escape in the car", Done = false, Optional = true, Steps = {}, Targets = {} },
})
frames(5)
if process.env.SETTLE then ctx.HUD._settle() frames(3) end -- (SETTLE=1: the objective box at rest)
-- (the side offers: attribute signals don't fire here, so they're refreshed by hand)
for _, m in { "Offers", "Prank", "Starter", "WeaponRoll" } do
	if ctx[m] and ctx[m]._refresh then
		ctx[m]._refresh()
	end
end
if SCENE == "night" then
	R.Thought.OnClientEvent:Fire("The popcorn's in the pantry. Then the microwave.", nil)
elseif SCENE == "hunt" then
	H.unwrap(H.workspaceRoot):SetAttribute("Power", false)
	player:SetAttribute("Stamina", 38)
	player:SetAttribute("Sprinting", true)
	player:SetAttribute("Nerve", 30)
	R.Notify.OnClientEvent:Fire("He's in the house. Call 911 from the bathroom window upstairs.", "danger")
	R.Caption.OnClientEvent:Fire("[Heavy footsteps, running]")
elseif SCENE == "slam" then -- (v182) he's behind you, you're through a door
	player:SetAttribute("SlamDoor", "Den")
elseif SCENE == "heartbeat" then
	player:SetAttribute("Hiding", "Hall closet")
	R.Heartbeat.OnClientEvent:Fire({ Id = 7, Start = os.clock() - 1.4, Beats = { { T = 1.2, Side = "L" }, { T = 2.2, Side = "R" }, { T = 3.0, Side = "L" } }, Travel = 1.3, Window = 0.4, Misses = 3, Forgive = true })
elseif SCENE == "hiding" then
	player:SetAttribute("Hiding", "Hall closet")
	R.Caption.OnClientEvent:Fire("[Wet, rasping breathing, very close]")
elseif SCENE == "settings" then
	ctx.Settings.open()
elseif SCENE == "admin_testers" then
	-- (v163) the owner's TESTERS tab
	player:SetAttribute("IsOwner", true)
	player:SetAttribute("IsAdmin", true)
	R.AdminReply.OnClientEvent:Fire(nil, { TesterList = { { Id = 1, Name = "SamTheTester" }, { Id = 2, Name = "bo_plays" }, { Id = 3, Name = "lazytoast" } } })
	mods.Admin._open(process.env.TAB or "TESTERS")
	R.AdminReply.OnClientEvent:Fire(nil, { TesterList = { { Id = 1, Name = "SamTheTester" }, { Id = 2, Name = "bo_plays" }, { Id = 3, Name = "lazytoast" } } })
	R.AdminReply.OnClientEvent:Fire("✅ SamTheTester is a tester: full admin panel + every pass, in any server they join.")
elseif SCENE == "roll" then
	-- (v161) the Weapon Roll's window
	player:SetAttribute("RollsSinceEpic", 3)
	player:SetAttribute("RollsSinceLegendary", 17)
	ctx.WeaponRoll.open()
elseif SCENE == "spin" then
	-- (v161) the spin, part way through (RenderStepped never runs here: the strip as built), and a rolled weapon in the hotbar
	ctx.WeaponRoll._spin("Katana", "Rare", 4, 12)
	for _, k in { "Katana", "Gun" } do
		local t = H.Instance.new("Tool")
		t.Name = k
		t:SetAttribute("ItemId", k)
		t:SetAttribute("Label", k)
		t:SetAttribute("Emoji", ctx.Config.Weapons.List[k].Emoji)
		t:SetAttribute("Tier", ctx.Config.Weapons.List[k].Tier)
		t:SetAttribute("Count", k == "Gun" and 5 or nil)
		t:SetAttribute("ReadyAt", k == "Gun" and (os.clock() + 2) or nil)
		t.TextureId = ""
		t.Parent = H.unwrap(player):FindFirstChildOfClass("Backpack")
	end
	frames(3)
elseif SCENE == "tips" then
	-- (v166) the survival tips' card as the hunt starts
	R.Notice.OnClientEvent:Fire(table.clone(ctx.Story.SurvivalTips))
elseif SCENE == "captured" then
	player:SetAttribute("Captured", true)
	R.Notify.OnClientEvent:Fire("He's got you. STRUGGLE to get free, or wait for a friend.", "danger")
end
local function workspaceNow(): number
	return os.clock()
end
if SCENE == "dialogue" then
	ctx.Remotes.Dialogue.OnClientEvent:Fire({ Speaker = "Delivery man", Text = "Creek Road's going under. I'm the last one getting through tonight.", ChooserId = 1 })
end
if SCENE == "vote" then
	player:SetAttribute("StatNights", 6)
	player:SetAttribute("StatEscapes", 2)
	player:SetAttribute("StatEndless", 254)
	R.Vote.OnClientEvent:Fire({ Normal = 1, Hard = 0, Nightmare = 0, Endless = 1, Total = 3, Left = 12, Mine = "Endless", CanSkip = true, Skip = 1, SkipNeed = 3 })
elseif SCENE == "endless" then
	player:SetAttribute("StatEndless", 254)
	local ws = H.unwrap(H.workspaceRoot)
	ws:SetAttribute("Endless", true)
	ws:SetAttribute("EndlessLevel", 3)
	ws:SetAttribute("EndlessStart", os.time() - 123)
elseif SCENE == "card_endless" then
	mods.Ending._showCard({
		Headline = "3:47", Good = false, Line = "He got you on level 6.", Endless = { Seconds = 227, Text = "3:47", Level = 6, Best = 254, NewBest = false, Supplies = 2, World = 611 }, ReturnToLobby = true, RestartIn = 35,
		Coins = { Total = 68, Lines = { { "Lasted 3:47", 38 }, { "Supplies x2", 30 } }, Balance = 1240, LevelBefore = 4, Level = 4, XP = 30, XPNext = 400, Gifts = { Tonight = 2, Total = 7, Next = "First Snow", NextAt = 10 } },
	})
elseif SCENE == "haunt" then -- (v183) dead, watching a friend, HAUNT HIM and the revive
	player:SetAttribute("Dead", true)
	player:SetAttribute("Captured", true)
	player:SetAttribute("HauntAt", workspaceNow() + (tonumber(process.env.LEFT) or 0))
	for _, m in { "Offers", "Prank", "WeaponRoll" } do
		if ctx[m] and ctx[m]._refresh then
			ctx[m]._refresh()
		end
	end
	H.camera = H.camera or { ViewportSize = touch and roblox.Vector2.new(844, 390) or roblox.Vector2.new(1920, 1080), CFrame = roblox.CFrame.new() }
	mods.Spectate.begin()
	frames(12)
elseif SCENE == "card" or SCENE == "card_dead" then
	-- the result card after a night, as the server sends it (a win; or dead, with the revive offer)
	local dead = SCENE == "card_dead"
	mods.Ending._showCard({
		Headline = dead and "HE GOT YOU" or "YOU SURVIVED", Good = not dead, Line = dead and "Second time he caught you." or "The police got here in time.",
		EndingTitle = dead and nil or "Sirens", Duration = "14:21", WinTime = not dead and "14:21" or nil,
		RestartIn = not process.env.COOP and 35 or nil, ReturnToLobby = true, Revive = dead or nil, ReviveIn = dead and not process.env.COOP and 20 or nil, Spectate = dead and process.env.COOP ~= nil or nil, Haunt = dead and process.env.COOP ~= nil or nil, BeHim = dead and process.env.COOP ~= nil or nil,
		Coins = { Total = 140, Lines = { { "Night survived", 100 }, { "Streak +25%", 25 }, { "Quest", 15 } }, Balance = 1240, LevelBefore = 4, Level = 5, XP = 30, XPNext = 400 },
	})
end
frames(12)
end

-- (v164) CHAT=1: Roblox's chat window open at the top left (340 x 230): what sits under it moves down
if process.env.CHAT and mods.ChatDodge then
	mods.ChatDodge._force(true, { 0, 340, 230 })
	frames(6)
end

-- the tree, as plain data
local function udim2(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
local function col(c) return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end
local function get(i, k)
	local ok, v = pcall(function() return i[k] end)
	return ok and v or nil
end
local function node(i)
	local n: any = { c = i.ClassName, n = i.Name, ch = {} }
	if i:IsA("GuiObject") then
		n.vis = i.Visible
		n.pos = udim2(i.Position)
		n.size = udim2(i.Size)
		n.anchor = { i.AnchorPoint.X, i.AnchorPoint.Y }
		n.bg = col(i.BackgroundColor3)
		n.bgT = i.BackgroundTransparency
		n.z = i.ZIndex
		n.order = i.LayoutOrder
		n.auto = tostring(i.AutomaticSize):match("%.(%w+)$")
		n.rot = i.Rotation
		n.clip = get(i, "ClipsDescendants")
		if i:IsA("TextLabel") or i:IsA("TextButton") or i:IsA("TextBox") then
			n.text = i.Text
			n.ts = i.TextSize
			n.tc = col(i.TextColor3)
			n.tt = i.TextTransparency
			n.scaled = i.TextScaled
			n.wrap = i.TextWrapped
			n.rich = i.RichText
			n.xa = tostring(i.TextXAlignment):match("%.(%w+)$")
			n.ya = tostring(i.TextYAlignment):match("%.(%w+)$")
			local f = get(i, "Font") or get(i, "FontFace")
			n.font = f and (tostring(f):match("%.(%w+)$") or tostring(f)) or nil
			n.stroke = get(i, "TextStrokeTransparency")
		end
		if i:IsA("ImageLabel") or i:IsA("ImageButton") then
			n.img = i.Image
			n.ic = col(i.ImageColor3)
			n.it = i.ImageTransparency
		end
	elseif i:IsA("ScreenGui") then
		n.en = i.Enabled
		n.order = i.DisplayOrder
		n.inset = i.IgnoreGuiInset
	elseif i:IsA("UIListLayout") then
		n.dir = tostring(i.FillDirection):match("%.(%w+)$")
		n.pad = { i.Padding.Scale, i.Padding.Offset }
		n.ha = tostring(i.HorizontalAlignment):match("%.(%w+)$")
		n.va = tostring(i.VerticalAlignment):match("%.(%w+)$")
		n.sort = tostring(i.SortOrder):match("%.(%w+)$")
	elseif i:IsA("UIGridLayout") then
		n.cell = udim2(i.CellSize)
		n.cpad = udim2(i.CellPadding)
		n.dir = tostring(i.FillDirection):match("%.(%w+)$")
		n.max = i.FillDirectionMaxCells
		n.corner = tostring(i.StartCorner):match("%.(%w+)$")
		n.sort = tostring(i.SortOrder):match("%.(%w+)$")
	elseif i:IsA("UIPadding") then
		n.p = { i.PaddingTop.Offset, i.PaddingRight.Offset, i.PaddingBottom.Offset, i.PaddingLeft.Offset }
	elseif i:IsA("UICorner") then
		n.r = { i.CornerRadius.Scale, i.CornerRadius.Offset }
	elseif i:IsA("UIStroke") then
		n.sc = col(i.Color)
		n.th = i.Thickness
		n.st = i.Transparency
	elseif i:IsA("UIScale") then
		n.scale = i.Scale
	elseif i:IsA("UIGradient") then
		n.grot = i.Rotation
		n.gt = {}
		for _, k in i.Transparency.Keypoints do table.insert(n.gt, { k.Time, k.Value }) end
		n.gc = {}
		for _, k in i.Color.Keypoints do table.insert(n.gc, { k.Time, col(k.Value) }) end
	elseif i:IsA("UISizeConstraint") then
		n.max = { i.MaxSize.X, i.MaxSize.Y }
		n.min = { i.MinSize.X, i.MinSize.Y }
	end
	for _, c in i:GetChildren() do
		if c:IsA("GuiBase2d") or c:IsA("UIComponent") or c:IsA("UIBase") then
			table.insert(n.ch, node(c))
		end
	end
	return n
end
local out = {}
for _, g in H.unwrap(pg):GetChildren() do
	if g:IsA("ScreenGui") then
		table.insert(out, node(g))
	end
end
fs.writeFile(OUT, serde.encode("json", { scene = SCENE, touch = touch, hotbar = false, guis = out }))
print("wrote " .. OUT .. " (" .. #out .. " screens)")
