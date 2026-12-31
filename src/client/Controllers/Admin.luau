--[[
	Admin — the owner's test panel (server: AdminService). Only built when the server has marked
	this player IsAdmin; every button just asks the server, which checks the UserId again.

	A small ADMIN pill in the top right corner (or F2) opens it. Tabs:
		NIGHT     start now (Normal / Hard), jump to any act, next act, restart act / house,
		          call help, police in 5 s
		HIM       hunt / hunt me / lurk / offstage / appear / freeze / bring him to me / trap,
		          X-ray (see him through walls)
		ME        invisible to him, all items, battery, nerve, free, revive, teleport to a room
		SHOP      every pass on/off for you (this server, not saved), the paid gear (rocket, taser,
		          spray, energy drinks, firecrackers), become him, saved rocket / revive
		TROLL     (v149) pick a player or everyone: jumpscare, blind, whisper, footsteps, shake, fling,
		          launch, spin, freeze, trip, tiny, giant, bring / go to, sic him on them, him behind
		          them, him peeking at them, flicker their lights (the lobby: the ones without him)
		EVENTS    fire any scripted event
		ENDINGS   trigger any ending
		COINS     give yourself coins (saved like any others); the only tab in the lobby
	A line of live debug (act, his state, difficulty, police timer) sits beside the pill.

	The Admin panel pass (v106, Pass_AdminPanel): the same panel in a night, without SHOP, COINS
	and the free revive (the server refuses those too); nothing in the lobby. Trolls only with
	friends in the server, never on the owner.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Admin = {}
local ctx
local player = Players.LocalPlayer

local panel: Frame
local body: ScrollingFrame
local status: TextLabel
local debugLine: TextLabel
local tabs: { [string]: TextButton } = {}
local current = "NIGHT"
local info = { Rooms = {}, Events = {}, Endings = {}, Acts = { "Evening", "SmallThings", "SomeoneElse", "Guest" } }
local xray: Highlight? = nil
local built = false
local testerList: { any }? = nil -- (v163) the owner's testers, from the server
-- a pass holder, not the owner
local function limited(): boolean
	return not player:GetAttribute("IsAdmin")
end

local function send(cmd: string, arg: string?)
	status.Text = "…"
	ctx.Remotes.Admin:FireServer(cmd, arg)
end

local function clear()
	for _, c in body:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function section(text: string, order: number)
	ctx.UI.label({
		Size = UDim2.new(1, 0, 0, 22),
		Text = text,
		Font = ctx.UI.Font.Bold,
		TextSize = 13,
		TextColor3 = ctx.UI.Color.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		Parent = body,
	})
end

local function row(order: number): Frame
	local r = ctx.UI.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = body })
	ctx.UI.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 38), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	return r
end

local function btn(parent: Instance, text: string, onClick: () -> (), danger: boolean?)
	local b = ctx.UI.new("TextButton", {
		Text = text,
		Font = ctx.UI.Font.Bold,
		TextSize = 14,
		TextWrapped = true,
		TextColor3 = danger and Color3.fromRGB(255, 120, 110) or ctx.UI.Color.Text,
		BackgroundColor3 = Color3.fromRGB(30, 30, 36),
		AutoButtonColor = true,
		Parent = parent,
	})
	ctx.UI.corner(b, 8)
	ctx.UI.stroke(b, Color3.new(1, 1, 1), 1, 0.8)
	b.Activated:Connect(onClick)
	return b
end

local function setXray(on: boolean)
	if xray then
		xray:Destroy()
		xray = nil
	end
	if on then
		local curtis = workspace:FindFirstChild("Curtis", true)
		if curtis then
			local h = Instance.new("Highlight")
			h.FillColor = Color3.fromRGB(255, 60, 60)
			h.FillTransparency = 0.6
			h.OutlineColor = Color3.fromRGB(255, 200, 200)
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.Adornee = curtis
			h.Parent = curtis
			xray = h
		end
	end
end

