--[[
	HUD — clock, room name (Host), captions, notifications, chapter cards, the journal,
	inventory, stamina/battery, police ETA, struggle/call/breath meters and control hints.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local HUD = {}
local ctx
local player = Players.LocalPlayer

local UI
local root: Frame
local captionList: Frame
local notifyList: Frame
local journal: Frame
local journalList: Frame
local journalOpen = false
local objectives = {}

local ITEM_ORDER = { "Flashlight", "Rocket", "Taser", "PepperSpray", "EnergyDrink", "Firecracker", "Walkie", "HouseKeys", "CarKeys", "BasementKey", "ElectricalTape", "Poker", "Multitool", "Scissors", "Remote", "PopcornBag", "PopcornBowl", "Firewood", "Matches" }
local TOOL_ITEMS = { Flashlight = true, Taser = true, PepperSpray = true, Rocket = true, EnergyDrink = true, Firecracker = true }
local ITEM_NAMES = {
	Flashlight = "Flashlight",
	Walkie = "Walkie-talkie",
	PepperSpray = "Pepper spray",
	Taser = "Taser",
	Rocket = "Rocket launcher",
	EnergyDrink = "Energy drink",
	Firecracker = "Firecracker",
	HouseKeys = "House keys",
	CarKeys = "Car keys",
	BasementKey = "Basement key",
	ElectricalTape = "Electrical tape",
	Poker = "Fire poker",
	Multitool = "Multitool",
	Scissors = "Scissors",
	Remote = "TV remote",
	PopcornBag = "Bag of popcorn",
	PopcornBowl = "Bowl of popcorn",
	Firewood = "Firewood",
	Matches = "Matches",
}

local ACT_NAMES = {
	Lobby = "",
	Evening = "I. Friday Night",
	SmallThings = "II. Small Things",
	SomeoneElse = "III. Someone Else",
	Guest = "IV. The Guest",
}

---------------------------------------------------------------------------
-- Captions & notifications
---------------------------------------------------------------------------
local recentCaptions = {}

function HUD.caption(text: string, _position: Vector3?)
	if recentCaptions[text] and os.clock() - recentCaptions[text] < 1.5 then
		return
	end
	local isSound = text:sub(1, 1) == "["
	-- (v139) sound captions only for those who turned them on in Settings
	if isSound and ctx.Settings and ctx.Settings.captionsOn and not ctx.Settings.captionsOn() then
		return
	end
	-- sound captions are extras: skip them while something else is being said (spoken lines
	-- and answers to what you just did always show, once the screen is clear of cards)
	if isSound and ctx.Pace and not ctx.Pace.tryTake(1.6) then
		return
	end
	if not isSound and ctx.Pace and ctx.Pace.blocked() then
		local act = workspace:GetAttribute("Act")
		task.spawn(function()
			local t0 = os.clock()
			while ctx.Pace.blocked() do
				if os.clock() - t0 > 8 or ctx.Pace.stale(act) then
					return
				end
				task.wait(0.2)
			end
			HUD.caption(text, _position)
		end)
		return
	end
	recentCaptions[text] = os.clock()
	local box = UI.box({
		BackgroundTransparency = 1,
		LayoutOrder = math.floor(os.clock() * 100),
		Parent = captionList,
	}, { 4, 10 })
	local stroke = box:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Transparency = 1
	local l = UI.fitLabel({
		Text = text,
		TextSize = 18,
		Font = isSound and UI.Font.Bold or UI.Font.Body,
		TextColor3 = isSound and Color3.fromRGB(205, 205, 195) or UI.Color.Text,
		TextTransparency = 1,
		Parent = box,
	}, 560)
	UI.tween(l, 0.25, { TextTransparency = 0 })
	UI.tween(box, 0.25, { BackgroundTransparency = 0.35 })
	UI.tween(stroke, 0.25, { Transparency = 0.9 })
	local kids = {}
	for _, c in captionList:GetChildren() do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids > 4 then
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		kids[1]:Destroy()
	end
	local life = math.clamp(#text / 18, 3.5, 8)
	task.delay(life, function()
		if box.Parent then
			UI.tween(l, 0.6, { TextTransparency = 1 })
			UI.tween(box, 0.6, { BackgroundTransparency = 1 })
			UI.tween(stroke, 0.6, { Transparency = 1 })
			task.wait(0.6)
			box:Destroy()
		end
	end)
end

local KIND_COLOR = {}
local lastEtaSecond = -1

-- Toasts don't land on top of a thought line or a conversation: they wait until the screen
-- has been clear for a moment, then come in one by one ("done" ticks are instant feedback).
local pendingNotes = {}
local pumping = false
local showNote

local function screenBusy(): boolean
	return (ctx.Thoughts ~= nil and ctx.Thoughts.isShowing()) or (ctx.Dialogue ~= nil and ctx.Dialogue.isOpen())
end

local function pumpNotes()
	if pumping then
		return
	end
	pumping = true
	while #pendingNotes > 0 do
		if ctx.Pace then
			-- (v152: "not enough time to read anything": 4 s apart, each up 7 s, two at most on screen)
			ctx.Pace.take(4)
		else
			local clearFor = 0
			while clearFor < 1.2 do
				task.wait(0.1)
				clearFor = screenBusy() and 0 or clearFor + 0.1
			end
		end
		local n = table.remove(pendingNotes, 1)
		-- stale notes are dropped (an objective or a danger note keeps a little longer)
		local keep = (n[2] == "objective" or n[2] == "danger" or n[2] == "done" or n[2] == "text") and 20 or 10
		if os.clock() - (n[3] or 0) <= keep and not (ctx.Pace and ctx.Pace.stale(n[4])) then
			showNote(n[1], n[2])
		else
			ctx.Pace.FreeAt = 0
		end
	end
	pumping = false
end

function HUD.notify(text: string, kind: string?)
	-- every note takes its turn (the same text twice in the queue is noise)
	for _, n in pendingNotes do
		if n[1] == text then
			return
		end
	end
	-- done before it was even announced: just the tick
	if kind == "done" and text:sub(1, 6) == "Done: " then
		local announced = "New objective: " .. text:sub(7)
		for i = #pendingNotes, 1, -1 do
			if pendingNotes[i][1] == announced then
				table.remove(pendingNotes, i)
			end
		end
	end
	table.insert(pendingNotes, { text, kind, os.clock(), workspace:GetAttribute("Act") })
	task.spawn(pumpNotes)
end

showNote = function(text: string, kind: string?)
	if ctx.Effects then
		-- each kind of note has its own sound: a tick for progress, a sting for danger
		local snd = ({ done = "ObjectiveDone", danger = "DangerSting", objective = "NotifyHigh" })[kind or ""] or "NotifyLow"
		ctx.Effects.playSound(snd, nil, { Caption = false })
	end
	local color = KIND_COLOR[kind or "info"] or UI.Color.Text
	local frame = UI.new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = UI.Color.Panel,
		BackgroundTransparency = 0.25,
		LayoutOrder = math.floor(os.clock() * 100),
		Parent = notifyList,
	})
	UI.corner(frame, 8)
	UI.stroke(frame, Color3.new(1, 1, 1), 1, 0.88)
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = frame })
	UI.new("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = color, Parent = frame })
	UI.label({
		Size = UDim2.new(1, -12, 0, 0),
		Position = UDim2.fromOffset(12, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		TextSize = 17,
		Font = (kind == "danger" or kind == "objective") and UI.Font.Bold or UI.Font.Body,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	local kids = {}
	for _, c in notifyList:GetChildren() do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids > 2 then
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		kids[1]:Destroy()
	end
	task.delay(7, function()
		if frame.Parent then
			UI.tween(frame, 0.5, { BackgroundTransparency = 1 })
			for _, d in frame:GetDescendants() do
				if d:IsA("TextLabel") then
					UI.tween(d, 0.5, { TextTransparency = 1 })
				elseif d:IsA("Frame") then
					UI.tween(d, 0.5, { BackgroundTransparency = 1 })
				end
			end
			task.wait(0.5)
			frame:Destroy()
		end
	end)
end

---------------------------------------------------------------------------
-- Chapter card
---------------------------------------------------------------------------
local chapterFrame: Frame
local chapterTitle: TextLabel
local chapterSub: TextLabel

function HUD.chapter(title: string, sub: string)
	-- wait for the role notice (or any notice) to be dismissed first
	if ctx.Notice and ctx.Notice.isOpen() then
		ctx.Notice.whenClear(function()
			task.wait(0.3)
			HUD.chapter(title, sub)
		end)
		return
	end
	-- (the act's own lines come after it, not over it)
	if ctx.Pace then
		ctx.Pace.FreeAt = math.max(ctx.Pace.FreeAt, os.clock() + 6.5)
	end
	chapterTitle.Text = title
	chapterSub.Text = sub
	chapterFrame.Visible = true
	chapterTitle.TextTransparency = 1
	chapterSub.TextTransparency = 1
	UI.tween(chapterTitle, 1.5, { TextTransparency = 0 })
	task.delay(0.6, function()
		UI.tween(chapterSub, 1.5, { TextTransparency = 0.15 })
	end)
	task.delay(6, function()
		if chapterTitle.Text == title then
			UI.tween(chapterTitle, 1.5, { TextTransparency = 1 })
			UI.tween(chapterSub, 1.5, { TextTransparency = 1 })
		end
	end)
end

---------------------------------------------------------------------------
-- Journal (objectives)
---------------------------------------------------------------------------
local objPanel: Frame
local objTitle: TextLabel
local objStep: TextLabel
local objProgress: TextLabel
local lastFocus = { Id = nil, Done = -1 }

-- the task the group should do next: the first unfinished required one, else any unfinished one
local function focusObjective()
	-- once help is on the way, staying alive is the only thing that matters (and once the police
	-- are out front, getting out the door: v125)
	for _, o in objectives do
		if o.Id == "GetOut" and not o.Done then
			return o
		end
	end
	for _, o in objectives do
		if o.Id == "Survive" and not o.Done then
			return o
		end
	end
	for _, o in objectives do
		if not o.Done and not o.Optional then
			return o
		end
	end
	for _, o in objectives do
		if not o.Done then
			return o
		end
	end
	return nil
end
HUD.focusObjective = focusObjective

local function renderObjectivePanel()
	local o = focusObjective()
	if not o then
		objPanel.Visible = false
		return
	end
	objPanel.Visible = true
	objTitle.Text = o.Text
	objStep.Text = o.Current and ("›  " .. o.Current) or ""
	local total = #(o.Steps or {})
	objProgress.Text = total > 1 and string.format("Step %d of %d", math.min((o.StepsDone or 0) + 1, total), total) or ""
	-- a step just got done: a little flash
	if lastFocus.Id == o.Id and (o.StepsDone or 0) > lastFocus.Done then
		objPanel.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
		UI.tween(objPanel, 0.8, { BackgroundColor3 = UI.Color.Panel })
		if ctx.Effects then
			ctx.Effects.playSound("ObjectiveDone", nil, { Caption = false, Volume = 0.2 })
		end
	end
	lastFocus = { Id = o.Id, Done = o.StepsDone or 0 }
end

local function renderJournal()
	for _, c in journalList:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local order = 0
	local function line(text: string, size: number, color: Color3)
		order += 1
		UI.label({
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = text,
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
			LayoutOrder = order,
			Parent = journalList,
		})
	end
	for _, o in objectives do
		local mark = o.Done and "<font color=\"#d8d8d8\">✓</font> " or (o.Optional and "◦ " or "• ")
		line(mark .. (o.Done and ("<s>" .. o.Text .. "</s>") or o.Text), 16, o.Done and UI.Color.Dim or UI.Color.Text)
		if not o.Done then
			for _, st in o.Steps or {} do
				line("      " .. (st.Done and "<font color=\"#d8d8d8\">✓</font> <s>" .. st.Text .. "</s>" or "–  " .. st.Text), 14, st.Done and UI.Color.Dim or Color3.fromRGB(205, 200, 190))
			end
		end
	end
	renderObjectivePanel()
end

function HUD.setJournal(open: boolean)
	journalOpen = open
	journal.Visible = open
end

function HUD.toggleJournal()
	HUD.setJournal(not journalOpen)
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
local clockLabel: TextLabel
local actLabel: TextLabel
local roomLabel: TextLabel
local inventoryLabel: TextLabel
local hintLabel: TextLabel
local staminaBar: Frame
local staminaFill: Frame
local meterFrame: Frame
local meterFill: Frame
local meterLabel: TextLabel
local etaLabel: TextLabel
local etaBox: Frame
local hintBox: Frame
local slamBox: Frame -- (v182) Q · SLAM THE DOOR
local slamKey: TextLabel
local inventoryTop: Frame
local inventoryBottom: Frame
local crosshair: Frame

local function bar(parent, width, color)
	local frame = UI.new("Frame", {
		Size = UDim2.fromOffset(width, 6),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.5,
		Parent = parent,
	})
	UI.corner(frame, 3)
	local fill = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, Parent = frame })
	UI.corner(fill, 3)
	return frame, fill
end

-- (v165) the buy buttons as tiles: whatever a controller puts in HUD.OfferColumn keeps its own Text ("😱 JUMPSCARE EVERYONE
-- R$ 10"), drawn as an icon over a short name and the price
local TILE_W, TILE_H, TILE_GAP = 60, 60, 6
local TILE_NAMES = { PrankOffer = "SCARE ALL", BecomeHim = "BE HIM", RocketOffer = "ROCKET", NightVisionOffer = "NIGHT VISION", WeaponRollOffer = "WEAPON" }
function HUD._tile(b: TextButton)
	if b:GetAttribute("Tiled") then
		return
	end
	b:SetAttribute("Tiled", true)
	b.TextTransparency = 1
	b.TextStrokeTransparency = 1
	b.TextSize = 1
	b.TextScaled = false
	local icon = UI.new("TextLabel", {
		Name = "TileIcon", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 26),
		Text = "", TextScaled = true, Font = UI.Font.Bold, TextColor3 = Color3.new(1, 1, 1), Parent = b,
	})
	local name = UI.new("TextLabel", {
		Name = "TileName", BackgroundTransparency = 1, Position = UDim2.new(0, 2, 0, 31), Size = UDim2.new(1, -4, 0, 12),
		Text = "", TextScaled = true, Font = UI.Font.Bold, TextColor3 = b.TextColor3, Parent = b,
	})
	local price = UI.new("TextLabel", {
		Name = "TilePrice", BackgroundTransparency = 1, Position = UDim2.new(0, 2, 0, 44), Size = UDim2.new(1, -4, 0, 12),
		Text = "", TextScaled = true, Font = UI.Font.Bold, TextColor3 = Color3.fromRGB(255, 214, 120), Parent = b,
	})
	local function sync()
		local t = b.Text or ""
		local first, rest = string.match(t, "^%s*(%S+)%s*(.*)$")
		icon.Text = first or ""
		local p = string.match(rest or "", "(R%$%s*%d+)") or (string.find(string.lower(rest or ""), "free") and "FREE") or ""
		price.Text = string.gsub(p, "%s+", "")
		local n = TILE_NAMES[b.Name] or string.upper((string.gsub(string.gsub(rest or "", "R%$%s*%d+", ""), "%(.-%)", "")))
		if b.Name == "RocketOffer" and string.find(t, "STOP") then
			n = "STOP HIM"
		end
		name.Text = (string.gsub(n, "^%s+", ""))
	end
	sync()
	b:GetPropertyChangedSignal("Text"):Connect(sync)
end

local function build()
	root = UI.new("Frame", { Name = "HUD", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = UI.Root })
	local inset = GuiService:GetGuiInset()

	-- clock (top-left, under the Roblox top bar)
	-- the left column: time / act / room, and under it what you're carrying (on phones)
	local leftCol = UI.new("Frame", {
		Name = "Clock",
		Position = UDim2.fromOffset(18, inset.Y + 10),
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = root,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = leftCol })
	HUD.LeftColumn = leftCol -- (other controllers add small things under the inventory: Monster's buy button)
	-- (v165, the owner: "only the clickable UI needs to move... the UI kinda blocks my joystick") the buy buttons (🎲 / 🚀 /
	-- 😱 / BECOME HIM / night vision) live on the right, stacked up from just above the touch buttons (on a computer, the
	-- bottom right): never under Roblox's chat at the top left, never over the thumbstick at the bottom left
	local offerCol = UI.new("Frame", {
		Name = "Offers",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 0.62, 0),
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = root,
	})
	-- (small square tiles, like the lobby's dock: the icon, the name and the price under it, as many columns as the room
	-- between the objective and the touch buttons needs)
	UI.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(TILE_W, TILE_H),
		CellPadding = UDim2.fromOffset(TILE_GAP, TILE_GAP),
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		StartCorner = Enum.StartCorner.BottomRight,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = offerCol,
	})
	offerCol.AutomaticSize = Enum.AutomaticSize.None
	pcall(function()
		offerCol.ChildAdded:Connect(function(c)
			if c:IsA("TextButton") then
				HUD._tile(c)
			end
		end)
	end)
	HUD.OfferColumn = offerCol
	local clock = UI.box({ LayoutOrder = 1, Parent = leftCol }, { 6, 10 })
	UI.new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder, Parent = clock })
	clockLabel = UI.fitLabel({ Text = "", Font = UI.Font.Bold, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = clock }, 240)
	actLabel = UI.fitLabel({ Text = "", TextSize = 14, TextColor3 = Color3.fromRGB(200, 196, 186), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = clock }, 240)
	roomLabel = UI.fitLabel({ Text = "", TextSize = 14, TextColor3 = UI.Color.Accent, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = clock }, 240)
	inventoryTop = UI.box({ LayoutOrder = 2, Visible = false, Parent = leftCol }, { 6, 10 })

	-- police ETA (top center)
	etaBox = UI.box({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, inset.Y + 8),
		Visible = false,
		Parent = root,
	}, { 4, 12 })
	etaLabel = UI.fitLabel({
		Text = "",
		Font = UI.Font.Bold,
		TextSize = 17,
		TextColor3 = Color3.fromRGB(240, 240, 240),
		Parent = etaBox,
	}, 300)

	-- notifications (top center)
	notifyList = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, inset.Y + 38),
		Size = UDim2.fromOffset(400, 200),
		BackgroundTransparency = 1,
		Parent = root,
	})
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = notifyList })

	-- captions (bottom center)
	-- (in the bottom stack, above your thought line: Thoughts builds the stack)
	captionList = UI.new("Frame", {
		Name = "Captions",
		Size = UDim2.fromOffset(620, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = UI.Subtitles or root,
	})
	if not UI.Subtitles then
		captionList.AnchorPoint = Vector2.new(0.5, 1)
		captionList.Position = UDim2.new(0.5, 0, 1, -110)
	end
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = captionList })

	-- chapter card
	chapterFrame = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(800, 120), BackgroundTransparency = 1, Visible = false, Parent = root })
	chapterTitle = UI.label({ Size = UDim2.new(1, 0, 0, 64), Text = "", Font = UI.Font.Title, TextSize = 54, TextTransparency = 1, TextStrokeTransparency = 0.7, Parent = chapterFrame })
	chapterSub = UI.label({ Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 20, TextColor3 = UI.Color.Dim, TextTransparency = 1, Parent = chapterFrame })

	-- objective panel (top right; below the touch JOURNAL/PHONE buttons on phones)
	local topY = inset.Y + (UI.isTouch() and 54 or 10)
	objPanel = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, topY),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = UI.Color.Panel,
		BackgroundTransparency = 0.28,
		Visible = false,
		Parent = root,
	})
	UI.corner(objPanel, 8)
	UI.stroke(objPanel, Color3.new(1, 1, 1), 1, 0.88)
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = objPanel })
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = objPanel })
	-- (v138: the heading in the lobby's one red accent)
	UI.label({ Size = UDim2.new(1, 0, 0, 14), Text = "OBJECTIVE", Font = UI.Font.Bold, TextSize = 12, TextColor3 = Color3.fromRGB(226, 72, 66), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = objPanel })
	objTitle = UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "", Font = UI.Font.Bold, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = objPanel })
	objStep = UI.label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "", TextSize = 15, TextColor3 = Color3.fromRGB(215, 210, 200), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = objPanel })
	objProgress = UI.label({ Size = UDim2.new(1, 0, 0, 14), Text = "", TextSize = 11, TextColor3 = UI.Color.Dim, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 4, Parent = objPanel })

	-- journal (right, under the objective panel)
	journal = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, topY + 140),
		Size = UDim2.fromOffset(310, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = UI.Color.Panel,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = root,
	})
	UI.corner(journal, 10)
	UI.padding(journal, 12)
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = journal })
	UI.label({ Size = UDim2.new(1, 0, 0, 18), Text = "TONIGHT", Font = UI.Font.Bold, TextSize = 14, TextColor3 = UI.Color.Dim, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0, Parent = journal })
	journalList = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1, Parent = journal })
	UI.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = journalList })
	-- a way out if you ever get wedged in the furniture (reset is off: it would break captures)
	local stuck = UI.new("TextButton", {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(120, 28),
		Text = "I'm stuck",
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = UI.Color.Dim,
		BackgroundColor3 = Color3.fromRGB(24, 24, 26),
		BackgroundTransparency = 0.3,
		Parent = journal,
	})
	UI.corner(stuck, 6)
	UI.stroke(stuck, Color3.new(1, 1, 1), 1, 0.85)
	stuck.Activated:Connect(function()
		ctx.Remotes.Unstuck:FireServer()
		HUD.setJournal(false)
	end)
	local settingsBtn = stuck:Clone()
	settingsBtn.LayoutOrder = 3
	settingsBtn.Text = "Settings"
	settingsBtn.Parent = journal
	settingsBtn.Activated:Connect(function()
		HUD.setJournal(false)
		if ctx.Settings then
			ctx.Settings.open()
		end
	end)

	-- inventory (bottom-left)
	inventoryBottom = UI.box({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -18),
		Visible = false,
		Parent = root,
	}, { 6, 10 })
	inventoryLabel = UI.fitLabel({
		Text = "",
		TextSize = 14,
		LineHeight = 1.1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = inventoryBottom,
	}, 260)

	-- stamina + context meter + hints (bottom center)
	staminaBar, staminaFill = bar(root, 220, Color3.fromRGB(220, 220, 210))
	staminaBar.AnchorPoint = Vector2.new(0.5, 1)
	staminaBar.Position = UDim2.new(0.5, 0, 1, -28)
	meterFrame = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -60), Size = UDim2.fromOffset(320, 36), BackgroundTransparency = 1, Visible = false, Parent = root })
	meterLabel = UI.label({ Size = UDim2.new(1, 0, 0, 20), Text = "", Font = UI.Font.Bold, TextSize = 14, TextStrokeTransparency = 0.4, Parent = meterFrame })
	local mf, fill = bar(meterFrame, 320, UI.Color.Accent)
	mf.Position = UDim2.fromOffset(0, 24)
	meterFill = fill
	hintBox = UI.box({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16), -- (v160: was 6 px off the bottom, under an iPhone's home bar)
		BackgroundTransparency = 0.45,
		Visible = false,
		Parent = root,
	}, { 3, 10 })
	hintLabel = UI.fitLabel({
		Text = "",
		TextSize = 14,
		TextColor3 = Color3.fromRGB(190, 188, 182),
		Parent = hintBox,
	}, 680)

	-- (v182) he's behind you and you're through a door: big enough to read at a run, under the middle of the screen (touch has a button)
	slamBox = UI.new("Frame", {
		Name = "SlamBox",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.74),
		Size = UDim2.fromOffset(268, 52),
		BackgroundColor3 = Color3.fromRGB(10, 10, 12),
		BackgroundTransparency = 0.3,
		Visible = false,
		Parent = root,
	})
	UI.corner(slamBox, 10)
	UI.stroke(slamBox, UI.Color.Blood or Color3.fromRGB(170, 30, 30), 2, 0.1)
	slamKey = UI.label({ Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(34, 34), Text = "Q", Font = UI.Font.Bold, TextSize = 22, TextColor3 = Color3.fromRGB(16, 16, 18), Parent = slamBox })
	slamKey.BackgroundTransparency = 0
	slamKey.BackgroundColor3 = Color3.fromRGB(240, 238, 232)
	UI.corner(slamKey, 7)
	UI.label({ Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -62, 1, 0), Text = "SLAM THE DOOR", Font = UI.Font.Bold, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Parent = slamBox })

	crosshair = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, Parent = root })
	UI.corner(crosshair, 2)
