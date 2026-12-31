--[[
	Frost — the outside in winter (v172, only while the winter event runs), in the house's world and in the lobby.

		Frost.cover(root, inside?)      snow on lawns, roofs, trees, hedges, parked cars; puddles freeze; autumn's gone
		Frost.tree(parent, cf, height)  a lit Christmas tree with presents in front (-Z)
		Frost.snowman(parent, cf)       a snowman facing -Z
		Frost.present(parent, cf, size, kind)
		Frost.string(parent, a, b, sag) a string of coloured lights from a to b
		Frost.prints(parent, from, to)  a line of long, narrow footprints in the snow (nobody's in this family)
		Frost.light(root, on)           every lit thing made here, on or off (the blackout)

	The tree, the snowman, the presents and the wreath are stand-ins: World/Props puts Creator Store models in their
	place (Frost.dress in the lobby, which has no Props.watch).
]]

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Textures = require(script.Parent.Textures)

local Frost = {}

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles

local SNOW = Color3.fromRGB(206, 213, 226)
local SNOW_DIM = Color3.fromRGB(178, 187, 203)
local PRINT = Color3.fromRGB(96, 106, 126)
local ICE = Color3.fromRGB(150, 172, 192)
local BULBS = { Color3.fromRGB(255, 70, 60), Color3.fromRGB(80, 220, 110), Color3.fromRGB(255, 196, 80), Color3.fromRGB(90, 150, 255) }
Frost.Snow = SNOW

local SnowMat = Enum.Material.Snow

local GROUND = { Lawn = true, LawnAcross = true, Ground = true, YardGrass = true }
local GREEN = { Tree = 0.62, Pine = 0.34, Shrub = 0.6, Hedge = 0.55 }

local function outside(p: BasePart, inside: any): boolean
	return not (inside and inside(p.Position))
end

-- snow over everything already built under `root`. `inside(pos)`: true for a point indoors (its things stay as they are)
function Frost.cover(root: Instance, inside: any?): number
	local n = 0
	local slabs = {}
	local gone = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Model") then
			-- autumn's pumpkins and mums
			if d.Name == "Pumpkin" or d.Name == "Mums" or d.Name == "JackFace" then
				table.insert(gone, d)
			end
			continue
		end
		if not d:IsA("BasePart") then
			continue
		end
		local name = d.Name
		local par = d.Parent
		if GROUND[name] then
			d.Color = SNOW
			d.Material = SnowMat
			n += 1
		elseif name == "Puddle" or name == "FloodWater" then
			d.Color = ICE
			d.Material = Enum.Material.Ice
			d.Reflectance = 0.12
			d.Transparency = 0
			n += 1
		elseif name == "Leaf" and d.Position.Y < 1 and outside(d, inside) and math.abs(d.Size.Y - 0.03) < 0.01 then
			table.insert(gone, d) -- (a fallen leaf on the lawn; a houseplant's leaves aren't flat on the ground outdoors)
		elseif d.Material == Enum.Material.RoofShingles or name == "ShedRoof" then
			if d:IsA("WedgePart") then
				d.Color = SNOW
				d.Material = SnowMat
			else
				table.insert(slabs, { d, 0.35, 0.4 }) -- (snow on top: from the attic the roof's underside stays wood)
			end
			n += 1
		elseif name == "Roof" and d.Material == Enum.Material.Metal and d.ClassName == "Part" and d.Size.Y > 0.2 and d.Size.Z > 3 and outside(d, inside) then
			table.insert(slabs, { d, 0.18, -0.35 }) -- (a parked car's roof)
			n += 1
		elseif par and GREEN[par.Name] and name ~= "Trunk" and name ~= "Limb" and name ~= "Root" and name ~= "Collider" and outside(d, inside) then
			d.Color = d.Color:Lerp(SNOW, GREEN[par.Name])
			n += 1
		elseif name == "PostCap" and outside(d, inside) then
			d.Color = SNOW
			d.Material = SnowMat
			n += 1
		elseif name == "Sidewalk" or name == "SidewalkFar" then
			d.Color = SNOW_DIM
			n += 1
		elseif name == "Street" then
			d.Color = Color3.fromRGB(74, 78, 88) -- (packed, gritty)
			d.Reflectance = 0
			n += 1
		end
	end
	for _, g in gone do
		g:Destroy()
	end
	for _, s in slabs do
		local p, h, over = s[1], s[2], s[3]
		-- (the garage's roof runs under the house's side wall, into the room behind it: its snow stops at the wall outside)
		local cut = p.Name == "GarageRoof" and 1.5 or 0
		Kit.box(p.Parent, "RoofSnow", p.CFrame * CF(cut / 2, p.Size.Y / 2 + h / 2 - 0.02, 0), V(math.max(p.Size.X + over - cut, 0.5), h, math.max(p.Size.Z + over, 0.5)), SNOW, SnowMat, { CanCollide = false, CanQuery = false, CastShadow = false })
	end
	return n
end

local function flat(cf: CFrame): CFrame
	local look = cf.LookVector
	return CF(cf.Position) * ANG(0, math.atan2(-look.X, -look.Z), 0)
end

local function lit(p: BasePart)
	p:SetAttribute("Lit", true)
	return p
end

-- a present: a box, two ribbons, a bow (stand-in for PropKey Present1-3)
local WRAPS = { { Color3.fromRGB(170, 30, 36), Color3.fromRGB(240, 236, 226) }, { Color3.fromRGB(36, 96, 60), Color3.fromRGB(200, 40, 44) }, { Color3.fromRGB(196, 190, 176), Color3.fromRGB(206, 160, 70) } }
function Frost.present(parent: Instance, cf: CFrame, size: number, kind: number): Model
	local k = (kind - 1) % #WRAPS + 1
	local m = Kit.model(parent, "Present")
	m:SetAttribute("PropKey", "Present" .. k)
	local base = flat(cf)
	local w, h = size * 0.8, size * 0.74
	local opts = { CanCollide = false, CastShadow = false }
	local body = Kit.box(m, "PresentBody", base * CF(0, h / 2, 0), V(w, h, w), WRAPS[k][1], Enum.Material.SmoothPlastic, opts)
	Kit.box(m, "Ribbon", base * CF(0, h / 2, 0), V(w + 0.03, h + 0.03, w * 0.16), WRAPS[k][2], Enum.Material.SmoothPlastic, opts)
	Kit.box(m, "Ribbon", base * CF(0, h / 2, 0), V(w * 0.16, h + 0.03, w + 0.03), WRAPS[k][2], Enum.Material.SmoothPlastic, opts)
	for _, a in { -0.6, 0.6 } do
		Kit.ellipsoid(m, "Bow", base * CF(math.sin(a) * w * 0.22, h + size * 0.11, 0) * ANG(0, 0, -a), V(w * 0.34, size * 0.22, w * 0.16), WRAPS[k][2], Enum.Material.SmoothPlastic, opts)
	end
	body.CanQuery = true
	m.PrimaryPart = body
	m.WorldPivot = base
	return m
end

function Frost.tree(parent: Instance, cf: CFrame, height: number): Model
	local m = Kit.model(parent, "ChristmasTree")
	m:SetAttribute("PropKey", "ChristmasTree")
	local base = flat(cf)
	local s = height / 10.6
	local at = base * CF(0, 0, 0.45 * s)
	local green = Color3.fromRGB(34, 66, 44)
	Kit.vcyl(m, "TreeSkirt", at * CF(0, 0.06 * s, 0), 0.12 * s, 5.2 * s, Color3.fromRGB(150, 28, 32), Enum.Material.SmoothPlastic)
	Kit.vcyl(m, "TreeTrunk", at * CF(0, 0.7 * s, 0), 1.4 * s, 0.6 * s, Color3.fromRGB(70, 50, 36), Enum.Material.Wood)
	for i, t in { { 0.9, 3.4, 2.7 }, { 3.0, 3.1, 2.15 }, { 5.0, 2.8, 1.6 }, { 6.9, 2.9, 1.05 } } do
		Kit.cone(m, "TreeNeedles", at * CF(0, t[1] * s, 0) * ANG(0, i * 0.35, 0), t[2] * s, t[3] * s * 0.96, 10, green, Enum.Material.LeafyGrass, { CanCollide = false })
	end
	for i = 0, 27 do
		local t = i / 28
		local a = i * 2.4
		local r = (2.5 - 2.1 * t) * s * 0.86
		lit(Kit.ellipsoid(m, "TreeBulb", at * CF(math.cos(a) * r, (1.5 + 7.4 * t) * s, math.sin(a) * r), V(0.22, 0.22, 0.22) * s, BULBS[i % #BULBS + 1], Enum.Material.Neon, { CastShadow = false }))
	end
	local star = lit(Kit.box(m, "TreeStar", at * CF(0, 10.1 * s, 0) * ANG(0, 0, math.rad(45)), V(0.7, 0.7, 0.16) * s, Color3.fromRGB(255, 226, 150), Enum.Material.Neon, { CastShadow = false }))
	star:SetAttribute("Star", true)
	Kit.box(m, "TreeStar", at * CF(0, 10.1 * s, 0), V(0.7, 0.7, 0.14) * s, Color3.fromRGB(255, 226, 150), Enum.Material.Neon, { CastShadow = false }):SetAttribute("Lit", true)
	-- (three boxes in front: with them the stand-in's box is the store model's, presents and all)
	for i, p in { { -1.5, -2.9, 1.1 }, { 0.1, -2.6, 0.8 }, { 1.5, -2.4, 1.2 } } do
		local w = WRAPS[i]
		Kit.box(m, "TreePresent", base * CF(p[1] * s, p[3] * s / 2, p[2] * s + 0.3 * s), V(p[3], p[3], p[3]) * s * 0.95, w[1], Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	m.WorldPivot = base
	-- the glow: warm, on the room around it (its own part: the stand-in's parts go invisible when the store model arrives)
	local g = Kit.box(m, "TreeGlow", at * CF(0, height * 0.42, 0), V(0.2, 0.2, 0.2), BULBS[3], Enum.Material.SmoothPlastic, { CastShadow = false, CanCollide = false })
	g.Transparency = 1
	local light = Instance.new("PointLight")
	light.Name = "TreeLight"
	light.Range = 12 * math.max(1, s)
	light.Brightness = 0.9
	light.Color = Color3.fromRGB(255, 190, 120)
	light.Shadows = false
	light:SetAttribute("Lit", true)
	light.Parent = g
	return m
end

function Frost.snowman(parent: Instance, cf: CFrame): Model
	local m = Kit.model(parent, "Snowman")
	m:SetAttribute("PropKey", "Snowman")
	local b = flat(cf)
	local coal = Color3.fromRGB(24, 24, 26)
	local o = { CanCollide = false }
	Kit.ellipsoid(m, "SnowBall", b * CF(0, 1.35, 0), V(3, 2.8, 3), SNOW, SnowMat, o)
	Kit.ellipsoid(m, "SnowBall", b * CF(0, 3.3, 0), V(2.1, 2, 2.1), SNOW, SnowMat, o)
	Kit.ellipsoid(m, "SnowBall", b * CF(0, 4.75, 0), V(1.5, 1.4, 1.5), SNOW, SnowMat, o)
	for _, x in { -0.27, 0.27 } do
		Kit.ellipsoid(m, "Coal", b * CF(x, 4.95, -0.66), V(0.2, 0.2, 0.12), coal, Enum.Material.SmoothPlastic, o)
	end
	Kit.cyl(m, "Carrot", b * CF(0, 4.7, -0.95) * ANG(0, math.rad(90), 0), 0.6, 0.18, Color3.fromRGB(216, 116, 40), Enum.Material.SmoothPlastic, o)
	Kit.vcyl(m, "Scarf", b * CF(0, 4.1, 0), 0.3, 1.5, Color3.fromRGB(150, 28, 32), Enum.Material.SmoothPlastic, o)
	Kit.vcyl(m, "HatBrim", b * CF(0, 5.4, 0), 0.1, 1.7, coal, Enum.Material.SmoothPlastic, o)
	Kit.vcyl(m, "Hat", b * CF(0, 5.9, 0), 1, 1.1, coal, Enum.Material.SmoothPlastic, o)
	for _, sx in { -1, 1 } do
		Kit.cyl(m, "Stick", b * CF(sx * 1.7, 3.6, 0) * ANG(0, 0, sx * 0.5), 1.7, 0.12, Color3.fromRGB(74, 54, 40), Enum.Material.Wood, o)
	end
	m.WorldPivot = b
	return m
end

function Frost.wreath(parent: Instance, cf: CFrame, d: number): Model
	local m = Kit.model(parent, "Wreath")
	m:SetAttribute("PropKey", "Wreath")
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		Kit.ellipsoid(m, "WreathLeaf", cf * CF(math.cos(a) * d * 0.38, math.sin(a) * d * 0.38, 0) * ANG(0, 0, a), V(d * 0.24, d * 0.2, d * 0.2), Color3.fromRGB(34, 70, 44), Enum.Material.LeafyGrass, { CanCollide = false, CastShadow = false })
	end
	Kit.box(m, "WreathBow", cf * CF(0, -d * 0.38, -d * 0.1), V(d * 0.34, d * 0.16, d * 0.12), Color3.fromRGB(170, 26, 32), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
	m.WorldPivot = cf
	return m
end

-- a knitted stocking hanging from `cf` (its top), the toe towards the frame's +X; `color`
function Frost.stocking(parent: Instance, cf: CFrame, color: Color3, cuff: Color3, h: number?)
	local s = (h or 1.5) / 1.5
	local m = Kit.model(parent, "Stocking")
	local o = { CanCollide = false, CastShadow = false }
	Kit.soft(m, "StockingLeg", cf * CF(0, -0.62 * s, 0), V(0.5, 0.95, 0.2) * s, 0.09 * s, color, Enum.Material.SmoothPlastic, o)
	-- (rounded: the leg runs into the heel, the foot tapers to the toe)
	Kit.ellipsoid(m, "StockingFoot", cf * CF(0.2 * s, -1.2 * s, 0) * ANG(0, 0, -0.16), V(1.0, 0.52, 0.25) * s, color, Enum.Material.SmoothPlastic, o)
	Kit.ellipsoid(m, "StockingHeel", cf * CF(-0.05 * s, -1.14 * s, 0), V(0.46, 0.5, 0.27) * s, cuff, Enum.Material.SmoothPlastic, o)
	Kit.ellipsoid(m, "StockingToe", cf * CF(0.55 * s, -1.26 * s, 0), V(0.4, 0.42, 0.28) * s, cuff, Enum.Material.SmoothPlastic, o)
	Kit.soft(m, "StockingCuff", cf * CF(0, -0.14 * s, 0), V(0.6, 0.32, 0.28) * s, 0.1 * s, cuff, Enum.Material.SmoothPlastic, o)
	return m
end

-- writing on the front (-Z, or `face`) of a part
local function words(p: BasePart, text: string, color: Color3, font: Enum.Font, face: Enum.NormalId?, ppu: number?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Words"
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = ppu or 160
	gui.LightInfluence = 1
	gui.MaxDistance = 40
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = font
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = text
	t.Parent = gui
	return t
end

-- a name on a stocking's cuff (`h`: the stocking's height). His is sewn on by hand: crooked, in the wrong thread
function Frost.stockingName(parent: Instance, cf: CFrame, h: number, name: string, his: boolean?)
	local s = h / 1.5
	local p = Kit.box(parent, "StockingName", cf * CF(0, -0.14 * s, -0.145 * s) * ANG(0, 0, his and 0.13 or 0), V(0.56 * s, 0.24 * s, 0.02), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false })
	p.Transparency = 1
	words(p, name, his and Color3.fromRGB(150, 24, 26) or Color3.fromRGB(120, 26, 30), his and Enum.Font.IndieFlower or Enum.Font.Garamond)
end

--[[
	(v176) Milk and cookies for Santa: a small round table, a plate of five cookies, a glass of milk, a carrot, and Lily's letter
	(the part named "Letter"). Frost.eaten(m, left) leaves that many cookies: the milk goes down with them, crumbs stay behind.
]]
function Frost.cookies(parent: Instance, cf: CFrame): Model
	local m = Kit.model(parent, "SantaTable")
	local b = flat(cf)
	local walnut = Color3.fromRGB(78, 50, 34)
	local o = { CanCollide = false, CastShadow = false }
	Kit.vcyl(m, "TableFoot", b * CF(0, 0.07, 0), 0.14, 1.15, walnut, Enum.Material.Wood)
	Kit.taper(m, "TableStem", b * CF(0, 0.14, 0), 1.95, 0.42, 0.2, 5, walnut, Enum.Material.Wood)
	Kit.vcyl(m, "TableTop", b * CF(0, 2.15, 0), 0.14, 1.9, walnut, Enum.Material.Wood)
	Kit.vcyl(m, "Doily", b * CF(0, 2.227, 0), 0.014, 1.5, Color3.fromRGB(232, 226, 212), Enum.Material.SmoothPlastic, o)
	local top = 2.234
	Kit.vcyl(m, "Plate", b * CF(-0.2, top + 0.02, -0.22), 0.04, 0.9, Color3.fromRGB(226, 224, 218), Enum.Material.SmoothPlastic, o)
	Kit.vcyl(m, "PlateRim", b * CF(-0.2, top + 0.045, -0.22), 0.012, 0.76, Color3.fromRGB(150, 30, 34), Enum.Material.SmoothPlastic, o)
	Kit.vcyl(m, "PlateWell", b * CF(-0.2, top + 0.05, -0.22), 0.012, 0.7, Color3.fromRGB(238, 236, 230), Enum.Material.SmoothPlastic, o)
	for i, q in { { -0.17, 0.1, 0 }, { 0.17, 0.1, 0 }, { 0, -0.17, 0 }, { -0.05, 0.02, 1 }, { 0.07, -0.02, 2 } } do
		local c = b * CF(-0.2 + q[1], top + 0.085 + q[3] * 0.065, -0.22 + q[2]) * ANG(0.05 * (i - 3), i * 1.7, 0.04 * (i - 2))
		local k = Kit.vcyl(m, "Cookie", c, 0.06, 0.31, Color3.fromRGB(186, 132, 78), Enum.Material.Sandstone, o)
		k:SetAttribute("N", i)
		for j = 1, 5 do
			local a = j * 1.26 + i
			Kit.ellipsoid(m, "Chip", c * CF(math.cos(a) * 0.09, 0.03, math.sin(a) * 0.09), V(0.05, 0.03, 0.05), Color3.fromRGB(52, 32, 24), Enum.Material.SmoothPlastic, o):SetAttribute("N", i)
		end
	end
	for i = 1, 11 do
		local a, r = i * 2.4, 0.06 + (i % 4) * 0.075
		local c = Kit.ellipsoid(m, "Crumb", b * CF(-0.2 + math.cos(a) * r, top + 0.065, -0.22 + math.sin(a) * r), V(0.045, 0.025, 0.035) * (0.7 + (i % 3) * 0.3), Color3.fromRGB(172, 120, 70), Enum.Material.Sandstone, o)
		c.Transparency = 1
	end
	-- (milk inside the glass: its height is the level)
	Kit.vcyl(m, "Milk", b * CF(0.42, top + 0.24, 0.05), 0.42, 0.25, Color3.fromRGB(240, 238, 230), Enum.Material.SmoothPlastic, o)
	local glass = Kit.vcyl(m, "Glass", b * CF(0.42, top + 0.28, 0.05), 0.56, 0.3, Color3.fromRGB(210, 224, 230), Enum.Material.Glass, o)
	glass.Transparency = 0.72
	Kit.cyl(m, "Carrot", b * CF(-0.08, top + 0.05, 0.4) * ANG(0, 0.3, 0), 0.44, 0.09, Color3.fromRGB(222, 118, 44), Enum.Material.SmoothPlastic, o)
	Kit.ellipsoid(m, "CarrotTop", b * CF(0.19, top + 0.06, 0.32), V(0.2, 0.06, 0.12), Color3.fromRGB(60, 120, 50), Enum.Material.SmoothPlastic, o)
	-- the letter, leaning on the glass
	local letter = Kit.box(m, "Letter", b * CF(0.44, top + 0.27, -0.2) * ANG(-0.28, -0.18, 0), V(0.52, 0.56, 0.015), Color3.fromRGB(238, 232, 212), Enum.Material.SmoothPlastic, o)
	letter.CanQuery = true
	words(letter, "Dear\nSanta", Color3.fromRGB(176, 40, 44), Enum.Font.IndieFlower)
	m.PrimaryPart = letter
	m.WorldPivot = b
	return m
end

function Frost.eaten(m: Model, left: number, answered: boolean?)
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			local n = d:GetAttribute("N")
			if type(n) == "number" then
				d.Transparency = n > left and 1 or 0
			elseif d.Name == "Crumb" then
				d.Transparency = left < 5 and 0 or 1
			elseif d.Name == "Milk" then
				local full = 0.42
				local h = math.max(0.02, full * left / 5)
				local up = d.CFrame.RightVector -- (a cylinder's own axis)
				d.CFrame = d.CFrame + up * ((h - d.Size.X) / 2) * (up.Y > 0 and 1 or -1)
				d.Size = V(h, d.Size.Y, d.Size.Z)
			elseif d.Name == "Carrot" or d.Name == "CarrotTop" then
				d.Transparency = left == 0 and 1 or 0
			elseif d.Name == "Letter" and answered then
				local t = d:FindFirstChildWhichIsA("TextLabel", true)
				if t then
					t.Text = "Thank you,\nLily."
					t.TextColor3 = Color3.fromRGB(30, 26, 30)
					t.Font = Enum.Font.Garamond
				end
			end
		end
	end
end

--[[
	(v176) The present nobody bought: a box a tall man could fold himself into, wrapped in the hall's own wallpaper, a dark red ribbon
	and a bow, a tag. cf: the middle of its floor, its front (-Z) with the tag. The parts of the lid carry Lid = true: Frost.lid(m, k)
	turns them up on the back edge, 0 shut .. 1 open. Nothing in it (it's black inside).
]]
local BOX_W, BOX_H = 4.3, 4.2
Frost.BoxSize = V(BOX_W, BOX_H + 0.7, BOX_W)
function Frost.bigPresent(parent: Instance, cf: CFrame, tag: string): Model
	local m = Kit.model(parent, "LastPresent")
	local b = flat(cf)
	local emerald, dark, red = Color3.fromRGB(18, 58, 48), Color3.fromRGB(5, 5, 6), Color3.fromRGB(112, 16, 24)
	local tone = Color3.fromRGB(235, 235, 235)
	local o = { CanCollide = false }
	local F = Enum.NormalId
	local w, h = BOX_W, BOX_H
	for i, s in { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } do
		local wall = b * CF(s[1] * (w / 2 - 0.05), h / 2, s[2] * (w / 2 - 0.05)) * ANG(0, -(i - 1) * math.pi / 2, 0)
		local p = Kit.box(m, "BoxSide", wall, V(w - (i % 2 == 0 and 0.2 or 0), h, 0.1), emerald, Enum.Material.SmoothPlastic, o)
		Textures.apply(p, "Fans", { F.Front }, tone)
		Kit.box(m, "BoxInside", wall * CF(0, 0, 0.055), V(w - 0.25, h - 0.02, 0.02), dark, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
		Kit.box(m, "BoxRibbon", wall * CF(0, 0, -0.06), V(0.5, h, 0.03), red, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
	end
	Kit.box(m, "BoxInside", b * CF(0, 0.06, 0), V(w - 0.12, 0.1, w - 0.12), dark, Enum.Material.SmoothPlastic, o)
	local lid = {}
	local function onLid(p: BasePart): BasePart
		p:SetAttribute("Lid", true)
		table.insert(lid, p)
		return p
	end
	local lw = w + 0.24
	local top = onLid(Kit.box(m, "BoxLid", b * CF(0, h + 0.3, 0), V(lw, 0.72, lw), emerald, Enum.Material.SmoothPlastic, o))
	Textures.apply(top, "Fans", { F.Top, F.Front, F.Back, F.Left, F.Right }, tone)
	onLid(Kit.box(m, "BoxRibbon", b * CF(0, h + 0.3, 0), V(0.5, 0.76, lw + 0.06), red, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false }))
	onLid(Kit.box(m, "BoxRibbon", b * CF(0, h + 0.3, 0), V(lw + 0.06, 0.76, 0.5), red, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false }))
	-- the bow: four loops of ribbon round a knot
	local y = h + 0.68
	for i = 0, 3 do
		local side = b * CF(0, y, 0) * ANG(0, i * math.pi / 2 + 0.4, 0)
		local r = i % 2 == 0 and 1 or 0.86
		local prev: Vector3? = nil
		for j = 0, 9 do
			local t = j / 9
			-- (out along the lid and back over the top, pinched at the knot)
			local q = V(0, 0.05 + math.sin(t * math.pi) * 0.12 + t * 0.62 * math.sin(t * math.pi) + t * 0.12, -math.sin(t * math.pi) * 1.25 * r)
			if prev then
				local mid = (prev + q) / 2
				local d = q - prev
				local wide = 0.2 + 0.34 * math.sin((j - 0.5) / 9 * math.pi)
				onLid(Kit.box(m, "BoxBow", side * CF(mid) * ANG(math.atan2(d.Y, -d.Z), 0, 0), V(wide, 0.045, d.Magnitude + 0.05), j % 2 == 0 and red or red:Lerp(dark, 0.14), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false }))
			end
			prev = q
		end
	end
	onLid(Kit.ellipsoid(m, "BoxBow", b * CF(0, y + 0.16, 0), V(0.42, 0.34, 0.42), red, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false }))
	-- the tag, hung off the ribbon at the front
	local card = Kit.box(m, "BoxTag", b * CF(0.86, h - 0.62, -w / 2 - 0.05) * ANG(0.03, 0, -0.09), V(1.15, 0.72, 0.02), Color3.fromRGB(236, 228, 206), Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
	words(card, tag, Color3.fromRGB(40, 30, 32), Enum.Font.IndieFlower, nil, 120)
	card.CanQuery = true
	m.PrimaryPart = card
	m.WorldPivot = b
	for _, p in lid do
		p:SetAttribute("C0", b:ToObjectSpace(p.CFrame))
	end
	return m
end

function Frost.lid(m: Model, k: number, lift: number?)
	local b = m.WorldPivot
	local hinge = CF(0, BOX_H - 0.06, BOX_W / 2 + 0.12)
	local turn = hinge * ANG(1.95 * k, 0, 0) * hinge:Inverse()
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("Lid") then
			p.CFrame = b * CF(0, lift or 0, 0) * turn * (p:GetAttribute("C0") :: any)
		end
	end
end

function Frost.string(parent: Instance, a: Vector3, b: Vector3, sag: number, gap: number?): Model
	local m = Kit.model(parent, "StringLights")
	local span = b - a
	local n = math.max(2, math.floor(span.Magnitude / (gap or 2.2)))
	local function at(t: number): Vector3
		return a + span * t - V(0, math.sin((t * math.max(1, math.floor(span.Magnitude / 11))) % 1 * math.pi) * sag, 0)
	end
	for i = 0, n do
		lit(Kit.ellipsoid(m, "StringBulb", CF(at(i / n) - V(0, 0.16, 0)), V(0.2, 0.3, 0.2), BULBS[i % #BULBS + 1], Enum.Material.Neon, { CanCollide = false, CanQuery = false, CastShadow = false }))
		if i < n then
			local p, q = at(i / n), at((i + 1) / n)
			Kit.box(m, "StringWire", CFrame.lookAt((p + q) / 2, q), V(0.05, 0.05, (q - p).Magnitude), Color3.fromRGB(26, 34, 28), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false })
		end
	end
	return m
end

-- icicles along an eave
function Frost.icicles(parent: Instance, a: Vector3, b: Vector3, seed: number)
	local rng = Random.new(seed)
	local span = b - a
	local n = math.floor(span.Magnitude / 0.9)
	for i = 0, n do
		local h = rng:NextNumber(0.3, 1.1)
		Kit.vcyl(parent, "Icicle", CF(a + span * (i / math.max(n, 1)) - V(0, h / 2, 0)), h, rng:NextNumber(0.08, 0.15), Color3.fromRGB(196, 214, 230), Enum.Material.Ice, { CanCollide = false, CanQuery = false, CastShadow = false })
	end
end

-- his: one line of long, narrow prints, far too far apart; they end where `to` is
function Frost.prints(parent: Instance, from: Vector3, to: Vector3): number
	local dir = V(to.X - from.X, 0, to.Z - from.Z)
	local fwd = dir.Unit
	local right = V(-fwd.Z, 0, fwd.X)
	local yaw = math.atan2(-fwd.X, -fwd.Z)
	local i, d = 0, 0
	while d < dir.Magnitude do
		local at = from + fwd * d + right * (i % 2 == 0 and -0.5 or 0.5)
		local cf = CF(at) * ANG(0, yaw, 0)
		local o = { CanCollide = false, CanQuery = false, CastShadow = false }
		-- (a long narrow sole, a heel, toes held close: barefoot)
		Kit.box(parent, "SnowPrint", cf * CF(0, 0.02, 0.05), V(0.44, 0.04, 1.35), PRINT, SnowMat, o)
		Kit.box(parent, "SnowPrint", cf * CF(0, 0.025, 0.72), V(0.52, 0.04, 0.4), PRINT, SnowMat, o)
		for k, a in { -0.2, -0.07, 0.07, 0.2 } do
			Kit.box(parent, "SnowPrint", cf * ANG(0, -a, 0) * CF(0, 0.03, -0.86 + (k - 1) * 0.03), V(0.1, 0.04, 0.42), PRINT, SnowMat, o)
		end
		d += 3.1
		i += 1
	end
	return i
end

--[[ (v185) The lawn isn't a table: low drifts of snow, wide and soft, some leaning on others. `areas`: { x0, x1, z0, z1 } each,
	on the ground at `y`. Nothing to bump into, and he and you walk through them. Returns how many. ]]
function Frost.drifts(parent: Instance, y: number, areas: { { number } }, seed: number): number
	local rng = Random.new(seed)
	local n = 0
	for _, a in areas do
		local w, d = a[2] - a[1], a[4] - a[3]
		for _ = 1, math.max(1, math.round(w * d / 190)) do
			local sx, sz, h = rng:NextNumber(13, 24), rng:NextNumber(9, 15), rng:NextNumber(0.22, 0.5)
			sx, sz = math.min(sx, w), math.min(sz, d)
			local at = V(rng:NextNumber(a[1] + sx / 2, a[2] - sx / 2 + 0.01), y - h * 0.12, rng:NextNumber(a[3] + sz / 2, a[4] - sz / 2 + 0.01))
			local cf = CF(at) * ANG(0, rng:NextNumber(-0.35, 0.35), 0)
			Kit.ellipsoid(parent, "SnowDrift", cf, V(sx, h * 2, sz), SNOW, SnowMat, { CanCollide = false, CanQuery = false, CastShadow = false })
			n += 1
		end
	end
	return n
end

-- everything lit here, on or off. The store tree's own bulbs are Neon: remembered the first time they're seen
function Frost.light(root: Instance, on: boolean)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Material == Enum.Material.Neon and d:GetAttribute("Lit") == nil then
				d:SetAttribute("Lit", true)
			end
			if d:GetAttribute("Lit") then
				d.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			end
		elseif d:IsA("PointLight") and d:GetAttribute("Lit") then
			d.Enabled = on
		end
	end
end

-- the Creator Store models for these, where nothing else does it (the lobby)
function Frost.dress(m: Instance)
	Props.swap(m)
end

return Frost
