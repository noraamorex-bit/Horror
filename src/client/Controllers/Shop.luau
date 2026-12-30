--[[
	Shop — the lobby's SHOP button (with a pulsing "!" until you've had a look) and the shop
	panel: game passes (Config.Shop.Passes) and donations (Config.Shop.Donations) with the top
	supporters. The donation board in the lobby opens it on the Support tab.

	Purchases are prompted here; the server (ShopService) grants them. Also shows the lobby's
	notifications (thank-yous, unlocks) as a short toast at the top.
]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local Shop = {}
local ctx

local GOLD = Color3.fromRGB(255, 214, 120)
local player = Players.LocalPlayer

local panel: Frame
local badge: Frame
local tabs = {}
local pages = {}
local passRows = {}
local donorList: Frame
local toastBox: Frame
local toastText: TextLabel
local toastSeq = 0

local function toast(text: string)
	if not toastBox then
		return
	end
	toastSeq += 1
	local seq = toastSeq
	toastText.Text = text
	toastBox.Visible = true
	task.delay(4, function()
		if seq == toastSeq then
			toastBox.Visible = false
		end
	end)
end

-- (v184) Roblox's own purchase window for a pass (the shop's cards, the lobby's stands)
function Shop.buy(key: string)
	for _, pass in ctx.Config.Shop.Passes do
		if pass.Key == key then
			if player:GetAttribute("Pass_" .. key) then
				toast("You have " .. pass.Name .. " already.")
			elseif pass.Id == 0 then
				toast("Coming soon!")
			else
				pcall(function()
					MarketplaceService:PromptGamePassPurchase(player, pass.Id)
				end)
			end
			return
		end
	end
end

-- the stands beside the front walk (World/PassStands): what you have says so, and stops asking
local function refreshStands()
	local lobby = workspace:FindFirstChild("Lobby")
	local stands = lobby and lobby:FindFirstChild("PassStands", true)
	for _, d in stands and stands:GetDescendants() or {} do
		local key = d:GetAttribute("PassKey")
		if type(key) == "string" then
			local owned = player:GetAttribute("Pass_" .. key) == true
			if d:IsA("ProximityPrompt") then
				d.Enabled = not owned
			elseif d:IsA("BillboardGui") then
				local price = d:FindFirstChild("Price") :: TextLabel?
				if price then
					for _, r in passRows do
						if r.Pass.Key == key then
							price.Text = owned and "YOURS" or ("R$ " .. tostring(r.Price or r.Pass.Price))
							price.TextColor3 = owned and Color3.fromRGB(120, 230, 150) or GOLD
						end
					end
				end
			end
		end
	end
end
Shop._refreshStands = refreshStands -- (tests)

local function refreshPasses()
	refreshStands()
	for _, r in passRows do
		local owned = player:GetAttribute("Pass_" .. r.Pass.Key) == true
		if r.Stroke then
			r.Stroke.Transparency = owned and 0.85 or r.Edge
		end
		if r.Icon then
			r.Icon.ImageTransparency = owned and 0.35 or 0
		end
		if owned then
			r.Buy.Text = "YOURS"
			r.Buy.TextColor3 = Color3.fromRGB(120, 230, 150)
			r.Buy.AutoButtonColor = false
			r.Buy.BackgroundTransparency = 0.88
		elseif r.Pass.Id == 0 then
			r.Buy.Text = "SOON"
			r.Buy.AutoButtonColor = false
			r.Buy.BackgroundTransparency = 0.8
		else
			r.Buy.Text = "R$ " .. tostring(r.Price or r.Pass.Price)
			r.Buy.AutoButtonColor = true
			r.Buy.TextColor3 = Color3.fromRGB(14, 14, 16)
			r.Buy.BackgroundTransparency = 0
		end
	end
end

local function refreshDonors()
	if not donorList then
		return
	end
	for _, c in donorList:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local ok, top = pcall(function()
		return HttpService:JSONDecode(workspace:GetAttribute("TopDonors") or "[]")
	end)
	if not ok or type(top) ~= "table" then
		top = {}
	end
	if #top == 0 then
		ctx.UI.label({ LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 22), Text = "No supporters yet. Be the first!", TextSize = 14, TextColor3 = ctx.UI.Color.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = donorList })
	end
	for i, e in top do
		ctx.UI.label({
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 22),
			Text = string.format("%d.  %s   <font color=\"#9a968e\">%d R$</font>", i, tostring(e.Name), tonumber(e.Amount) or 0),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 43,
			Parent = donorList,
		})
	end
end

