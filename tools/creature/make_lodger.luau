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
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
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
collar.Size = V(0.1, 0.205, 0.205)
collar.Color = WHITE
collar.Material = Enum.Material.SmoothPlastic
group(collar, "Collar", "ValveBiped.Bip01_Neck1_3", CF(0, 2.985, 0.075) * ANG(-0.22, 0, math.pi / 2))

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