end

---------------------------------------------------------------------------
-- Per-frame / attribute updates
---------------------------------------------------------------------------
local function updateInventory()
	local lines = {}
	for _, id in ITEM_ORDER do
		local n = player:GetAttribute("Item_" .. id)
		-- (the usable ones are in the hotbar; the battery shows here while you have the flashlight)
		if n and TOOL_ITEMS[id] and id ~= "Flashlight" then
			continue
		end
		if n then
			local line = ITEM_NAMES[id]
			if id == "Flashlight" then
				local b = math.floor(player:GetAttribute("Battery") or 0)
				line ..= string.format("  <font color=\"#%s\">%d%%</font>", b > 25 and "d8d4c8" or "dc4638", b)
				if player:GetAttribute("FlashlightOn") then
					line ..= "  (on)"
				end
			end
			table.insert(lines, line)
		end
	end
	inventoryLabel.Text = table.concat(lines, "\n")
end

-- (client Gear) lift the bottom-centre bits clear of the Roblox hotbar while it's showing
function HUD.setBottomLift(lift: number)
	if not staminaBar then
		return
	end
	staminaBar.Position = UDim2.new(0.5, 0, 1, -28 - lift)
	meterFrame.Position = UDim2.new(0.5, 0, 1, -60 - lift)
	hintBox.Position = UDim2.new(0.5, 0, 1, -16 - lift)