local RENDER = {}
local show: (string) -> () -- (below: the TROLL tab redraws itself)
RENDER.NIGHT = function()
	section("START (from the waiting room)", 1)
	local r1 = row(2)
	btn(r1, "Start: Normal", function() send("start", "Normal") end)
	btn(r1, "Start: Hard", function() send("start", "Hard") end)
	btn(r1, "Start: Nightmare", function() send("start", "Nightmare") end)
	btn(r1, "Start: Endless", function() send("start", "Endless") end)
	section("JUMP TO ACT", 3)
	local r2 = row(4)
	for _, a in info.Acts do
		btn(r2, a, function() send("act", a) end)
	end
	local r3 = row(5)
	btn(r3, "Next act ▸", function() send("nextact") end)
	btn(r3, "Restart this act", function() send("restartact") end)
	section("HELP", 6)
	local r4 = row(7)
	btn(r4, "Call police (phone)", function() send("help", "Phone") end)
	btn(r4, "Neighbor calls", function() send("help", "Neighbor") end)
	btn(r4, "Car escape help", function() send("help", "Car") end)
	btn(r4, "Police in 5s", function() send("police") end)
	section("SECRET ENDING", 12)
	local r7 = row(13)
	btn(r7, "Start the family dinner", function() send("finale") end, true)
	section("CUTSCENES (preview)", 10)
	local r6 = row(11)
	for _, c in { "LightsOut", "HeComesDown", "TiedUp" } do
		btn(r6, c, function() send("cut", c) end)
	end
	section("RESET", 8)
	local r5 = row(9)
	btn(r5, "Reset the house", function() send("restart") end, true)
end
RENDER.HIM = function()
	local r = row(1)
	btn(r, "Hunt", function() send("ai", "hunt") end)
	btn(r, "Hunt ME", function() send("ai", "huntme") end)
	btn(r, "Lurk", function() send("ai", "lurk") end)
	btn(r, "Offstage", function() send("ai", "offstage") end)
	btn(r, "Show himself now", function() send("ai", "appear") end)
	btn(r, "Freeze / unfreeze", function() send("ai", "freeze") end)
	btn(r, "Bring him behind me", function() send("ai", "bring") end, true)
	btn(r, "Trap (basement)", function() send("ai", "trap") end)
	btn(r, "X-ray on/off", function()
		setXray(xray == nil)
		status.Text = xray and "X-ray on." or "X-ray off."
	end)
end
RENDER.ME = function()
	local r = row(1)
	btn(r, "Can't be caught", function() send("me", "god") end)
	btn(r, "Invisible to him", function() send("me", "ghost") end)
	btn(r, "All items", function() send("me", "items") end)
	btn(r, "Full battery", function() send("me", "battery") end)
	btn(r, "Full nerve + stamina", function() send("me", "heal") end)
	btn(r, "Free me", function() send("me", "free") end)
	if not limited() then
		btn(r, "Revive me (free)", function() send("me", "revive") end)
	end
	section("TELEPORT", 2)
	local r2 = row(3)
	for _, room in info.Rooms do
		btn(r2, room, function() send("tp", room) end)
	end
end
RENDER.EVENTS = function()
	local r = row(1)
	for _, id in info.Events do
		btn(r, id, function() send("event", id) end)
	end
end
local function fmt(n: number): string
	local out = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
RENDER.COINS = function()
	section("GIVE YOURSELF COINS (saved, only you)", 1)
	local r = row(2)
	for _, n in { 100, 1000, 10000, 100000 } do
		btn(r, "+" .. fmt(n), function() send("coins", tostring(n)) end)
	end
	btn(r, "-1,000", function() send("coins", "-1000") end, true)
	section("AMOUNT", 3)
	local r2 = row(4)
	local box = ctx.UI.new("TextBox", {
		Text = "",
		PlaceholderText = "e.g. 5000",
		ClearTextOnFocus = false,
		Font = ctx.UI.Font.Bold,
		TextSize = 14,
		TextColor3 = ctx.UI.Color.Text,
		BackgroundColor3 = Color3.fromRGB(22, 22, 26),
		Parent = r2,
	})
	ctx.UI.corner(box, 8)
	btn(r2, "Give", function()
		local n = tonumber((box.Text:gsub("[,%s]", "")))
		if n then
			send("coins", tostring(math.floor(n)))
		else
			status.Text = "Type a number."
		end
	end)
	-- winter presents (saved like the real thing: unlocks the winter rewards)
	section("WINTER PRESENTS", 5)
	local r3 = row(6)
	for _, n in { 1, 5, 10 } do
		btn(r3, "+" .. n .. " 🎁", function() send("gifts", tostring(n)) end)
	end
	status.Text = "You have " .. fmt(tonumber(player:GetAttribute("Coins")) or 0) .. " coins."
