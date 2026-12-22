--[[
	Winter — the lobby's part of the winter event on the client (v172): what the present under the big tree says to you.
	It's yours once a day (server WinterService.open, EconomyService.openPresent), so its sign is drawn here, for each
	player: "🎁 TODAY'S PRESENT" while it's waiting, "NEXT ONE IN 5 H" and no prompt once you've opened it.
]]

local Players = game:GetService("Players")

local Winter = {}
local ctx
local Cat
local label: TextLabel?
local prompt: ProximityPrompt?

local function now(): number
	return workspace:GetServerTimeNow()
end

-- is today's present still wrapped, for you?
function Winter.waiting(): boolean
	if not Cat or not Cat.winterLive(now()) then
		return false
	end
	local d = Players.LocalPlayer:GetAttribute("PresentDay")
	return type(d) == "number" and d < Cat.day(now())
end

local function refresh()
	if not label then
		return
	end
	local on = Winter.waiting()
	label.Text = on and "🎁 TODAY'S PRESENT" or string.format("NEXT PRESENT IN %d H", math.max(1, math.ceil((86400 - now() % 86400) / 3600)))
	label.TextTransparency = on and 0 or 0.35
	if prompt then
		prompt.Enabled = on
	end
end
Winter._refresh = refresh

function Winter.init(c)
	ctx = c
	ctx.Winter = Winter
	Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))
end

function Winter.start()
	if not Cat.winterLive(now()) then
		return
	end
	Players.LocalPlayer:GetAttributeChangedSignal("PresentDay"):Connect(refresh)
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby", 30)
		local f = lobby and lobby:WaitForChild("Winter", 30)
		local gift = f and f:WaitForChild("DailyPresent", 30)
		local body = gift and gift:WaitForChild("PresentBody", 30)
		if not body then
			return
		end
		prompt = body:WaitForChild("PresentPrompt", 10) :: ProximityPrompt?
		local sign = Instance.new("BillboardGui")
		sign.Name = "PresentSign"
		sign.Size = UDim2.fromScale(7.4, 1.2)
		sign.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
		sign.MaxDistance = 80
		sign.LightInfluence = 0
		sign.Parent = body
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(245, 242, 235)
		l.TextStrokeTransparency = 0.2
		l.TextStrokeColor3 = Color3.fromRGB(10, 10, 12)
		l.Parent = sign
		label = l
		while label do
			refresh()
			task.wait(60)
		end
	end)
end

return Winter