local function select(name: string)
	for k, page in pages do
		page.Visible = k == name
		tabs[k].BackgroundTransparency = k == name and 0 or 0.85
		tabs[k].TextColor3 = k == name and Color3.fromRGB(14, 14, 16) or ctx.UI.Color.Text
	end
end

function Shop.open(tab: string?)
	if not panel then
		return
	end
	panel.Visible = true
	badge.Visible = false
	select(tab or "Passes")
	refreshPasses()
	refreshDonors()
end

function Shop.init(c)
	ctx = c
	ctx.ShopUI = Shop
end

function Shop.toast(text: string)
	toast(text)
end

function Shop.start()
	if ctx.Mode ~= "Lobby" then
		return
	end
	local UI = ctx.UI
	local inset = GuiService:GetGuiInset()

	-- the button: an icon in the lobby dock, with a "!" until you've had a look
	local _
	_, badge = ctx.Dock.add({ Order = ctx.Dock.Order.Shop, Glyph = "R$", Label = "SHOP", Color = GOLD, OnClick = function()
		if panel.Visible then
			panel.Visible = false
		else
			Shop.open()
		end
	end })
	badge.Visible = true

	-- the panel
	panel = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.92, 0.84),
		BackgroundColor3 = UI.Color.Panel,
		BackgroundTransparency = 0.05,
		Visible = false,
		ZIndex = 40,
		Parent = UI.Root,
	})
	UI.corner(panel, 14)
	UI.stroke(panel, Color3.new(1, 1, 1), 1, 0.8)
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(640, 560), Parent = panel })
	-- (v138: the same header as every lobby panel, Dock.panel)
	UI.label({ Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -80, 0, 30), Text = "Shop", Font = UI.Font.Title, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41, Parent = panel })
	UI.new("Frame", { Position = UDim2.fromOffset(19, 41), Size = UDim2.fromOffset(34, 3), BackgroundColor3 = UI.Color.Blood, ZIndex = 41, Parent = panel })
	local close = UI.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(44, 38),
		Text = "✕",
		Font = UI.Font.Bold,
		TextSize = 17,
		TextColor3 = UI.Color.Text,
		BackgroundColor3 = Color3.fromRGB(40, 40, 44),
		ZIndex = 41,
		Parent = panel,
	})
	UI.corner(close, 8)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	for i, name in { "Passes", "Support" } do
		local t = UI.new("TextButton", {
			Position = UDim2.fromOffset(18 + (i - 1) * 132, 52),
			Size = UDim2.fromOffset(124, 30),
			Text = name == "Passes" and "GAME PASSES" or "SUPPORT",
			Font = UI.Font.Bold,
			TextSize = 14,
			TextColor3 = UI.Color.Text,
			BackgroundColor3 = Color3.fromRGB(240, 238, 232),
			BackgroundTransparency = 0.85,
			ZIndex = 41,
			Parent = panel,
		})
		UI.corner(t, 8)
		t.Activated:Connect(function()
			select(name)
		end)
		tabs[name] = t
		local page = UI.new("ScrollingFrame", {
			Position = UDim2.fromOffset(14, 92),
			Size = UDim2.new(1, -28, 1, -104),
			BackgroundTransparency = 1,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 4,
			Visible = false,
			ZIndex = 41,
			Parent = panel,
		})
		UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		pages[name] = page
	end

	-- the Starter Pack (one time only, while it's on offer: StarterOffer), above the passes
	do
		local st = ctx.Config.Shop.Starter
		local row = UI.new("Frame", { Name = "StarterRow", LayoutOrder = 0, Size = UDim2.new(1, -6, 0, 76), BackgroundColor3 = Color3.fromRGB(44, 34, 14), BackgroundTransparency = 0.05, Visible = false, ZIndex = 42, Parent = pages.Passes })
		UI.corner(row, 10)
		UI.stroke(row, GOLD, 1.5, 0.2)
		UI.label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -140, 0, 24), Text = "🎁 Starter Pack  <font size=\"13\" color=\"#78e696\">ONE TIME ONLY</font>", Font = UI.Font.Bold, TextSize = 17, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = row })
		UI.label({ Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -140, 0, 38), Text = st and string.format("%d coins, a rocket, a revive, free Become Him, free Jumpscare Everyone%s.", st.Coins, (st.Rolls and not game:GetService("Players").LocalPlayer:GetAttribute("RollRestricted")) and ", free Weapon Roll" or "") or "", TextSize = 13, TextColor3 = UI.Color.Text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 43, Parent = row })
		local buy = UI.new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(108, 40),
			Text = if st and st.WasPrice then string.format("<s><font size=\"12\" transparency=\"0.35\">%d</font></s> R$ %d", st.WasPrice, st.Price) else "R$ " .. tostring(st and st.Price or ""),
			RichText = true,
			Font = UI.Font.Bold,
			TextSize = 16,
			TextColor3 = Color3.fromRGB(14, 14, 16),
			BackgroundColor3 = Color3.fromRGB(120, 230, 150),
			ZIndex = 43,
			Parent = row,
		})
		UI.corner(buy, 8)
		buy.Activated:Connect(function()
			if st and st.Id > 0 then
				pcall(function()
					MarketplaceService:PromptProductPurchase(player, st.Id)
				end)
			end
		end)
		local function show()
			row.Visible = st ~= nil and st.Id > 0 and player:GetAttribute("StarterOffer") == true
		end
		player:GetAttributeChangedSignal("StarterOffer"):Connect(show)
		show()
	end

	-- game passes (v184: cards with the pass's own picture, on shelves by what they're for, instead of a list of text): VIP first, a
	-- banner the width of the shop with everything in it, then Config.Shop.Groups. The whole card is the button
	local function card(pass, parent: Instance, order: number, wide: boolean)
		local b = UI.new("TextButton", {
			Name = "Pass_" .. pass.Key,
			LayoutOrder = order,
			Size = wide and UDim2.new(1, -6, 0, 104) or UDim2.fromScale(1, 1),
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = wide and Color3.fromRGB(46, 36, 14) or Color3.fromRGB(28, 28, 32),
			BackgroundTransparency = 0.05,
			ZIndex = 42,
			Parent = parent,
		})
		UI.corner(b, 10)
		local edge = wide and 0.15 or 0.88
		local stroke = UI.stroke(b, wide and GOLD or Color3.new(1, 1, 1), wide and 1.5 or 1, edge)
		local pic = wide and 84 or 60
		local icon = UI.new("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(pic, pic),
			BackgroundTransparency = 1,
			Image = pass.Id ~= 0 and string.format("rbxthumb://type=GamePass&id=%d&w=150&h=150", pass.Id) or "",
			ZIndex = 43,
			Parent = b,
		})
		UI.corner(icon, pic / 2)
		local x = pic + 20
		UI.label({ Name = "PassName", Position = UDim2.fromOffset(x, wide and 10 or 8), Size = UDim2.new(1, -x - 8, 0, 20), Text = pass.Name .. (wide and "  <font size=\"13\" color=\"#78e696\">BEST VALUE</font>" or ""), Font = UI.Font.Bold, TextSize = wide and 19 or 15, TextColor3 = wide and GOLD or UI.Color.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, Parent = b })
		local text = pass.Short or pass.Desc
		local apart = 0
		if wide then
			-- (what's in it, and what it would cost bought one by one: from the passes themselves)
			local names = {}
			for _, k in ctx.Config.Shop.VIPIncludes or {} do
				for _, q in ctx.Config.Shop.Passes do
					if q.Key == k then
						table.insert(names, q.Name)
						apart += q.Price
					end
				end
			end
			text = "+50% coins every night, the VIP tag, and " .. #names .. " passes: " .. table.concat(names, ", ") .. "."
		end
		UI.label({ Name = "PassText", Position = UDim2.fromOffset(x, wide and 34 or 28), Size = UDim2.new(1, -x - (wide and 122 or 8), 0, wide and 64 or 30), Text = text, TextSize = 12, TextColor3 = wide and UI.Color.Text or UI.Color.Dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 43, Parent = b })
		local buy = UI.new("TextButton", {
			Name = "Buy",
			AnchorPoint = Vector2.new(wide and 1 or 0, 1),
			Position = wide and UDim2.new(1, -12, 1, -12) or UDim2.new(0, x, 1, -7),
			Size = UDim2.fromOffset(wide and 100 or 72, wide and 38 or 24),
			Text = "",
			Font = UI.Font.Bold,
			TextSize = wide and 17 or 14,
			TextColor3 = Color3.fromRGB(14, 14, 16),
			BackgroundColor3 = GOLD,
			ZIndex = 44,
			Parent = b,
		})
		UI.corner(buy, 7)
		if wide and apart > pass.Price then
			UI.label({ Name = "Apart", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -54), Size = UDim2.fromOffset(100, 16), Text = "<s>R$ " .. apart .. "</s> apart", TextSize = 12, TextColor3 = UI.Color.Dim, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 43, Parent = b })
		end
		local r = { Pass = pass, Buy = buy, Price = nil, Stroke = stroke, Edge = edge, Icon = icon }
		table.insert(passRows, r)
		local function click()
			if not player:GetAttribute("Pass_" .. pass.Key) then
				Shop.buy(pass.Key)
			end
		end
		buy.Activated:Connect(click)
		b.Activated:Connect(click)
		if pass.Id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(pass.Id, Enum.InfoType.GamePass)
				end)
				if ok and type(info) == "table" and tonumber(info.PriceInRobux) then
					r.Price = info.PriceInRobux
					refreshPasses()
				end
			end)
		end
		player:GetAttributeChangedSignal("Pass_" .. pass.Key):Connect(refreshPasses)
	end
	for _, pass in ctx.Config.Shop.Passes do
		if pass.Key == "VIP" then
			card(pass, pages.Passes, 1, true)
		end
	end
	for g, group in ctx.Config.Shop.Groups do
		UI.label({ LayoutOrder = g * 10, Size = UDim2.new(1, -6, 0, 22), Text = group.Name, Font = UI.Font.Bold, TextSize = 13, TextColor3 = UI.Color.Dim, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 42, Parent = pages.Passes })
		local shelf = UI.new("Frame", { Name = "Shelf_" .. group.Id, LayoutOrder = g * 10 + 1, Size = UDim2.new(1, -6, 0, 0), BackgroundTransparency = 1, ZIndex = 42, Parent = pages.Passes })
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 90), CellPadding = UDim2.fromOffset(8, 8), FillDirectionMaxCells = 2, SortOrder = Enum.SortOrder.LayoutOrder, Parent = shelf })
		local list = {}
		for _, pass in ctx.Config.Shop.Passes do
			if pass.Group == group.Id then
				table.insert(list, pass)
			end
		end
		-- (the dearest first in SURVIVE HIM would push the 15 R$ ones off the screen: cheapest first)
		table.sort(list, function(a, b)
			return a.Price == b.Price and a.Name < b.Name or a.Price < b.Price
		end)
		for i, pass in list do
			local cell = UI.new("Frame", { LayoutOrder = i, BackgroundTransparency = 1, ZIndex = 42, Parent = shelf })
			card(pass, cell, i, false)
		end
		shelf.Size = UDim2.new(1, -6, 0, math.ceil(#list / 2) * 98 - 8)
	end
	refreshPasses()

	-- support: a line about why, the amounts, the top supporters
	UI.label({ LayoutOrder = 1, Size = UDim2.new(1, -6, 0, 40), Text = "This game is made by one person. Every Robux helps keep it going, and puts your name on the board in the lobby.", TextSize = 14, TextColor3 = UI.Color.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = pages.Support })
	local amounts = UI.new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 42, Parent = pages.Support })
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(96, 44), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = amounts })
	for i, d in ctx.Config.Shop.Donations do
		local b = UI.new("TextButton", {
			LayoutOrder = i,
			Text = "R$ " .. d.Amount,
			Font = UI.Font.Bold,
			TextSize = 16,
			TextColor3 = Color3.fromRGB(14, 14, 16),
			BackgroundColor3 = GOLD,
			BackgroundTransparency = d.Id == 0 and 0.6 or 0,
			ZIndex = 43,
			Parent = amounts,
		})
		UI.corner(b, 8)
		b.Activated:Connect(function()
			if d.Id == 0 then
				toast("Donations are coming soon!")
				return
			end
			pcall(function()
				MarketplaceService:PromptProductPurchase(player, d.Id)
			end)
		end)
	end
	UI.label({ LayoutOrder = 3, Size = UDim2.new(1, -6, 0, 26), Text = "TOP SUPPORTERS", Font = UI.Font.Bold, TextSize = 15, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 42, Parent = pages.Support })
	donorList = UI.new("Frame", { LayoutOrder = 4, Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 42, Parent = pages.Support })
	UI.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = donorList })
	workspace:GetAttributeChangedSignal("TopDonors"):Connect(refreshDonors)
	select("Passes")

	-- (the stands may reach us after the shop's built)
	workspace.DescendantAdded:Connect(function(d)
		if d.Name == "PassPrompt" or d.Name == "PassSign" then
			task.delay(1, refreshStands)
		end
	end)
	-- the donation board on the lawn
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "DonatePrompt" then
			Shop.open("Support")
		elseif prompt.Name == "PassPrompt" then
			Shop.buy(tostring(prompt:GetAttribute("PassKey")))
		end
	end)

	-- lobby notifications (thank-yous, unlocked colours, busy circles) as a toast at the top
	toastBox = UI.box({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, inset.Y + 74),
		Visible = false,
		ZIndex = 50,
		Parent = UI.Root,
	}, { 8, 16 })
	toastText = UI.fitLabel({ Text = "", TextSize = 16, ZIndex = 51, Parent = toastBox }, 520)
	ctx.Remotes.Notify.OnClientEvent:Connect(function(text)
		if type(text) == "string" then
			toast(text)
		end
	end)
end

return Shop