end
-- the shop: every pass on/off for you (this server only), the paid gear, become him, saved credits
RENDER.SHOP = function()
	section("PASSES (on/off for you, this server only, not saved)", 1)
	local r = row(2)
	for _, p in ctx.Config.Shop.Passes do
		local b = btn(r, "", function() send("pass", p.Key) end)
		local function label()
			local on = player:GetAttribute("Pass_" .. p.Key) == true
			b.Text = (on and "✓ " or "") .. p.Name .. "  (" .. p.Price .. " R$)"
			b.TextColor3 = on and Color3.fromRGB(150, 235, 150) or ctx.UI.Color.Text
		end
		label()
		player:GetAttributeChangedSignal("Pass_" .. p.Key):Connect(label)
	end
	section("GEAR (in a night)", 3)
	local r2 = row(4)
	btn(r2, "🚀 Rocket launcher ×2", function() send("give", "Rocket") end)
	btn(r2, "⚡ Taser ×3", function() send("give", "Taser") end)
	btn(r2, "✱ Pepper spray ×2", function() send("give", "PepperSpray") end)
	btn(r2, "🥤 Energy drink ×2", function() send("give", "EnergyDrink") end)
	btn(r2, "🧨 Firecracker ×2", function() send("give", "Firecracker") end)
	btn(r2, "🔦 Flashlight", function() send("give", "Flashlight") end)
	section("ROLLED WEAPONS (in a night)", 7)
	local r4 = row(8)
	for _, k in (ctx.Config.Weapons and ctx.Config.Weapons.Order) or {} do
		local wspec = ctx.Config.Weapons.List[k]
		btn(r4, wspec.Emoji .. " " .. wspec.Name, function() send("give", k) end)
	end
	section("PRODUCTS (free for you)", 5)
	local r3 = row(6)
	btn(r3, "😈 Become him / stop", function() send("becomehim") end, true)
	btn(r3, "Saved rocket (next night)", function() send("rocketcredit") end)
	btn(r3, "Saved revive", function() send("revivecredit") end)
	btn(r3, "🎲 Weapon roll (spin)", function() send("weaponroll") end)
	btn(r3, "Revive me now", function() send("me", "revive") end)
