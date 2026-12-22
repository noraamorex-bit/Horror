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