end

local function hintText(): string
	local touch = UI.isTouch()
	if workspace:GetAttribute("EndingActive") then
		return ""
	end
	if player:GetAttribute("Dead") then
		return ""
	end
	if player:GetAttribute("FinaleTied") then
		return "" -- (the finale card says when it's safe to struggle)
	end
	if player:GetAttribute("Captured") then
		return touch and "Mash STRUGGLE" or "Mash SPACE to struggle"
	end
	if player:GetAttribute("Hiding") then
		return touch and "Hold PEEK to look out · LEAVE to get out" or "Hold R to peek · E to leave"
	end
	return ""
end

local function update()
	local act = workspace:GetAttribute("Act") or "Lobby"
	local mins = workspace:GetAttribute("ClockMinutes")
	clockLabel.Text = (act ~= "Lobby" and mins) and ctx.Util.clockString(mins) or ""
	actLabel.Text = ACT_NAMES[act] or ""
	if actLabel.Text ~= "" and workspace:GetAttribute("Difficulty") == "Hard" then
		actLabel.Text ..= workspace:GetAttribute("Nightmare") and "  ·  NIGHTMARE" or "  ·  HARD"
	end
	if player:GetAttribute("Role") == "Host" and act ~= "Lobby" then
		local cam = workspace.CurrentCamera
		local r = cam and ctx.Rooms.find(cam.CFrame.Position)
		roomLabel.Text = r and r.Display or "Outside"
	else
		roomLabel.Text = ""
	end
	clockLabel.Visible = clockLabel.Text ~= ""
	actLabel.Visible = actLabel.Text ~= ""
	roomLabel.Visible = roomLabel.Text ~= ""
	local clockBox = clockLabel.Parent :: GuiObject
	clockBox.Visible = clockLabel.Visible or actLabel.Visible

	-- (v172) ENDLESS: how long you've lasted, and how bad he is by now
	local endlessStart = workspace:GetAttribute("EndlessStart")
	if act == "Guest" and type(endlessStart) == "number" then
		actLabel.Text = "ENDLESS  ·  LEVEL " .. tostring(workspace:GetAttribute("EndlessLevel") or 1)
	end

	-- police ETA (v125: then the last run for the front door, before the police come in)
	local eta = workspace:GetAttribute("PoliceETA")
	local finalEnd = workspace:GetAttribute("FinalRunEnd")
	if type(endlessStart) == "number" and not workspace:GetAttribute("EndingActive") then
		local s = tonumber(player:GetAttribute("EndlessTime")) or math.max(0, workspace:GetServerTimeNow() - endlessStart)
		local best = tonumber(player:GetAttribute("StatEndless")) or 0
		etaLabel.Text = ctx.Util.formatSeconds(s) .. (best > 0 and (s > best and "  ★ RECORD" or ("  /  " .. ctx.Util.formatSeconds(best))) or "")
	elseif type(finalEnd) == "number" then
		local left = math.max(0, finalEnd - workspace:GetServerTimeNow())
		etaLabel.Text = "GET OUT  " .. ctx.Util.formatSeconds(left)
		local whole = math.ceil(left)
		if whole ~= lastEtaSecond and ctx.Effects and player:GetAttribute("InGame") and whole <= 10 and whole >= 1 then
			ctx.Effects.playSound("CountBeep", nil, { Caption = false })
		end
		lastEtaSecond = whole
	elseif eta then
		local left = eta - workspace:GetServerTimeNow()
		etaLabel.Text = "Police: " .. ctx.Util.formatSeconds(left)
		-- the last stretch: a riser, then a tick every second
		local whole = math.ceil(left)
		if whole ~= lastEtaSecond and ctx.Effects and player:GetAttribute("InGame") then
			if whole == 15 then
				ctx.Effects.playSound("Riser", nil, { Caption = false })
			elseif whole <= 10 and whole >= 1 then
				ctx.Effects.playSound("CountBeep", nil, { Caption = false })
			end
		end
		lastEtaSecond = whole
	elseif (tonumber(workspace:GetAttribute("OnTheirWay")) or 0) > 0 and player:GetAttribute("InGame") then
		-- (v122) someone has actually been sent here from a lobby: only while they're on their way.
		-- (v126, the owner: "throughout the run this 'lazytoast is waiting in the lobby and can join you'
		-- was on the screen remove that": no standing lines about who's in the lobby, who's waiting or
		-- "finding players" on the HUD any more)
		local onWay = tonumber(workspace:GetAttribute("OnTheirWay")) or 0
		local dots = string.rep(".", 1 + math.floor(os.clock() * 2) % 3)
		etaLabel.Text = (onWay == 1 and "1 player" or (onWay .. " players")) .. " on their way" .. dots
	else
		etaLabel.Text = ""
	end

	-- stamina
	local stamina = player:GetAttribute("Stamina") or 100
	staminaFill.Size = UDim2.fromScale(stamina / 100, 1)
	-- (winded: red until you've got your breath back, v104)
	staminaFill.BackgroundColor3 = player:GetAttribute("Winded") and Color3.fromRGB(205, 60, 52) or Color3.fromRGB(220, 220, 210)
	staminaBar.Visible = stamina < 99 and player:GetAttribute("InGame") == true

	-- context meter
	local label, value, color = nil, 0, UI.Color.Accent
	if player:GetAttribute("Dead") then
		label = nil
	elseif player:GetAttribute("Captured") then
		label, value, color = "STRUGGLE", player:GetAttribute("StruggleProgress") or 0, UI.Color.Danger
	elseif player:GetAttribute("Calling") then
		label, value, color = "Calling 911 - keep the signal", player:GetAttribute("CallProgress") or 0, UI.Color.Info
	elseif player:GetAttribute("Hiding") then
		label, value = player:GetAttribute("HoldingBreath") and "Holding your breath" or "Breath", player:GetAttribute("Breath") or 1
		color = player:GetAttribute("HoldingBreath") and UI.Color.Info or Color3.fromRGB(200, 200, 190)
	end
	meterFrame.Visible = label ~= nil
	if label then
		meterLabel.Text = label
		meterFill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
		meterFill.BackgroundColor3 = color
	end

	-- keep the top of the HUD clear of the Roblox top bar (and, on phones, of the JOURNAL/PHONE
	-- buttons). The inset is in screen pixels but our offsets get scaled, so divide it back out.
	local s = UI.Scale or 1
	local insetY = GuiService:GetGuiInset().Y
	local clock = root:FindFirstChild("Clock") :: Frame?
	if clock then
		-- (v165: the time and room stay put under the chat; only the buy buttons had to move, and they're on the right now)
		clock.Position = UDim2.fromOffset(18, (insetY + 8) / s)
	end
	local offers = root:FindFirstChild("Offers") :: Frame?
	if offers then
		local n = 0
		for _, c in offers:GetChildren() do
			if c:IsA("TextButton") and not c:GetAttribute("Tiled") then
				HUD._tile(c)
			end
			if c:IsA("GuiObject") and c.Visible then
				n += 1
			end
		end
		local grid = offers:FindFirstChildOfClass("UIGridLayout")
		local cols, rows = math.max(1, n), 1
		if UI.isTouch() and ctx.MobileControls and ctx.MobileControls.clusterTop then
			-- (between the objective panel's bottom and the touch buttons: as many rows as fit, the rest in more columns)
			local bottom = (ctx.MobileControls.clusterTop() - 10) / s
			-- (v177, the owner's screenshot: the tile touching the objective. AbsolutePosition counts from under Roblox's top bar, ours
			-- from the top of the screen: measured from our own root now)
			local objBottom = objPanel.Visible and (objPanel.AbsolutePosition.Y - root.AbsolutePosition.Y + objPanel.AbsoluteSize.Y) / s + 10 or (insetY + 52) / s
			local room = math.floor((bottom - objBottom + TILE_GAP) / (TILE_H + TILE_GAP))
			local fit = math.max(1, room)
			rows = math.min(fit, math.max(1, n))
			cols = math.max(1, math.ceil(n / rows))
			offers.Position = UDim2.new(1, -12, 0, bottom)
			if room < 1 and n > 0 and objPanel.Visible then
				-- (no room for even one between them: beside the objective instead)
				offers.Position = UDim2.new(1, -18 - math.floor(objPanel.AbsoluteSize.X / s) - 8, 0, (insetY + 52) / s + TILE_H + TILE_GAP)
			end
		else
			offers.Position = UDim2.new(1, -18, 1, -24)
		end
		if grid then
			grid.FillDirectionMaxCells = cols
		end
		offers.Size = UDim2.fromOffset(cols * (TILE_W + TILE_GAP), math.ceil(math.max(1, n) / cols) * (TILE_H + TILE_GAP))
	end
	local topY = (insetY + (UI.isTouch() and 52 or 10)) / s
	objPanel.Position = UDim2.new(1, -18, 0, topY)
	if UI.isTouch() then
		-- on phones the right side belongs to the action buttons: the journal opens in the middle
		journal.AnchorPoint = Vector2.new(0.5, 0.5)
		journal.Position = UDim2.fromScale(0.5, 0.45)
	else
		journal.AnchorPoint = Vector2.new(1, 0)
		journal.Position = UDim2.new(1, -18, 0, topY + 140)
	end
	etaBox.Position = UDim2.new(0.5, 0, 0, (insetY + 8) / s)
	notifyList.Position = UDim2.new(0.5, 0, 0, (insetY + 8) / s + (etaLabel.Text ~= "" and 34 or 0))
	-- on touch screens the thumbstick owns the bottom-left corner: what you carry goes under
	-- the clock instead
	local hasItems = inventoryLabel.Text ~= ""
	local wantParent = UI.isTouch() and inventoryTop or inventoryBottom
	if inventoryLabel.Parent ~= wantParent then
		inventoryLabel.Parent = wantParent
	end
	inventoryTop.Visible = UI.isTouch() and hasItems
	inventoryBottom.Visible = not UI.isTouch() and hasItems
	etaBox.Visible = etaLabel.Text ~= ""
	hintLabel.Text = hintText()
	hintBox.Visible = hintLabel.Text ~= ""
	slamBox.Visible = player:GetAttribute("SlamDoor") ~= nil and not UI.isTouch()
	slamKey.Text = UI.isGamepad() and "Y" or "Q"
	crosshair.Visible = player:GetAttribute("InGame") == true and not player:GetAttribute("Hiding")
	-- (v152, a PC downvote: "Way too many UIs overlapping": out early, your result card sat on top of the
	-- objective, the notes and the act label; nothing of the HUD shows under a result card now)
	root.Visible = not workspace:GetAttribute("EndingActive") and not (ctx.EndingUI and ctx.EndingUI.isShowing())
end
HUD._update = update -- (tests)
function HUD._eta(): string -- (tests)
	return etaLabel and etaLabel.Text or ""
end

function HUD.init(c)
	ctx = c
	UI = ctx.UI
	ctx.HUD = HUD
	KIND_COLOR = {
		objective = UI.Color.Accent,
		done = UI.Color.Good,
		danger = UI.Color.Danger,
		text = UI.Color.Info,
		info = UI.Color.Text,
	}
end

function HUD.start()
	build()
	ctx.Remotes.Caption.OnClientEvent:Connect(HUD.caption)
	ctx.Remotes.Notify.OnClientEvent:Connect(HUD.notify)
	ctx.Remotes.Chapter.OnClientEvent:Connect(HUD.chapter)
	-- the journal stays closed until the player opens it (their thoughts point them to it)
	ctx.Remotes.Objectives.OnClientEvent:Connect(function(list)
		objectives = list
		renderJournal()
	end)
	ctx.Input.on("Journal", function(began)
		if began then
			HUD.toggleJournal()
		end
	end)
	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 5) == "Item_" or name == "Battery" or name == "FlashlightOn" then
			updateInventory()
		end
	end)
	updateInventory()
	local acc = 0
	local captionY = -110
	RunService.RenderStepped:Connect(function(dt)
		-- captions sit just above your character's thought while one is showing, never under it
		local thought = UI.Root:FindFirstChild("Thought") :: GuiObject?
		local want = -110
		if thought and thought.Visible then
			want = math.min(-110, -150 - thought.AbsoluteSize.Y - 8)
		end
		if want ~= captionY then
			captionY = want
			captionList:TweenPosition(UDim2.new(0.5, 0, 1, want), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.2, true)
		end
		acc += dt
		if acc >= 0.1 then
			acc = 0
			update()
		end
	end)
end

return HUD