end
-- trolls (v149): pick a player (or everyone), then what happens to them
local trollTarget: string? = nil -- a UserId as a string, or "all"
local trollConns: { RBXScriptConnection } = {}
RENDER.TROLL = function()
	for _, c in trollConns do
		c:Disconnect()
	end
	table.clear(trollConns)
	-- (v165, the owner: "make it so I can be jumpscared i cant even see how it is") the full panel can try the scare on itself
	if not limited() and ctx.Prank and ctx.Prank.scare then
		section("TRY IT ON YOURSELF", -2)
		local mine = row(-1)
		btn(mine, "😱 Jumpscare Everyone (just me)", function()
			panel.Visible = false
			task.delay(0.6, function()
				ctx.Prank.scare(player.DisplayName, "😱 That's what they see.")
			end)
		end)
	end
	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= player then
			table.insert(others, p)
		end
	end
	table.sort(others, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	-- (the one picked left: nobody picked)
	if trollTarget and trollTarget ~= "all" and not Players:GetPlayerByUserId(tonumber(trollTarget) or 0) then
		trollTarget = nil
	end
	if #others == 1 and not trollTarget then
		trollTarget = tostring(others[1].UserId)
	end
	section("WHO", 1)
	local r1 = row(2)
	local picks: { [string]: TextButton } = {}
	local function mark()
		for id, b in picks do
			local on = id == trollTarget
			b.BackgroundColor3 = on and Color3.fromRGB(255, 200, 120) or Color3.fromRGB(30, 30, 36)
			b.TextColor3 = on and Color3.fromRGB(15, 15, 15) or ctx.UI.Color.Text
		end
	end
	if #others == 0 then
		section("Nobody else is here yet.", 3)
	else
		for _, p in others do
			local id = tostring(p.UserId)
			picks[id] = btn(r1, p.DisplayName, function()
				trollTarget = id
				mark()
			end)
		end
		if #others > 1 then
			picks.all = btn(r1, "👥 EVERYONE", function()
				trollTarget = "all"
				mark()
			end, true)
		end
	end
	mark()
	local function troll(kind: string)
		if not trollTarget then
			status.Text = "Pick a player first."
			return
		end
		send("troll", kind .. "|" .. trollTarget)
	end
	section("SCREEN", 4)
	local r2 = row(5)
	btn(r2, "😱 Jumpscare", function() troll("scare") end, true)
	btn(r2, "🌑 Blind (4 s)", function() troll("blind") end)
	btn(r2, "👂 Whisper in their ear", function() troll("whisper") end)
	btn(r2, "👣 Footsteps behind them", function() troll("steps") end)
	btn(r2, "📳 Shake", function() troll("shake") end)
	section("BODY", 6)
	local r3 = row(7)
	btn(r3, "🌀 Fling", function() troll("fling") end)
	btn(r3, "🚀 Launch", function() troll("launch") end)
	btn(r3, "💫 Spin", function() troll("spin") end)
	btn(r3, "🧊 Freeze (4 s)", function() troll("freeze") end)
	btn(r3, "🍌 Trip", function() troll("trip") end)
	btn(r3, "🐜 Tiny (15 s)", function() troll("tiny") end)
	btn(r3, "🗿 Giant (15 s)", function() troll("giant") end)
	btn(r3, "🧲 Bring to me", function() troll("bring") end)
	btn(r3, "➡️ Go to them", function() troll("goto") end)
	if ctx.Mode ~= "Lobby" then
		section("HIM", 8)
		local r4 = row(9)
		btn(r4, "😈 Sic him on them", function() troll("sic") end, true)
		btn(r4, "👤 Him right behind them", function() troll("behind") end, true)
		btn(r4, "👁 Peek round a corner", function() troll("show") end)
		btn(r4, "💡 Flicker their lights", function() troll("flicker") end)
	end
	-- (players coming and going: the list follows)
	local function again()
		task.defer(function()
			if panel.Visible and current == "TROLL" then
				show("TROLL")
			end
		end)
	end
	table.insert(trollConns, Players.PlayerAdded:Connect(again))
	table.insert(trollConns, Players.PlayerRemoving:Connect(again))
end
-- (v163) the owner only: friends who get this full panel and every pass, in any server (saved)
RENDER.TESTERS = function()
	section("ADD A TESTER (Roblox username): full admin panel + every game pass", 1)
	local r = row(2)
	local box = ctx.UI.new("TextBox", {
		Text = "",
		PlaceholderText = "username",
		ClearTextOnFocus = false,
		Font = ctx.UI.Font.Bold,
		TextSize = 14,
		TextColor3 = ctx.UI.Color.Text,
		BackgroundColor3 = Color3.fromRGB(22, 22, 26),
		Parent = r,
	})
	ctx.UI.corner(box, 8)
	btn(r, "➕ Add tester", function()
		local name = (box.Text:gsub("^%s+", ""):gsub("%s+$", ""))
		if name == "" then
			status.Text = "Type their Roblox username."
			return
		end
		send("testeradd", name)
		box.Text = ""
	end)
	-- people in this server, one tap each
	local here = {}
	for _, p in Players:GetPlayers() do
		if p ~= player and not p:GetAttribute("IsAdmin") then
			table.insert(here, p)
		end
	end
	if #here > 0 then
		section("IN THIS SERVER", 3)
		local r2 = row(4)
		for _, p in here do
			btn(r2, "➕ " .. p.DisplayName, function() send("testeradd", p.Name) end)
		end
	end
	section("TESTERS (tap to remove)", 5)
	local r3 = row(6)
	if testerList == nil then
		send("testers")
		ctx.UI.label({ Text = "Loading...", TextSize = 13, TextColor3 = ctx.UI.Color.Dim, Parent = r3 })
	elseif #testerList == 0 then
		ctx.UI.label({ Text = "None yet.", TextSize = 13, TextColor3 = ctx.UI.Color.Dim, Parent = r3 })
	else
		for _, t in testerList do
			btn(r3, "✕ " .. tostring(t.Name), function() send("testerremove", tostring(t.Id)) end, true)
		end
	end
	section("Saved for every server. Testers are left off the boards; they can't troll you.", 7)
end

RENDER.ENDINGS = function()
	local r = row(1)
	for _, k in info.Endings do
		btn(r, k, function() send("ending", k) end, true)
	end
end

function show(tab: string)
	current = tab
	for name, b in tabs do
		b.BackgroundColor3 = name == tab and Color3.fromRGB(240, 236, 228) or Color3.fromRGB(30, 30, 36)
		b.TextColor3 = name == tab and Color3.fromRGB(15, 15, 15) or ctx.UI.Color.Text
	end
	clear()
	RENDER[tab]()
end

-- (v163) what was built, so it can be built again when you become (or stop being) a tester mid-visit
local builtFull: boolean? = nil
local live: { RBXScriptConnection } = {}
local liveGui: { Instance } = {}
local function teardown()
	for _, c in live do
		c:Disconnect()
	end
	for _, g in liveGui do
		g:Destroy()
	end
	live, liveGui = {}, {}
	tabs = {}
	built = false
	setXray(false)
end

local function build()
	if built then
		return
	end
	built = true
	builtFull = not limited()
	local UI = ctx.UI
	local pill = UI.new("TextButton", {
		Name = "AdminPill",
		-- (v186: in the top right corner, over JOURNAL / PHONE; it sat on the objective box)
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 6),
		Size = UDim2.fromOffset(74, 26),
		Text = "ADMIN",
		Font = UI.Font.Bold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(255, 200, 120),
		BackgroundColor3 = Color3.fromRGB(20, 20, 24),
		BackgroundTransparency = 0.2,
		ZIndex = 50,
		Parent = UI.Top,
	})
	UI.corner(pill, 13)
	UI.stroke(pill, Color3.fromRGB(255, 200, 120), 1, 0.4)
	debugLine = UI.label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -100, 0, 5),
		Size = UDim2.fromOffset(200, 28),
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(255, 200, 120),
		TextStrokeTransparency = 0.4,
		ZIndex = 50,
		Parent = UI.Top,
	})

	panel = UI.new("Frame", {
		Name = "AdminPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.96, 0, 0.86, 0),
		BackgroundColor3 = Color3.fromRGB(12, 12, 15),
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 40,
		Parent = UI.Top,
	})
	-- (a phone's screen: never wider than it)
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(540, 520), Parent = panel })
	UI.corner(panel, 12)
	UI.stroke(panel, Color3.fromRGB(255, 200, 120), 1.5, 0.5)
	UI.padding(panel, 14)
	UI.modal(panel)
	local head = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = panel })
	UI.label({ Size = UDim2.new(1, -40, 1, 0), Text = limited() and "ADMIN PANEL" or (player:GetAttribute("IsOwner") and "ADMIN  ·  owner" or "ADMIN  ·  tester"), Font = UI.Font.Bold, TextSize = 18, TextColor3 = Color3.fromRGB(255, 200, 120), TextXAlignment = Enum.TextXAlignment.Left, Parent = head })
	local close = UI.new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(30, 30), Text = "✕", Font = UI.Font.Bold, TextSize = 16, TextColor3 = UI.Color.Text, BackgroundColor3 = Color3.fromRGB(30, 30, 36), Parent = head })
	UI.corner(close, 8)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	local tabRow = UI.new("Frame", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Parent = panel })
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabRow })
	local lobby = ctx.Mode == "Lobby"
	if lobby then
		current = "COINS"
		debugLine.Visible = false
	end
	local names = lobby and { "COINS", "TROLL" } or (limited() and { "NIGHT", "HIM", "TROLL", "ME", "EVENTS", "ENDINGS" } or { "NIGHT", "HIM", "TROLL", "ME", "SHOP", "EVENTS", "ENDINGS", "COINS" })
	-- (v163) the owner manages testers, in the lobby or a night
	if player:GetAttribute("IsOwner") then
		names = table.clone(names)
		table.insert(names, "TESTERS")
	end
	for i, name in names do
		local b = UI.new("TextButton", { Size = UDim2.new(1 / #names, -6, 0, 32), Text = name, Font = UI.Font.Bold, TextSize = #names > 8 and 9 or (#names > 7 and 11 or 12), BackgroundColor3 = Color3.fromRGB(30, 30, 36), TextColor3 = UI.Color.Text, LayoutOrder = i, Parent = tabRow })
		UI.corner(b, 8)
		b.Activated:Connect(function()
			show(name)
		end)
		tabs[name] = b
	end
	body = UI.new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(1, 0, 1, -116),
		BackgroundTransparency = 1,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = panel,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	status = UI.label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 14, TextColor3 = Color3.fromRGB(255, 200, 120), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = panel })

	local function toggle()
		panel.Visible = not panel.Visible
		if panel.Visible then
			show(current)
		end
	end
	pill.Activated:Connect(toggle)
	table.insert(liveGui, pill)
	table.insert(liveGui, debugLine)
	table.insert(liveGui, panel)
	table.insert(live, UserInputService.InputBegan:Connect(function(io, processed)
		if not processed and io.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end))

	table.insert(live, ctx.Remotes.AdminReply.OnClientEvent:Connect(function(text, data)
		if type(data) == "table" and data.TesterList then
			testerList = data.TesterList
			if panel.Visible and current == "TESTERS" then
				show(current)
			end
		elseif type(data) == "table" then
			info = data
			if panel.Visible then
				show(current)
			end
		end
		if type(text) == "string" then
			status.Text = text
		end
	end))
	ctx.Remotes.Admin:FireServer("info")
	if limited() then
		status.Text = "Nights you use this on pay no coins and don't count for records."
	end

	-- live debug line
	local acc = 0
	table.insert(live, RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local eta = workspace:GetAttribute("PoliceETA")
		-- (the rest on a second line, so it never reaches the objective box)
		local more = {}
		if typeof(eta) == "number" then
			table.insert(more, "police " .. math.max(0, math.ceil(eta - workspace:GetServerTimeNow())) .. "s")
		end
		if player:GetAttribute("AdminGhost") then
			table.insert(more, "GHOST")
		end
		if player:GetAttribute("AdminGod") then
			table.insert(more, "CAN'T BE CAUGHT")
		end
		debugLine.Text = string.format("%s · %s · %s\n%s",
			tostring(workspace:GetAttribute("Act") or "-"),
			tostring(workspace:GetAttribute("IntruderState") or "-"),
			tostring(workspace:GetAttribute("Difficulty") or "Normal"),
			table.concat(more, " · "))
		-- (the X-ray follows him if his model is rebuilt)
		if xray and not xray.Parent then
			setXray(true)
		end
	end))
end

function Admin.init(c)
	ctx = c
end

-- (tests / ui_dump) build the panel and open a tab
function Admin._open(tab: string)
	build()
	panel.Visible = true
	current = tab
	show(tab)
end

function Admin.start()
	local function check()
		-- (the pass: only in a night's server, never the lobby)
		local want = player:GetAttribute("IsAdmin") or (player:GetAttribute("Pass_AdminPanel") and ctx.Mode ~= "Lobby")
		-- (v163: made a tester or taken off the list mid-visit: the panel is rebuilt as the right one)
		if built and (not want or builtFull ~= (not limited())) then
			teardown()
		end
		if want then
			build()
		end
	end
	check()
	player:GetAttributeChangedSignal("IsAdmin"):Connect(check)
	player:GetAttributeChangedSignal("IsOwner"):Connect(check)
	player:GetAttributeChangedSignal("Pass_AdminPanel"):Connect(check)
end

return Admin
