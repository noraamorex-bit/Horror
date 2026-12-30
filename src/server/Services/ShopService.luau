--[[
	ShopService — game passes and donations (Config.Shop), in the lobby and in the house.

	Passes: who owns what is mirrored into player attributes ("Pass_<Key>" = true) that the rest of
	the game reads: Supporter (lobby tag, gold beam), Colours (every beam), Battery (half drain,
	PlayerStateService), PepperSpray (a can every night, PlayerStateService.assignRoles).

	Donations: developer products. Each receipt is recorded once (a DataStore key per purchase id)
	and added to the donor's total in an OrderedDataStore; the lobby's board (buildBoard) and the
	shop's Support tab show the top ten (workspace attribute "TopDonors", JSON).
	Everything is best-effort without DataStore access: purchases still go through.
]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Shop = {}
local ctx

local receipts = nil -- DataStore: purchase id -> true (each donation counted once)
local totals = nil -- OrderedDataStore: "u<userId>" -> Robux donated
local names: { [number]: string } = {}
local boardRows: { TextLabel } = {}

local function passByKey(key: string)
	for _, p in ctx.Config.Shop.Passes do
		if p.Key == key then
			return p
		end
	end
	return nil
end

local function passById(id: number)
	for _, p in ctx.Config.Shop.Passes do
		if p.Id == id and id ~= 0 then
			return p
		end
	end
	return nil
end

local function donationById(id: number)
	for _, d in ctx.Config.Shop.Donations do
		if d.Id == id and id ~= 0 then
			return d
		end
	end
	return nil
end

function Shop.owns(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

---------------------------------------------------------------------------
-- The supporter tag (lobby only: in the house you're just a kid in the dark)
---------------------------------------------------------------------------
local function tag(player: Player)
	if workspace:GetAttribute("Mode") ~= "Lobby" or not (Shop.owns(player, "Supporter") or Shop.owns(player, "VIP")) then
		return
	end
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head or head:FindFirstChild("SupporterTag") then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SupporterTag"
	bb.Size = UDim2.fromOffset(140, 26)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.Text = Shop.owns(player, "VIP") and "★ VIP" or "★ SUPPORTER"
	l.TextColor3 = Color3.fromRGB(255, 214, 120)
	l.TextStrokeTransparency = 0.4
	l.Parent = bb
	bb.Parent = head
end

local function grant(player: Player, pass, fresh: boolean)
	if player:GetAttribute("Pass_" .. pass.Key) then
		return
	end
	player:SetAttribute("Pass_" .. pass.Key, true)
	-- (VIP switches on the perks it bundles)
	if pass.Key == "VIP" then
		for _, k in ctx.Config.Shop.VIPIncludes or {} do
			player:SetAttribute("Pass_" .. k, true)
		end
		local head = player.Character and player.Character:FindFirstChild("Head")
		local old = head and head:FindFirstChild("SupporterTag")
		if old then
			old:Destroy()
		end
	end
	if ctx.Stats and ctx.Stats.refresh then
		ctx.Stats.refresh(player)
	end
	tag(player)
	if fresh then
		ctx.Remotes.Notify:FireClient(player, "Thank you! " .. pass.Name .. " is yours.", "done")
	end
end

-- (v184) a pass bought in the middle of a night: what it gives, now, not tomorrow (VIP: what it holds). Nobody waits for something
-- they've just paid for; the night it was bought on is when they wanted it
function Shop.giveNow(player: Player, key: string)
	local I = ctx.Inventory
	if not I or not player:GetAttribute("InGame") or player:GetAttribute("Dead") or player:GetAttribute("Escaped") or player:GetAttribute("Monster") then
		return
	end
	local function once(item: string, n: number)
		if not I.has(player, item) then
			I.give(player, item, n)
		end
	end
	if key == "Rocket" then
		once("Rocket", ctx.Config.Rocket.Charges)
	elseif key == "PepperSpray" then
		once("Taser", ctx.Config.Taser.Charges)
	elseif key == "HeadStart" then
		once("Flashlight", 1)
		once("PepperSpray", 1)
	elseif key == "NightVision" then
		if not I.has(player, "NightVision") then
			player:SetAttribute("NVLeft", ctx.Config.NightVision.Seconds)
			I.give(player, "NightVision", 1)
		end
	elseif key == "Battery" then
		player:SetAttribute("Battery", 100)
	elseif key == "VIP" then
		for _, k in ctx.Config.Shop.VIPIncludes or {} do
			Shop.giveNow(player, k)
		end
	end
end

local function checkPasses(player: Player)
	for _, pass in ctx.Config.Shop.Passes do
		if pass.Id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
			end)
			if ok and owns and player.Parent then
				grant(player, pass, false)
			end
		end
	end
end

-- (v163) the owner's testers: every pass on for them (attributes only, nothing owned or saved); taken off the list, back to
-- what they really own
local function testerPasses(player: Player, on: boolean)
	if not player.Parent then
		return
	end
	if on then
		for _, pass in ctx.Config.Shop.Passes do
			grant(player, pass, false)
		end
		ctx.Remotes.Notify:FireClient(player, "🧪 Tester: every game pass and the admin panel are on for you. Thanks for testing!", "done")
	else
		for _, pass in ctx.Config.Shop.Passes do
			player:SetAttribute("Pass_" .. pass.Key, nil)
		end
		for _, k in ctx.Config.Shop.VIPIncludes or {} do
			player:SetAttribute("Pass_" .. k, nil)
		end
		checkPasses(player)
		if ctx.Stats and ctx.Stats.refresh then
			ctx.Stats.refresh(player)
		end
	end
end
Shop._testerPasses = testerPasses -- (tests)

---------------------------------------------------------------------------
-- Donations
---------------------------------------------------------------------------
local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = ok and n or "Someone"
	return names[userId]
end

local function refreshTop()
	if not totals then
		return
	end
	local ok, page = pcall(function()
		return totals:GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if not ok or type(page) ~= "table" then
		return
	end
	local top = {}
	for _, e in page do
		local id = tonumber(tostring(e.key):match("^u(%d+)$"))
		if id and (tonumber(e.value) or 0) > 0 then
			table.insert(top, { Name = nameOf(id), Amount = e.value, UserId = id })
		end
	end
	workspace:SetAttribute("TopDonors", HttpService:JSONEncode(top))
	for i, row in boardRows do
		local e = top[i]
		if e then
			local star = ""
			local p = Players:GetPlayerByUserId(e.UserId)
			if p and Shop.owns(p, "Supporter") then
				star = "★ "
			end
			row.Text = string.format("%d.  %s%s   ·   %d R$", i, star, e.Name, e.Amount)
		else
			row.Text = i == 1 and #top == 0 and "Be the first." or ""
		end
	end
end

---------------------------------------------------------------------------
-- Sales (v92): every pass and product sold, counted per UTC day in Sales_v1 ("20261015" ->
-- { Rocket = { n, robux }, ... }), so tools/pull_stats.py can say what sells. Best-effort.
---------------------------------------------------------------------------
local sales = nil
local loggedReceipts: { [string]: boolean } = {}
function Shop.logSale(key: string, robux: number?)
	if not sales then
		return
	end
	task.spawn(function()
		pcall(function()
			sales:UpdateAsync(os.date("!%Y%m%d"), function(old)
				local t = type(old) == "table" and old or {}
				local row = type(t[key]) == "table" and t[key] or { 0, 0 }
				row[1] = (tonumber(row[1]) or 0) + 1
				row[2] = (tonumber(row[2]) or 0) + (tonumber(robux) or 0)
				t[key] = row
				return t
			end)
		end)
	end)
end

local function productKey(id: number): string
	local S = ctx.Config.Shop
	if S.Revive and id == S.Revive.Id then
		return "Revive"
	elseif S.BecomeHim and id == S.BecomeHim.Id then
		return "BecomeHim"
	elseif S.RocketNight and id == S.RocketNight.Id then
		return "RocketNight"
	elseif S.Starter and S.Starter.Id > 0 and id == S.Starter.Id then
		return "Starter"
	elseif S.JumpscareAll and S.JumpscareAll.Id > 0 and id == S.JumpscareAll.Id then
		return "JumpscareAll"
	elseif S.WeaponRoll and S.WeaponRoll.Id > 0 and id == S.WeaponRoll.Id then
		return "WeaponRoll"
	end
	local d = donationById(id)
	if d then
		return "Donate" .. d.Amount
	end
	if ctx.Economy and ctx.Economy.isPack and ctx.Economy.isPack(id) then
		return "Coins" .. tostring(id)
	end
	return "Product" .. tostring(id)
end

-- "Rocket (tonight)": a rocket launcher with one rocket, now, in this night; anywhere else (the
-- lobby, a night that's over) it waits for the next night
local function rocketReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local act = workspace:GetAttribute("Act")
	local live = ctx.Director ~= nil and act ~= nil and act ~= "Lobby" and not workspace:GetAttribute("EndingActive")
		and player:GetAttribute("InGame") and not player:GetAttribute("Dead") and not player:GetAttribute("Escaped")
	if live then
		ctx.Inventory.give(player, "Rocket", 1)
		ctx.Remotes.Notify:FireClient(player, "Rocket launcher ready: pick it in your items, then click or tap on him. A hit knocks him flat.", "done")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if ctx.Stats and ctx.Stats.addRocketCredit and ctx.Stats.addRocketCredit(player) then
		ctx.Remotes.Notify:FireClient(player, "Saved: your rocket comes with your next night.", "info")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- The funnel (v98): every purchase window that closes, bought or not, counts as "Ask:<key>" on the
-- day's Sales_v1 row (so the sales lines read as n bought of n asked), and goes in the night's log
-- with when it was asked ("Ask", "Revive+" / "Revive-").
local function asked(player: Player?, key: string, bought: boolean)
	Shop.logSale("Ask:" .. key, 0)
	if player and ctx.Journey then
		ctx.Journey.event(player, "Ask", key .. (bought and "+" or "-"))
	end
end
Shop._asked = asked -- (tests)

-- (v120) a Starter Pack window the client opened by itself counts again as Ask:StarterAuto (and
-- StarterAuto when bought, at 0 R$: the R$ are on "Starter"), so the auto prompt has its own bought / asked
-- (v137) also the revive's window on the death card (client Ending): Ask:ReviveAuto / ReviveAuto
local autoAsk: { [Player]: { T: number, Key: string } } = {}
function Shop._autoFinished(player: Player?, key: string, bought: boolean)
	local a = player and autoAsk[player]
	if not a or a.Key ~= key then
		return
	end
	local fresh = os.clock() - a.T < 120
	autoAsk[player :: Player] = nil
	if fresh then
		Shop.logSale("Ask:" .. key .. "Auto", 0)
		if bought then
			Shop.logSale(key .. "Auto", 0)
		end
	end
end
function Shop._autoAsked(player: Player, key: string?) -- (tests)
	autoAsk[player] = { T = os.clock(), Key = key or "Starter" }
end

local onReceipt
local function receipt(info)
	local decision = onReceipt(info)
	if decision == Enum.ProductPurchaseDecision.PurchaseGranted then
		local key = tostring(info.PurchaseId)
		if not loggedReceipts[key] then
			loggedReceipts[key] = true
			Shop.logSale(productKey(info.ProductId), info.CurrencySpent)
		end
	end
	return decision
end

-- (v115) JUMPSCARE EVERYONE: everyone else in this server, now (client Prank)
local function jumpscareReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local count = #Players:GetPlayers() - 1
	ctx.Remotes.JumpscareAll:FireAllClients(player.DisplayName, player.UserId, count)
	if ctx.Journey then
		ctx.Journey.event(player, "Prank", tostring(count))
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
Shop._jumpscareReceipt = jumpscareReceipt -- (tests)

-- (v145) a free one (the Starter Pack's credit): the same scare, no purchase window, only while someone else is here
local function prankFree(player: Player): boolean
	local count = #Players:GetPlayers() - 1
	if count < 1 or not (ctx.Stats and ctx.Stats.spendPrankCredit and ctx.Stats.spendPrankCredit(player)) then
		return false
	end
	ctx.Remotes.JumpscareAll:FireAllClients(player.DisplayName, player.UserId, count)
	if ctx.Journey then
		ctx.Journey.event(player, "Prank", "free " .. count)
	end
	return true
end
Shop._prankFree = prankFree -- (tests)

function onReceipt(info)
	local scare = ctx.Config.Shop.JumpscareAll
	if scare and scare.Id > 0 and info.ProductId == scare.Id then
		return jumpscareReceipt(info)
	end
	-- (v161) the Weapon Roll: rolled now in a live night (WeaponService), else saved for the next night
	local roll = ctx.Config.Shop.WeaponRoll
	if roll and roll.Id > 0 and info.ProductId == roll.Id then
		if ctx.Weapons then
			return ctx.Weapons.receipt(info)
		end
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if player and ctx.Stats and ctx.Stats.addRollCredit and ctx.Stats.addRollCredit(player) then
			ctx.Remotes.Notify:FireClient(player, "Saved: your weapon roll spins when your next night starts.", "info")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local rocket = ctx.Config.Shop.RocketNight
	if rocket and rocket.Id > 0 and info.ProductId == rocket.Id then
		return rocketReceipt(info)
	end
	-- coin packs (EconomyService keeps its own receipts with the coins)
	if ctx.Economy and ctx.Economy.isPack(info.ProductId) then
		return ctx.Economy.onReceipt(info)
	end
	-- a revive: the game server brings you back; anywhere else it's saved for your next death
	local revive = ctx.Config.Shop.Revive
	if revive and revive.Id > 0 and info.ProductId == revive.Id then
		if ctx.Revive then
			return ctx.Revive.onReceipt(info)
		end
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if player and ctx.Stats and ctx.Stats.addReviveCredit(player) then
			ctx.Remotes.Notify:FireClient(player, "Revive saved. It'll be offered the next time you die.", "info")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- "Become him" (co-op, this night): the game server makes it happen; anywhere else it's saved
	local him = ctx.Config.Shop.BecomeHim
	if him and info.ProductId == him.Id then
		if ctx.Monster then
			return ctx.Monster.onReceipt(info)
		end
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if player and ctx.Stats and ctx.Stats.addMonsterCredit and ctx.Stats.addMonsterCredit(player) then
			ctx.Remotes.Notify:FireClient(player, "Saved: BECOME HIM is free on your next night with friends.", "info")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local product = donationById(info.ProductId)
	if not product then
		-- not ours to grant (nothing else is sold yet): leave it for a server that knows it
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local already = false
	if receipts and totals then
		local key = tostring(info.PurchaseId)
		local ok = pcall(function()
			receipts:UpdateAsync(key, function(old)
				if old then
					already = true
					return nil
				end
				return true
			end)
		end)
		if not ok then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not already then
			local okInc = pcall(function()
				totals:IncrementAsync("u" .. info.PlayerId, product.Amount)
			end)
			if not okInc then
				pcall(function()
					receipts:RemoveAsync(key)
				end)
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
		end
	end
	if already then
		-- (a repeat of a receipt we've already counted and thanked them for)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	-- thank them, and let everyone see it
	local who = player and player.DisplayName or nameOf(info.PlayerId)
	if player then
		ctx.Remotes.Notify:FireClient(player, "Thank you so much for supporting the game!", "done")
	end
	for _, p in Players:GetPlayers() do
		if p ~= player then
			ctx.Remotes.Notify:FireClient(p, who .. " donated " .. product.Amount .. " Robux to the game!", "info")
		end
	end
	task.spawn(refreshTop)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

---------------------------------------------------------------------------
-- The board in the lobby (built by LobbyServer)
---------------------------------------------------------------------------
function Shop.buildBoard(parent: Instance, cf: CFrame)
	local B = ctx.Builder
	local model = Instance.new("Model")
	model.Name = "DonationBoard"
	model.Parent = parent
	local wood = Color3.fromRGB(44, 34, 28)
	for _, x in { -4.6, 4.6 } do
		B.part(model, { Name = "Post", Size = Vector3.new(0.6, 9, 0.6), CFrame = cf * CFrame.new(x, 4.5, 0.4), Color = wood, Material = Enum.Material.Wood })
	end
	local board = B.part(model, { Name = "Board", Size = Vector3.new(9.8, 7, 0.4), CFrame = cf * CFrame.new(0, 5.6, 0), Color = Color3.fromRGB(16, 16, 18), Material = Enum.Material.SmoothPlastic })
	B.part(model, { Name = "Trim", Size = Vector3.new(10.4, 0.35, 0.6), CFrame = cf * CFrame.new(0, 9.2, 0), Color = wood, Material = Enum.Material.Wood })
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range = 10
	light.Brightness = 1.2
	light.Angle = 100
	light.Color = Color3.fromRGB(255, 230, 190)
	light.Parent = board

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.2
	gui.Parent = board
	local function line(y: number, h: number, text: string, font: Enum.Font, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0.06, y)
		l.Size = UDim2.fromScale(0.88, h)
		l.Font = font
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = color
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = gui
		return l
	end
	line(0.05, 0.1, "SUPPORT THE GAME", Enum.Font.GothamBlack, Color3.fromRGB(245, 242, 235)).TextXAlignment = Enum.TextXAlignment.Center
	line(0.16, 0.06, "This game is made by one person. Every Robux helps.", Enum.Font.GothamMedium, Color3.fromRGB(170, 166, 158)).TextXAlignment = Enum.TextXAlignment.Center
	line(0.25, 0.055, "TOP SUPPORTERS", Enum.Font.GothamBold, Color3.fromRGB(255, 214, 120))
	boardRows = {}
	for i = 1, 10 do
		table.insert(boardRows, line(0.32 + (i - 1) * 0.058, 0.05, i == 1 and "Be the first." or "", Enum.Font.GothamMedium, Color3.fromRGB(232, 228, 218)))
	end
	line(0.91, 0.06, "Walk up and press DONATE", Enum.Font.GothamBold, Color3.fromRGB(170, 166, 158)).TextXAlignment = Enum.TextXAlignment.Center

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DonatePrompt"
	prompt.ActionText = "Donate"
	prompt.ObjectText = "Support the game"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	-- (the client opens the shop on its Support tab when this triggers)
	task.spawn(refreshTop)
	return model
end

function Shop.init(c)
	ctx = c
	ctx.Shop = Shop
end

function Shop.start()
	-- (v163) testers' passes follow the list
	if ctx.Testers then
		ctx.Testers.onChanged(testerPasses)
	end
	pcall(function()
		receipts = DataStoreService:GetDataStore("DonationReceipts_v1")
		totals = DataStoreService:GetOrderedDataStore("Donations_v1")
	end)
	pcall(function()
		sales = DataStoreService:GetDataStore("Sales_v1")
	end)
	MarketplaceService.ProcessReceipt = receipt
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local p = Players:GetPlayerByUserId(userId)
		local key = productKey(productId)
		asked(p, key, purchased == true)
		Shop._autoFinished(p, key, purchased == true)
	end)
	-- (v120) the Starter Pack's window opened by itself (client Starter): its own funnel line
	ctx.Remotes.PrankFree.OnServerEvent:Connect(function(player)
		prankFree(player)
	end)
	ctx.Remotes.StarterAuto.OnServerEvent:Connect(function(player, where)
		local key = where == "Revive" and "Revive" or "Starter"
		autoAsk[player] = { T = os.clock(), Key = key }
		if ctx.Journey then
			ctx.Journey.event(player, key .. "Auto", (where == "Lobby" or where == "Night" or where == "Revive") and where or "Card")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		autoAsk[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = passById(passId)
		asked(player, pass and pass.Key or ("Pass" .. tostring(passId)), purchased == true)
		if purchased and pass then
			if not player:GetAttribute("Pass_" .. pass.Key) then
				Shop.logSale(pass.Key, pass.Price)
			end
			grant(player, pass, true)
			Shop.giveNow(player, pass.Key)
		end
	end)
	local function added(player: Player)
		task.spawn(checkPasses, player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			tag(player)
		end)
	end
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerAdded:Connect(added)
	-- the board refreshes now and then (another server may have taken a donation)
	if workspace:GetAttribute("Mode") == "Lobby" then
		task.spawn(function()
			while true do
				task.wait(90)
				refreshTop()
			end
		end)
	end
end

Shop._passByKey = passByKey -- (tests)
Shop._receipt = function(info) return receipt(info) end -- (tests)

return Shop
