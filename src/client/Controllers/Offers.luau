--[[
	Offers — things you can buy on the spot, in the night.
	• 🚀 ROCKET (R$ 25, "Rocket (tonight)"): during the hunt, for anyone without a rocket in hand. A
	  small button under the inventory (never in the middle of the screen).
	  While he's chasing or charging within 70 studs of you it flashes and says STOP HIM.
	  (v126, the owner: "UI is cramped. Remove the invite friends and starter pack while in game": the
	  ➕ INVITE A FRIEND button is gone from the house; inviting is on the result card and in the lobby.)
	• One game pass at a time (v184), at the moment you'd want it most, for under a minute, never one you have:
	  👁 NIGHT VISION as the power goes out · ⚡ TASER once you've got free of him · 🔋 BATTERY as your flashlight dies ·
	  👟 MARATHON when he's run you out of breath twice. (Bought, it's yours there and then: ShopService giveNow.)
	  Offers.advice(): the same, for the result card: the pass that would have helped with what went wrong tonight.
	• When someone knocks him flat with a rocket, everyone hears about it ("Sam knocked him flat with a
	  ROCKET LAUNCHER!") and the button pulses for a moment.
]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local Offers = {}
local ctx
local player = Players.LocalPlayer

local rocketButton: TextButton
local passButton: TextButton
local passKey: string? = nil -- (the pass on offer now, until passUntil)
local passUntil = 0
local tonight = { Caught = 0, Dark = 0, Winded = 0 } -- what went wrong tonight (the result card's advice)
local offered: { [string]: number } = {} -- how often each has been put in front of you this visit
local LOOK = {
	NightVision = { Text = "👁 NIGHT VISION", For = 60, Bg = Color3.fromRGB(14, 60, 26), Fg = Color3.fromRGB(214, 255, 220) },
	PepperSpray = { Text = "⚡ TASER", For = 50, Bg = Color3.fromRGB(16, 44, 104), Fg = Color3.fromRGB(220, 234, 255) },
	Battery = { Text = "🔋 BATTERY", For = 45, Bg = Color3.fromRGB(86, 50, 8), Fg = Color3.fromRGB(255, 236, 206) },
	Marathon = { Text = "👟 MARATHON", For = 40, Bg = Color3.fromRGB(92, 18, 16), Fg = Color3.fromRGB(255, 224, 220) },
}

local function passOf(key: string)
	for _, q in ctx.Config.Shop.Passes or {} do
		if q.Key == key and q.Id > 0 then
			return q
		end
	end
	return nil
end

local HUNT = { SomeoneElse = true, Guest = true }
local CHASE = { Chase = true, Charge = true }
local chased = false -- he's after someone close to you right now: the rocket button says STOP HIM

local function refresh()
	if not rocketButton then
		return
	end
	local p = ctx.Config.Shop.RocketNight
	local canAct = player:GetAttribute("InGame") == true and not player:GetAttribute("Captured") and not player:GetAttribute("Dead")
		and not player:GetAttribute("Escaped") and not player:GetAttribute("Monster")
	local hunt = HUNT[workspace:GetAttribute("Act") or ""] == true and not workspace:GetAttribute("EndingActive")
	rocketButton.Visible = p ~= nil and p.Id > 0 and canAct and hunt and not player:GetAttribute("Item_Rocket")
	rocketButton.Text = (chased and "🚀 STOP HIM  R$ " or "🚀 ROCKET  R$ ") .. tostring(p and p.Price or 25)
	if passButton then
		local q = passKey and passOf(passKey) or nil
		local look = passKey and LOOK[passKey]
		passButton.Visible = q ~= nil and look ~= nil and canAct and hunt and os.clock() < passUntil and not player:GetAttribute("Pass_" .. (passKey :: string))
			and not (passKey == "PepperSpray" and player:GetAttribute("Item_Taser"))
		if q and look then
			passButton.Text = look.Text .. "  R$ " .. tostring(q.Price)
			passButton.BackgroundColor3 = look.Bg
			passButton.TextColor3 = look.Fg
		end
	end
end

Offers._refresh = refresh -- (tests)

local function flash()
	if rocketButton and rocketButton.Visible then
		local base = Color3.fromRGB(110, 52, 10)
		rocketButton.BackgroundColor3 = Color3.fromRGB(230, 120, 30)
		ctx.UI.tween(rocketButton, 1.2, { BackgroundColor3 = base })
	end
end

-- he's charging or chasing within reach of you: the moment a rocket is worth the most
local function chaseChanged()
	local was = chased
	chased = false
	if CHASE[workspace:GetAttribute("IntruderState") or ""] then
		local him = ctx.Util and ctx.Util.creature and ctx.Util.creature()
		local hr = him and him:FindFirstChild("HumanoidRootPart")
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		chased = hr ~= nil and me ~= nil and (hr.Position - me.Position).Magnitude < 70
	end
	refresh()
	if chased and not was then
		flash()
	end
end
Offers._chaseChanged = chaseChanged -- (tests)

-- put one pass in front of them for a little while (never one they have; the newest reason wins)
function Offers.offerPass(key: string)
	local look = LOOK[key]
	if not look or not passOf(key) or player:GetAttribute("Pass_" .. key) then
		return
	end
	-- (three times a visit is enough for any of them)
	if (offered[key] or 0) >= 3 then
		return
	end
	offered[key] = (offered[key] or 0) + 1
	passKey = key
	passUntil = os.clock() + look.For
	refresh()
	if passButton and passButton.Visible then
		passButton.BackgroundColor3 = look.Bg:Lerp(Color3.new(1, 1, 1), 0.45)
		ctx.UI.tween(passButton, 1.2, { BackgroundColor3 = look.Bg })
	end
	task.delay(look.For + 0.5, refresh)
end
function Offers.shownPass(): string?
	return passButton ~= nil and passButton.Visible and passKey or nil
end

-- (v184) the result card: the pass that answers what went wrong tonight, with why; nil: nothing did, or they have it
function Offers.advice(): (any?, string?)
	local list = {}
	if tonight.Caught > 0 then
		table.insert(list, { "PepperSpray", tonight.Caught > 1 and string.format("He caught you %d times.", tonight.Caught) or "He caught you." })
	end
	if tonight.Dark > 0 then
		table.insert(list, { "Battery", "Your flashlight died." })
	end
	if tonight.Winded > 1 then
		table.insert(list, { "Marathon", "You ran out of breath." })
	end
	for _, a in list do
		local q = passOf(a[1])
		if q and not player:GetAttribute("Pass_" .. a[1]) then
			return q, a[2]
		end
	end
	return nil, nil
end
function Offers._reset() -- (another night begins)
	tonight = { Caught = 0, Dark = 0, Winded = 0 }
	passKey, passUntil = nil, 0
end

function Offers.isRocketShown(): boolean
	return rocketButton ~= nil and rocketButton.Visible
end

-- someone hit him with a rocket
function Offers.rocketHit(shooter: string)
	if shooter == player.DisplayName then
		return
	end
	if ctx.HUD then
		ctx.HUD.notify(shooter .. " knocked him flat with a ROCKET LAUNCHER!", "info")
	end
	refresh()
	flash()
end

function Offers.init(c)
	ctx = c
	ctx.Offers = Offers
end

function Offers.start()
	local UI = ctx.UI
	rocketButton = UI.new("TextButton", {
		Name = "RocketOffer",
		Size = UDim2.fromOffset(190, 34),
		Text = "",
		Font = UI.Font.Bold,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(255, 236, 214),
		BackgroundColor3 = Color3.fromRGB(110, 52, 10),
		BackgroundTransparency = 0.15,
		AutoButtonColor = true,
		LayoutOrder = 8,
		Visible = false,
		Parent = ctx.HUD and (ctx.HUD.OfferColumn or ctx.HUD.LeftColumn) or UI.Root,
	})
	UI.corner(rocketButton, 8)
	UI.stroke(rocketButton, Color3.fromRGB(255, 180, 110), 1, 0.5)
	rocketButton.Activated:Connect(function()
		local p = ctx.Config.Shop.RocketNight
		if p and p.Id > 0 then
			pcall(function()
				MarketplaceService:PromptProductPurchase(player, p.Id)
			end)
		end
	end)
	for _, a in { "InGame", "Captured", "Dead", "Escaped", "Monster", "Item_Rocket" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	passButton = UI.new("TextButton", {
		Name = "PassOffer",
		Size = UDim2.fromOffset(190, 34),
		Text = "",
		Font = UI.Font.Bold,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(214, 255, 220),
		BackgroundColor3 = Color3.fromRGB(14, 60, 26),
		BackgroundTransparency = 0.15,
		AutoButtonColor = true,
		LayoutOrder = 9,
		Visible = false,
		Parent = ctx.HUD and (ctx.HUD.OfferColumn or ctx.HUD.LeftColumn) or UI.Root,
	})
	UI.corner(passButton, 8)
	UI.stroke(passButton, Color3.new(1, 1, 1), 1, 0.6)
	passButton.Activated:Connect(function()
		local q = passKey and passOf(passKey)
		if q then
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(player, q.Id)
			end)
		end
	end)
	for key in LOOK do
		player:GetAttributeChangedSignal("Pass_" .. key):Connect(refresh)
	end
	-- what went wrong: caught (offered once you're free again), the flashlight dead, out of breath
	local held = player:GetAttribute("Captured") == true
	player:GetAttributeChangedSignal("Captured"):Connect(function()
		local now = player:GetAttribute("Captured") == true
		if now and not held then
			tonight.Caught += 1
		elseif held and not now and not player:GetAttribute("Dead") then
			task.delay(6, Offers.offerPass, "PepperSpray") -- (a breath first)
		end
		held = now
	end)
	local dead = false
	player:GetAttributeChangedSignal("Battery"):Connect(function()
		local empty = (tonumber(player:GetAttribute("Battery")) or 100) <= 0
		if empty and not dead then
			tonight.Dark += 1
			Offers.offerPass("Battery")
		end
		dead = empty
	end)
	player:GetAttributeChangedSignal("Winded"):Connect(function()
		if player:GetAttribute("Winded") then
			tonight.Winded += 1
			if tonight.Winded == 2 then
				Offers.offerPass("Marathon")
			end
		end
	end)
	-- (the power's just gone: the night vision offer for a minute)
	local lastAct = workspace:GetAttribute("Act")
	workspace:GetAttributeChangedSignal("Act"):Connect(function()
		local act = workspace:GetAttribute("Act")
		if HUNT[act or ""] and not HUNT[lastAct or ""] then
			Offers.offerPass("NightVision")
		elseif act == "Evening" and lastAct ~= act then
			Offers._reset()
		end
		lastAct = act
	end)
	workspace:GetAttributeChangedSignal("Act"):Connect(refresh)
	workspace:GetAttributeChangedSignal("EndingActive"):Connect(refresh)
	workspace:GetAttributeChangedSignal("IntruderState"):Connect(chaseChanged)
	refresh()
end

return Offers
