--[[
	make_lodger.luau <coat.rbxm> <head.rbxm> <hat.rbxm> <out.rbxm> — (v174, the owner: "my games monster is just a typical zombie
	I want some sophistication") his new body: the Lodger. A very tall, thin gentleman in a long mourning coat (Creator Store
	129753117931607: only its coat, trousers, shoes, gloves and tie, skinned to a 58-bone biped; the machine head and the rest are
	left out), a serene porcelain head with hollow eyes (13396300652) mended with gold (kintsugi.json), a mourning hat (2633040331)
	and a brass candle lantern in his right hand, built here.
	Model "Creature" > MeshPart "Body" (invisible, holds the bones) + the skinned pieces welded to it (attribute SkinPiece) + the
	rigid props: each group's root part (attributes Prop, Bone; Hang: hangs straight down whatever the hand does, Drop: the grip above it,
	in root part heights) on a Motor6D from Body, everything else in the group welded to the root. SkinPose.props /
	propFrames drive the motors. Run from the repo root:
		python3 tools/assets/fetch.py <cache> 129753117931607 13396300652 2633040331
		lune run tools/creature/make_lodger.luau <cache>/129753117931607.bin <cache>/13396300652.bin <cache>/2633040331.bin assets/Creature.rbxm
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local CFrame, Vector3, Instance, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Instance, roblox.Color3, roblox.Enum
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles

local src = roblox.deserializeModel(fs.readFile(process.args[1]))[1]
local rootPart = src:FindFirstChild("RootPart")
assert(rootPart, "no RootPart: not the expected source")
local WANT = { Object_0 = "Coat", Object_1 = "Suit", Object_3 = "Gloves", Object_4 = "Tie" }
local pieces = {}
for _, c in src:GetChildren() do
	if c:IsA("MeshPart") and WANT[c.Name] then
		table.insert(pieces, c)
	end
end
assert(#pieces == 4, "expected 4 pieces, got " .. #pieces)

local mn, mx = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
for _, p in pieces do
	local rel, h = rootPart.CFrame:ToObjectSpace(p.CFrame), p.Size / 2
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local q = rel * V(h.X * sx, h.Y * sy, h.Z * sz)
				mn = V(math.min(mn.X, q.X), math.min(mn.Y, q.Y), math.min(mn.Z, q.Z))
				mx = V(math.max(mx.X, q.X), math.max(mx.Y, q.Y), math.max(mx.Z, q.Z))
			end
		end
	end
end
local model = Instance.new("Model")
model.Name = "Creature"
local function still(p)
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
end
local body = Instance.new("MeshPart")
body.Name = "Body"
body.Size = mx - mn
body.CFrame = rootPart.CFrame * CF((mn + mx) / 2)
body.Transparency = 1
body.CastShadow = false
still(body)
body.Parent = model
local toBody = body.CFrame:Inverse() * rootPart.CFrame
for _, b in rootPart:GetChildren() do
	if b:IsA("Bone") then
		b.CFrame = toBody * b.CFrame
		b.Parent = body
	end
end
local byName = {}
for _, d in body:GetDescendants() do
	if d:IsA("Bone") then
		byName[d.Name] = d
		for _, c in d:GetChildren() do
			if not c:IsA("Bone") then
				c:Destroy()
			end
		end
	end
end
local function idOf(uri)
	return string.match(tostring(uri), "id=(%d+)") or string.match(tostring(uri), "rbxassetid://(%d+)")
end
local function weld(a, b)
	-- (v177, the owner: "his hat is bugged into his face": these were WeldConstraints, and one made outside Studio is saved without its
	-- offset, so in the live game every welded piece snapped onto its group's root: the hat into the skull, the lantern flat on its
	-- base plate. A Weld carries its offset itself)
	local w = Instance.new("Weld")
	w.Part0 = a
	w.Part1 = b
	w.C0 = a.CFrame:ToObjectSpace(b.CFrame)
	w.C1 = CFrame.new()
	w.Parent = b
end
for _, p in pieces do
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	local tex = sa and idOf(sa.ColorMapContent.Uri) or idOf(p.TextureContent.Uri)
	for _, c in p:GetChildren() do
		c:Destroy()
	end
	p.Name = WANT[p.Name]
	p.MeshContent = roblox.Content.fromUri("rbxassetid://" .. assert(idOf(p.MeshContent.Uri)))
	still(p)
	p.CastShadow = true
	p:SetAttribute("SkinPiece", true)
	p.Material = Enum.Material.Fabric
	if p.Name == "Gloves" then
		-- (his gloves are white kid leather: the hands you see before the rest of him)
		p.TextureContent = roblox.Content.none
		p.Color = Color3.fromRGB(226, 218, 202)
		p.Material = Enum.Material.SmoothPlastic
	elseif p.Name == "Tie" then
		p.TextureContent = roblox.Content.none
		p.Color = Color3.fromRGB(92, 18, 24)
	else
		-- (the colour map on the MeshPart itself: v157, a SurfaceAppearance made outside Studio draws nothing)
		p.TextureContent = roblox.Content.fromUri("rbxassetid://" .. assert(tex))
	end
	p.Parent = model
	weld(body, p)
end

-- a bone's rest frame in the body's space (matched by name: lune hands out new userdata per lookup)
local function restOf(name)
	local b, chain = byName[name], {}
	while b and b:IsA("Bone") do
		table.insert(chain, 1, b.CFrame)
		b = b.Parent
	end
	local cf = CFrame.identity
	for _, c in chain do
		cf = cf * c
	end
	return cf
end
local HEAD, HAND = "ValveBiped.Bip01_Head1_2", "ValveBiped.Bip01_R_Hand_24"
assert(byName[HEAD] and byName[HAND], "bones")

-- a frame at p whose X axis runs along d (a cylinder's own axis; lune's CFrame.lookAt comes out transposed)
local function along(p, d)
	local x = d.Unit
	local y = (math.abs(x.Y) > 0.9 and V(0, 0, 1) or V(0, 1, 0))
	local z = x:Cross(y).Unit
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end
-- a prop group: its root part placed at `at` (this asset's space, the soles on y = 0) and hung on a bone
local function group(part, name, bone, at, hang)
	part.CFrame = body.CFrame * toBody * at
	still(part)
	part:SetAttribute("Prop", name)
	part:SetAttribute("Bone", bone)
	if hang then
		part:SetAttribute("Hang", true)
	end
	part.Parent = model
	local m = Instance.new("Motor6D")
	m.Name = "Prop" .. name
	m.Part0 = body
	m.Part1 = part
	m.C0 = toBody * at
	m.Parent = part
	return part
end
local function piece(root, name, shape, rel, size, color, mat, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType[shape]
	p.Size = size
	p.CFrame = root.CFrame * rel
	p.Color = color
	p.Material = Enum.Material[mat]
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	still(p)
	p:SetAttribute("PropPart", root:GetAttribute("Prop")) -- (which group it belongs to)
	p.Parent = model
	weld(root, p)
	return p
end
-- an egg (a ball stretched: a Ball part is always round, a Sphere mesh isn't)
local function egg(root, name, rel, size, color, mat)
	local p = piece(root, name, "Block", rel, size, color, mat)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end

-- the head: porcelain, narrower and longer than life (mesh units -> this asset's units)
local PORCELAIN = Color3.fromRGB(232, 226, 212)
local GOLD = Color3.fromRGB(222, 168, 70)
local BLACK = Color3.new(0, 0, 0)
local KX, KY, KZ = 0.00164, 0.00206, 0.0018
local headAt = CF(0, 3.262, 0.035)
local head = roblox.deserializeModel(fs.readFile(process.args[2]))[1]
if not head:IsA("MeshPart") then
	head = head:FindFirstChildWhichIsA("MeshPart", true)
end
head = head:Clone()
for _, c in head:GetChildren() do
	c:Destroy()
end
for k in head:GetAttributes() do
	head:SetAttribute(k, nil)
end
head.Name = "PorcelainHead"
head.MeshContent = roblox.Content.fromUri("rbxassetid://9095451951")
head.Size = V(194.7907 * KX, 297.0854 * KY, 244.585 * KZ)
head.Color = PORCELAIN
head.Material = Enum.Material.SmoothPlastic
head.Reflectance = 0.04
head.CastShadow = true
group(head, "Head", HEAD, headAt)
local function h(x, y, z)
	return V(x * KX, y * KY, z * KZ)
end
-- hollow: black inside, so the eyes and the mouth are holes, not windows
egg(head, "Hollow", CF(h(0, 22, 14)), h(152, 215, 176), BLACK, "Neon")
-- far inside each eye, an ember
for _, sx in { -1, 1 } do
	local e = Instance.new("Bone")
	e.Name = sx > 0 and "EyeR" or "EyeL"
	e.CFrame = restOf(HEAD):Inverse() * toBody * headAt * CF(h(sx * 33.5, 16.5, -76))
	e.Parent = byName[HEAD]
	egg(head, "Ember", CF(h(sx * 33.5, 16.5, -73)), h(4.2, 4, 4.2), Color3.fromRGB(255, 196, 120), "Neon")
end
-- the mends: gold, laid along the breaks
for _, s in serde.decode("json", fs.readFile("tools/creature/kintsugi.json")) do
	local a, b = h(s[1], s[2], s[3]), h(s[4], s[5], s[6])
	local w = s[7] * 0.0026
	piece(head, "Mend", "Cylinder", along((a + b) / 2, b - a), V((b - a).Magnitude + w * 0.5, w, w), GOLD, "Metal", { CastShadow = false })
end
-- the hat, worn low and a shade crooked
local hat = roblox.deserializeModel(fs.readFile(process.args[3]))[1]
hat = hat:FindFirstChildWhichIsA("MeshPart", true):Clone()
for _, c in hat:GetChildren() do
	c:Destroy()
end
hat.Name = "Hat"
hat.MeshContent = roblox.Content.fromUri("rbxassetid://14714284")
local HK = 0.33
hat.Size = V(1.94043, 1.06149, 2.11801) * HK
hat.CFrame = head.CFrame * CF(0.004, 0.276, 0.024) * ANG(-0.05, 0, 0.05)
hat.Color = Color3.fromRGB(20, 19, 21)
hat.Material = Enum.Material.Fabric
hat.CastShadow = true
still(hat)
hat:SetAttribute("PropPart", "Head")
hat.Parent = model
weld(head, hat)

-- the maw: a black gape that opens down his face when he screams (SkinPose.maw sizes it; nothing at rest)
local maw = Instance.new("Part")
maw.Name = "Maw"
maw.Size = h(46, 6, 26)
maw.Color = BLACK
maw.Material = Enum.Material.Neon -- (black neon takes no light at all: a hole, not an object)
maw.CastShadow = false
local ms = Instance.new("SpecialMesh")
ms.MeshType = Enum.MeshType.Sphere
ms.Parent = maw
group(maw, "Maw", HEAD, headAt * CF(h(0, -57, -91)))

-- the stand-up collar round his neck
local WHITE = Color3.fromRGB(222, 217, 205)
local collar = Instance.new("Part")
collar.Name = "Collar"
collar.Shape = Enum.PartType.Cylinder
collar.Size = V(0.13, 0.21, 0.21)
collar.Color = WHITE
collar.Material = Enum.Material.SmoothPlastic
group(collar, "Collar", "ValveBiped.Bip01_Neck1_3", CF(0, 2.985, 0.075) * ANG(-0.22, 0, math.pi / 2))

-- (v177, the owner: "Make the designs even more sophisticated") a doll's painted hair, close to the skull, gathered at the nape into a
-- short queue with a crimson bow, its two ribbon ends hanging loose (SkinPose lets them stream out behind him when he runs); the same
-- crimson round the hat
local HAIR = Color3.fromRGB(26, 20, 21)
local CRIMSON = Color3.fromRGB(112, 20, 28)
egg(head, "Hair", CF(h(0, -4, 66)) * ANG(0.2, 0, 0), h(158, 150, 122), HAIR, "SmoothPlastic")
egg(head, "Hair", CF(h(0, 62, 34)) * ANG(0.12, 0, 0), h(184, 196, 196), HAIR, "SmoothPlastic")
for _, q in { { 0, -22, 118, 92, 74, 52 }, { 0, -62, 138, 62, 74, 42 }, { 0, -104, 150, 50, 70, 36 }, { 0, -140, 154, 34, 48, 26 } } do
	egg(head, "Queue", CF(h(q[1], q[2], q[3])) * ANG(-0.2, 0, 0), h(q[4], q[5], q[6]), HAIR, "SmoothPlastic")
end
for _, sx in { -1, 1 } do
	egg(head, "Bow", CF(h(sx * 34, -38, 150)) * ANG(0.1, sx * 0.35, sx * 0.3), h(62, 34, 22), CRIMSON, "SmoothPlastic")
end
egg(head, "BowKnot", CF(h(0, -38, 156)), h(24, 26, 26), CRIMSON, "SmoothPlastic")
-- (the hat's band: twelve flat lengths of silk round the crown)
for i = 0, 15 do
	local a, b = i * math.pi / 8, (i + 1) * math.pi / 8
	local RX, RZ = 0.612 * HK, 0.69 * HK
	local p0, p1 = V(math.cos(a) * RX, 0, math.sin(a) * RZ), V(math.cos(b) * RX, 0, math.sin(b) * RZ)
	local band = piece(head, "HatBand", "Block", head.CFrame:ToObjectSpace(hat.CFrame) * CF(0, -0.075 * HK, 0) * along((p0 + p1) / 2, p1 - p0), V((p1 - p0).Magnitude * 1.04, 0.14 * HK, 0.012), CRIMSON, "Fabric")
	band.CastShadow = false
end
-- the ribbon ends: they hang straight down from the bow
local ribbon = Instance.new("Part")
ribbon.Name = "Ribbon"
ribbon.Size = V(0.034, 0.2, 0.007)
ribbon.Color = CRIMSON
ribbon.Material = Enum.Material.Fabric
ribbon.CastShadow = false
local bowAt = headAt * CF(h(0, -44, 164))
group(ribbon, "Ribbon", HEAD, CF(bowAt.Position + V(-0.018, -0.1, 0.01)), true)
ribbon:SetAttribute("Drop", 0.5)
for _, q in { { 0, -0.19, 0.004, 0.06, 0.2 }, { 0.036, 0.01, 0.002, -0.04, 0.18 }, { 0.042, -0.155, 0.007, 0.05, 0.16 } } do
	piece(ribbon, "RibbonEnd", "Block", CF(q[1], q[2], q[3]) * ANG(q[4], 0, q[1] == 0 and -0.04 or 0.05), V(0.034, q[5], 0.007), CRIMSON, "Fabric", { CastShadow = false })
end

-- his shirt front (white, starched, under the tie: he was one black shape in the dark), laid on the real surface of the suit
-- { height, half its width, how far forward }, the soles on y = 0
local LINEN = Color3.fromRGB(224, 219, 208)
local SPINE4, SPINE1 = "ValveBiped.Bip01_Spine4_64", "ValveBiped.Bip01_Spine1_66"
local ROWS = { { 2.94, 0.07, -0.108 }, { 2.905, 0.086, -0.131 }, { 2.87, 0.096, -0.141 }, { 2.835, 0.1, -0.151 }, { 2.80, 0.098, -0.161 },
	{ 2.765, 0.092, -0.177 }, { 2.73, 0.084, -0.195 }, { 2.695, 0.076, -0.212 }, { 2.66, 0.067, -0.228 }, { 2.625, 0.058, -0.239 },
	{ 2.59, 0.049, -0.247 }, { 2.555, 0.04, -0.253 }, { 2.52, 0.031, -0.257 }, { 2.485, 0.022, -0.261 } }
-- (his chest bends in the bow and the run: each strip of cloth moves with the bones the suit under it does, by its own skin weights)
local BONES = { N = "ValveBiped.Bip01_Neck1_3", S4 = SPINE4, S2 = "ValveBiped.Bip01_Spine2_65", S1 = SPINE1, S0 = "ValveBiped.Bip01_Spine_67", PE = "ValveBiped.Bip01_Pelvis_78" }
local WEIGHTS = { { 2.95, N = 0.33, S4 = 0.67 }, { 2.9, N = 0.16, S4 = 0.84 }, { 2.85, S4 = 0.88, S2 = 0.12 }, { 2.78, S4 = 0.79, S2 = 0.21 }, { 2.65, S4 = 0.35, S2 = 0.62, S1 = 0.03 },
	{ 2.55, S4 = 0.19, S2 = 0.58, S1 = 0.23 }, { 2.4, S2 = 0.39, S1 = 0.51, S0 = 0.1 }, { 2.3, S2 = 0.21, S1 = 0.52, S0 = 0.27 }, { 2.2, S1 = 0.37, S0 = 0.51, PE = 0.12 },
	{ 2.05, S1 = 0.12, S0 = 0.36, PE = 0.52 }, { 1.9, S0 = 0.1, PE = 0.9 } }
local function clothAt(y: number): string
	local a, b, k = WEIGHTS[1], WEIGHTS[1], 0
	for i = 1, #WEIGHTS - 1 do
		if y <= WEIGHTS[i][1] and y >= WEIGHTS[i + 1][1] then
			a, b = WEIGHTS[i], WEIGHTS[i + 1]
			k = (a[1] - y) / (a[1] - b[1])
		end
	end
	local out = {}
	for _, key in { "N", "S4", "S2", "S1", "S0", "PE" } do
		local w = (a[key] or 0) * (1 - k) + (b[key] or 0) * k
		if w > 0.01 then
			table.insert(out, BONES[key] .. "=" .. string.format("%.3f", w))
		end
	end
	return table.concat(out, ";")
end
local cloths = 0
local function onCloth(part: any, at: CFrame): any -- a new group lying on the suit at `at`
	cloths += 1
	group(part, "Cloth" .. cloths, SPINE4, at)
	part:SetAttribute("Blend", clothAt(at.Position.Y))
	return part
end
local function relOn(root: any, at: CFrame): CFrame -- (a frame in this asset's space, as that group's pieces want it)
	return root.CFrame:Inverse() * (body.CFrame * toBody * at)
end
local function rowAt(y: number): (number, number) -- half width, forward
	for i = 1, #ROWS - 1 do
		local a, b = ROWS[i], ROWS[i + 1]
		if y <= a[1] and y >= b[1] then
			local k = (a[1] - y) / (a[1] - b[1])
			return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
		end
	end
	return ROWS[#ROWS][2], ROWS[#ROWS][3]
end
local top, strip = nil, nil
for i = 0, 26 do
	local y = 2.94 - i * 0.0175
	local w, f = rowAt(y)
	local _, f2 = rowAt(math.max(ROWS[#ROWS][1], y - 0.03))
	local at = CF(-0.002, y, f - 0.0025) * ANG(math.atan2(f - f2, 0.03), 0, 0)
	local size = V(w * 2, 0.0225, 0.004)
	if i % 3 == 0 then
		strip = Instance.new("Part")
		strip.Name = "ShirtFront"
		strip.Size = size
		strip.Color = LINEN
		strip.Material = Enum.Material.SmoothPlastic
		strip.CastShadow = false
		onCloth(strip, at)
		top = top or strip
	else
		piece(strip, "ShirtFront", "Block", relOn(strip, at), size, LINEN, "SmoothPlastic", { CastShadow = false })
	end
	-- (v177: every third strip, a backing a little behind that runs under its neighbours, so nothing dark opens up between the strips when
	-- he bends, and a piped edge down each side: the strips' ends stood out as a saw's teeth)
	if i % 3 == 1 then
		piece(strip, "ShirtBack", "Block", relOn(strip, at * CF(0, 0, 0.0035)), V(w * 2 - 0.012, 0.088, 0.003), LINEN, "SmoothPlastic", { CastShadow = false })
		local yA, yB = math.min(2.94, y + 0.0275), math.max(ROWS[#ROWS][1], y - 0.0275)
		local wA, fA = rowAt(yA)
		local wB, fB = rowAt(yB)
		for _, sx in { -1, 1 } do
			local pa, pb = V(-0.002 + sx * (wA + 0.001), yA, fA - 0.0035), V(-0.002 + sx * (wB + 0.001), yB, fB - 0.0035)
			piece(strip, "ShirtEdge", "Cylinder", relOn(strip, along((pa + pb) / 2, pa - pb)), V((pa - pb).Magnitude + 0.004, 0.009, 0.009), LINEN, "SmoothPlastic", { CastShadow = false })
		end
	end
end
local function seed(name: string, size: Vector3, color: Color3, mat: string, at: CFrame): any
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = size
	p.Color = color
	p.Material = Enum.Material[mat]
	p.CastShadow = false
	return onCloth(p, at)
end
-- the wings of the collar, folded down either side of the knot
for _, sx in { -1, 1 } do
	piece(top, "CollarWing", "Block", relOn(top, CF(sx * 0.05, 2.878, -0.158) * ANG(0.36, -sx * 0.3, sx * 0.7)), V(0.034, 0.084, 0.006), LINEN, "SmoothPlastic", { CastShadow = false })
end
-- a garnet pin in the tie, set in gold
local pin = seed("TiePinSet", V(0.021, 0.021, 0.021), GOLD, "Metal", CF(-0.004, 2.69, -0.235))
piece(pin, "TiePin", "Ball", relOn(pin, CF(-0.004, 2.69, -0.243)), V(0.013, 0.013, 0.013), Color3.fromRGB(190, 26, 34), "Neon", { CastShadow = false })
-- a dried rose on the left lapel
local ROSE, ROSE2 = Color3.fromRGB(122, 22, 30), Color3.fromRGB(88, 14, 22)
local lapel = CF(-0.165, 2.6, -0.247) * ANG(0.2, 0.35, 0)
local rose = seed("RoseCup", V(0.034, 0.034, 0.034), ROSE2, "Fabric", lapel)
egg(rose, "Rose", relOn(rose, lapel), V(0.062, 0.062, 0.045), ROSE2, "Fabric")
for i = 0, 4 do
	local a = i * math.pi * 2 / 5
	egg(rose, "RosePetal", relOn(rose, lapel * CF(math.cos(a) * 0.021, math.sin(a) * 0.021, -0.006) * ANG(math.sin(a) * 0.5, -math.cos(a) * 0.5, a)), V(0.03, 0.042, 0.03), i % 2 == 0 and ROSE or ROSE2, "Fabric")
end
egg(rose, "RoseHeart", relOn(rose, lapel * CF(0, 0, -0.018)), V(0.026, 0.026, 0.022), ROSE, "Fabric")
egg(rose, "RoseLeaf", relOn(rose, lapel * CF(0.026, -0.04, 0.004) * ANG(0, 0, 0.6)), V(0.024, 0.052, 0.01), Color3.fromRGB(46, 58, 38), "Fabric")
egg(rose, "RoseLeaf", relOn(rose, lapel * CF(-0.022, -0.042, 0.004) * ANG(0, 0, -0.5)), V(0.022, 0.05, 0.01), Color3.fromRGB(52, 62, 40), "Fabric")

-- the waistcoat: brass buttons, and a watch chain looped across to the pocket under his coat
local waist = nil
for i = 0, 4 do
	local y = 2.336 - i * 0.106
	local b = seed("Button", V(0.026, 0.026, 0.026), GOLD, "Metal", CF(-0.003, y, -0.276 - i * 0.003))
	if i == 1 then
		waist = b
	end
end
local last = nil
for i = 0, 9 do
	local k = i / 9
	-- (a hanging curve from the second button to the pocket on his right)
	local q = V(0.112 * k, 2.23 - 0.075 * math.sin(math.pi * k) + 0.02 * k, -0.288 - 0.012 * math.sin(math.pi * k) - 0.02 * k)
	if last then
		piece(waist, "WatchChain", "Cylinder", relOn(waist, along((last + q) / 2, q - last)), V((q - last).Magnitude + 0.003, 0.0095, 0.0095), GOLD, "Metal", { CastShadow = false })
	end
	last = q
end
-- the lantern: brass, four panes, a candle
local BRASS = Color3.fromRGB(150, 112, 52)
local DARKBRASS = Color3.fromRGB(84, 62, 32)
local lantern = Instance.new("Part")
lantern.Name = "Lantern"
lantern.Shape = Enum.PartType.Cylinder
lantern.Size = V(0.022, 0.2, 0.2)
lantern.Color = DARKBRASS
lantern.Material = Enum.Material.Metal
-- (the root is the lantern's base plate; the ring is LTOP above it, in his palm)
local LTOP = 0.52
local palm = V(1.17, 1.795, 0.11)
group(lantern, "Lantern", HAND, CF(palm - V(0, LTOP, 0)) * ANG(0, 0, math.pi / 2), true)
lantern:SetAttribute("Drop", LTOP / 0.2)
local up = ANG(0, 0, -math.pi / 2) -- (from the plate's cylinder axis back to upright)
local function L(x, y, z)
	return up * CF(x, y, z)
end
local cyl = ANG(0, 0, math.pi / 2)
piece(lantern, "LFoot", "Cylinder", L(0, -0.016, 0) * cyl, V(0.02, 0.15, 0.15), DARKBRASS, "Metal")
for i = 0, 3 do
	local a = i * math.pi / 2 + math.pi / 4
	piece(lantern, "LPost", "Cylinder", L(math.cos(a) * 0.082, 0.13, math.sin(a) * 0.082) * cyl, V(0.25, 0.014, 0.014), BRASS, "Metal")
	piece(lantern, "LPane", "Block", up * ANG(0, i * math.pi / 2, 0) * CF(0, 0.13, 0.059), V(0.104, 0.23, 0.003), Color3.fromRGB(255, 214, 150), "Glass", { Transparency = 0.72, CastShadow = false })
end
piece(lantern, "LCap1", "Cylinder", L(0, 0.262, 0) * cyl, V(0.022, 0.214, 0.214), DARKBRASS, "Metal")
piece(lantern, "LCap2", "Cylinder", L(0, 0.285, 0) * cyl, V(0.032, 0.15, 0.15), BRASS, "Metal")
piece(lantern, "LCap3", "Cylinder", L(0, 0.312, 0) * cyl, V(0.03, 0.09, 0.09), DARKBRASS, "Metal")
piece(lantern, "LKnob", "Ball", L(0, 0.338, 0), V(0.045, 0.045, 0.045), BRASS, "Metal")
-- (the bail: an arc from side to side, up to his fingers)
local prev
for i = 0, 8 do
	local a = math.pi * i / 8
	local q = V(math.cos(a) * 0.1, 0.27 + math.sin(a) * (LTOP - 0.27), 0)
	if prev then
		piece(lantern, "LBail", "Cylinder", up * along((prev + q) / 2, q - prev), V((q - prev).Magnitude + 0.004, 0.011, 0.011), BRASS, "Metal")
	end
	prev = q
end
piece(lantern, "LCandle", "Cylinder", L(0, 0.065, 0) * cyl, V(0.11, 0.05, 0.05), Color3.fromRGB(232, 220, 190), "SmoothPlastic", { CastShadow = false })
local flame = egg(lantern, "LFlame", L(0, 0.15, 0), V(0.03, 0.066, 0.03), Color3.fromRGB(255, 186, 92), "Neon")
flame.CastShadow = false

model.PrimaryPart = body
fs.writeFile(process.args[4], roblox.serializeModel({ model }))
local np = 0
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") then
		np += 1
	end
end
print(string.format("make_lodger: %d parts, body %.2f x %.2f x %.2f", np, body.Size.X, body.Size.Y, body.Size.Z))
