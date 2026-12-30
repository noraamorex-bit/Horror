--[[
	PassStands (v184) — four of the game passes standing on dark plinths beside the lobby's front walk, between where you arrive and the
	circles: the taser, the rocket launcher, VIP and the admin panel, each the real thing (World/Props puts the models in) with its
	name, what it does and its price over it.

	Why: half the pass windows anyone ever opened ended in a sale, but almost nobody opened one: they were a list of text two taps deep
	in the SHOP. The prompt on a stand opens Roblox's own purchase window (client Shop, "PassPrompt" with the pass's key); a pass
	you have says so and stops asking.
]]

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local PassStands = {}

local V = Vector3.new
local DARK = Color3.fromRGB(22, 22, 26)
local BRASS = Color3.fromRGB(176, 138, 70)

-- (at: from the lobby's origin; turn: how far each item is turned from facing the walk, for its best side)
PassStands.List = {
	{ Key = "PepperSpray", At = V(-7.6, 0.72, 3.4), Prop = "PassTaser", Size = V(0.9, 1.2, 2.6), Turn = 62 },
	{ Key = "Rocket", At = V(7.6, 0.72, 3.4), Prop = "PassRocket", Size = V(3.6, 1.6, 0.9), Turn = 14 },
	{ Key = "VIP", At = V(-7.6, 0.72, -1), Prop = "PassCrown", Size = V(1.7, 1.2, 1.7), Turn = 20 },
	{ Key = "AdminPanel", At = V(7.6, 0.72, -1), Tablet = true, Turn = 0 },
}

local function passOf(ctx, key: string)
	for _, p in ctx.Config.Shop.Passes do
		if p.Key == key then
			return p
		end
	end
	return nil
end

local function tablet(parent: Instance, cf: CFrame): BasePart
	local at = cf * CFrame.new(0, 0.95, 0) * CFrame.Angles(math.rad(14), 0, 0)
	local body = Kit.box(parent, "Tablet", at, V(2, 1.5, 0.14), Color3.fromRGB(30, 31, 36), Enum.Material.Metal, { CanCollide = false, CastShadow = true })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(400, 300)
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	gui.Parent = body
	local bar = Instance.new("TextLabel")
	bar.Size = UDim2.new(1, 0, 0, 52)
	bar.BackgroundColor3 = Color3.fromRGB(255, 208, 90)
	bar.BorderSizePixel = 0
	bar.Font = Enum.Font.GothamBlack
	bar.TextSize = 32
	bar.Text = "ADMIN"
	bar.TextColor3 = Color3.fromRGB(20, 18, 12)
	bar.Parent = gui
	local COL = { Color3.fromRGB(224, 54, 44), Color3.fromRGB(59, 130, 224), Color3.fromRGB(59, 179, 106), Color3.fromRGB(224, 138, 44), Color3.fromRGB(91, 98, 114), Color3.fromRGB(224, 54, 44) }
	for i, e in { "😱", "🧊", "🌀", "💀", "🔦", "👻" } do
		local b = Instance.new("TextLabel")
		b.Position = UDim2.fromOffset(12 + ((i - 1) % 3) * 128, 64 + math.floor((i - 1) / 3) * 116)
		b.Size = UDim2.fromOffset(120, 106)
		b.BackgroundColor3 = COL[i]
		b.BorderSizePixel = 0
		b.TextSize = 62
		b.Font = Enum.Font.GothamBold
		b.Text = e
		b.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 14)
		c.Parent = b
	end
	return body
end

function PassStands.build(ctx, parent: Instance, origin: Vector3): Folder
	local f = Instance.new("Folder")
	f.Name = "PassStands"
	f.Parent = parent
	for _, s in PassStands.List do
		local pass = passOf(ctx, s.Key)
		if pass and pass.Id ~= 0 then
			local base = origin + s.At
			-- facing the walk, a little toward whoever's coming up it
			local cf = CFrame.lookAt(base, Vector3.new(origin.X, base.Y, base.Z + 4))
			local m = Kit.model(f, "PassStand_" .. s.Key)
			local plinth = Kit.box(m, "Plinth", cf * CFrame.new(0, 1.05, 0), V(1.9, 2.1, 1.9), DARK, Enum.Material.Marble, { CanCollide = true })
			Kit.box(m, "PlinthFoot", cf * CFrame.new(0, 0, 0), V(2.3, 0.5, 2.3), DARK, Enum.Material.Marble, { CanCollide = false })
			Kit.box(m, "PlinthTop", cf * CFrame.new(0, 2.16, 0), V(2.2, 0.12, 2.2), BRASS, Enum.Material.Metal, { CanCollide = false })
			local top = cf * CFrame.new(0, 2.22, 0) * CFrame.Angles(0, math.rad(s.Turn or 0), 0)
			if s.Tablet then
				tablet(m, top)
			else
				Props.swap(Kit.standin(m, s.Prop, top, s.Size))
			end
			local light = Instance.new("PointLight")
			light.Range = 8
			light.Brightness = 1.1
			light.Color = Color3.fromRGB(255, 232, 196)
			light.Parent = Kit.box(m, "PlinthLight", cf * CFrame.new(0, 4.4, -1.2), V(0.2, 0.2, 0.2), DARK, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })

			local bb = Instance.new("BillboardGui")
			bb.Name = "PassSign"
			bb.Size = UDim2.fromScale(4.6, 1.5)
			bb.StudsOffsetWorldSpace = V(0, 3.9, 0)
			bb.MaxDistance = 46
			bb.LightInfluence = 0
			bb:SetAttribute("PassKey", s.Key)
			bb.Parent = plinth
			local function line(name: string, y: number, h: number, font: Enum.Font, text: string, col: Color3)
				local l = Instance.new("TextLabel")
				l.Name = name
				l.BackgroundTransparency = 1
				l.Position = UDim2.fromScale(0, y)
				l.Size = UDim2.fromScale(1, h)
				l.Font = font
				l.TextScaled = true
				l.Text = text
				l.TextColor3 = col
				l.TextStrokeTransparency = 0.35
				l.Parent = bb
			end
			line("Name", 0, 0.38, Enum.Font.GothamBlack, string.upper(pass.Name), Color3.new(1, 1, 1))
			line("What", 0.39, 0.25, Enum.Font.GothamMedium, pass.Sign or pass.Short or "", Color3.fromRGB(205, 203, 196))
			line("Price", 0.67, 0.33, Enum.Font.GothamBold, "R$ " .. tostring(pass.Price), Color3.fromRGB(255, 214, 120))

			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "PassPrompt"
			prompt.ActionText = "Buy  R$ " .. tostring(pass.Price)
			prompt.ObjectText = pass.Name
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 5.5 -- (not from the middle of the walk)
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("PassKey", s.Key)
			prompt.Parent = plinth
		end
	end
	return f
end

return PassStands
