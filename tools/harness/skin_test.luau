-- skin_test (v112; v174: the Lodger, 4 skinned pieces on a 58-bone biped and his rigid props): the skinned creature. The asset
-- (assets/Creature.rbxm) has its pieces, their colour maps, its bones and its props; SkinPose finds every joint and finger on it;
-- every gait (and the duck, the look, the scream, and a blend between any two gaits) gives a finite transform for every bone;
-- walking, his feet stay on the floor; he runs upright, his head never dropping; the head rides the head bone, the lantern hangs
-- straight under his hand; the scream opens the maw. The game's scale matches the server's.
local H = require("./env")
local R = H.roblox
local fs = require("@lune/fs")

local ok, err = pcall(function()
	local Skin = H.load("RS/Shared/SkinPose")
	local Rig = H.load("Server/Intruder/Rig")
	assert(Skin.Scale == Rig.SkinScale, "the client's scale is the server's")
	local model = R.deserializeModel(fs.readFile("../../assets/Creature.rbxm"))[1]
	local body = model:FindFirstChild("Body")
	assert(body and body.ClassName == "MeshPart", "the body is a MeshPart (the bones' holder)")
	local pieces = 0
	for _, p in model:GetChildren() do
		if p.ClassName == "MeshPart" and p:GetAttribute("SkinPiece") then
			pieces += 1
			-- (v157: the texture on the MeshPart itself: a SurfaceAppearance made outside Studio drew nothing in the live game)
			assert(not p:FindFirstChildOfClass("SurfaceAppearance"), p.Name .. ": no SurfaceAppearance")
			if p.Name == "Coat" or p.Name == "Suit" then
				assert(tostring(p.TextureContent):find("%d%d%d%d%d%d"), p.Name .. ": its colour map: " .. tostring(p.TextureContent))
			end
			local weld = p:FindFirstChildOfClass("Weld")
			assert(weld and weld.Part0 == body, p.Name .. ": welded to the body")
		end
	end
	assert(pieces == 4, "4 pieces: " .. pieces)
	-- (v177: his hat sat in his face in the live game: WeldConstraints saved outside Studio carry no offset, so every piece snapped onto
	-- what it was welded to) every joint is a Weld whose own offset says exactly where the piece is
	local welds = 0
	for _, d in model:GetDescendants() do
		assert(d.ClassName ~= "WeldConstraint", "no WeldConstraint: " .. d.Parent.Name)
		if d.ClassName == "Weld" then
			welds += 1
			local at = d.Part0.CFrame * d.C0 * d.C1:Inverse()
			assert((at.Position - d.Part1.CFrame.Position).Magnitude < 0.01, ("%s would jump %.2f studs"):format(d.Part1.Name, (at.Position - d.Part1.CFrame.Position).Magnitude))
			assert(at.LookVector:Dot(d.Part1.CFrame.LookVector) > 0.999 and at.UpVector:Dot(d.Part1.CFrame.UpVector) > 0.999, d.Part1.Name .. " would turn")
		end
	end
	assert(welds > 100, "every piece of him is welded: " .. welds)
	assert(not Rig.Masked, "no old mask")
	local bones = {}
	for _, d in body:GetDescendants() do
		if d.ClassName == "Bone" then bones[d.Name] = d end
	end
	local n = 0
	for _ in bones do n += 1 end
	assert(n == 60, "58 bones and his two eyes: " .. n)
	local standing = Skin.restIn(bones[Skin.Joints.LFoot]).Position.Y
	Skin.stretch(body)
	assert(math.abs(Skin.restIn(bones[Skin.Joints.LFoot]).Position.Y - standing) < 1e-3, "drawn out, his soles stay where they were")
	local rig = Skin.rig(body)
	Skin.bindProps(rig, model)
	assert(#rig.Props >= 6, "the head, the maw, the collar, the lantern, the ribbon and the shirt front: " .. #rig.Props)
	local fingers = 0
	for _, list in rig.Fingers do fingers += #list end
	assert(fingers >= 28, "the fingers: " .. fingers)

	-- every bone's world frame (in the mesh's own units) for a pose
	local function world(pose)
		local tr = {}
		-- (by name: lune hands out a new userdata for the same instance on every lookup)
		for b, cf in Skin.transforms(rig, pose) do tr[b.Name] = cf end
		local out = {}
		local function walk(b, parentCf)
			local cf = parentCf * b.CFrame * (tr[b.Name] or R.CFrame.identity)
			out[b.Name] = cf
			for _, c in b:GetChildren() do
				if c.ClassName == "Bone" then walk(c, cf) end
			end
		end
		for _, c in body:GetChildren() do
			if c.ClassName == "Bone" then walk(c, R.CFrame.identity) end
		end
		return out, tr
	end
	local function finite(cf)
		for _, v in { cf:GetComponents() } do
			if v ~= v or v == math.huge or v == -math.huge then return false end
		end
		return true
	end
	local rest = world({})
	local J = Skin.Joints
	local U = Skin.Units -- (the gaits' measures were in the first mesh's units)
	local top = 0
	for _, e in rig.Props do
		if e.Name == "Head" then top = (e.C0.Position.Y + e.Part.Size.Y / 2 + body.Size.Y / 2) * Skin.Scale end
	end
	print(string.format("the top of his head: %.2f studs", top))
	assert(top > 9 and top < 9.8, "about nine and a half feet of him under the hat")
	local standHead = rest[J.Head].Position.Y
	-- (v156) at rest the biped's A-pose is turned into the old body's: arms hanging ~25 degrees out, not ~50
	for _, sd in { "L", "R" } do
		local a, f = rest[J[sd .. "Arm"]].Position, rest[J[sd .. "Fore"]].Position
		local d = (f - a).Unit
		local off = math.deg(math.acos(math.clamp(-d.Y, -1, 1)))
		print(string.format("rest: %s upper arm %.0f degrees from hanging straight down", sd, off))
		assert(off > 15 and off < 38, sd .. " arm in the old rest pose")
	end
	local gaits = { "Idle", "Stare", "Walk", "Search", "Chase", "Reach", "Stunned", "Peek", "Leap", "Sit", "Piano", "Bow" }
	local samples = {}
	for _, g in gaits do
		samples[g] = {}
		for i = 0, 11 do
			local opts = { Look = { 0.6, -0.2 }, Duck = (i % 3) * 0.5, Scream = (i % 4 == 3) and 1 or 0 }
			local P = Skin.sample(g, i * math.pi / 6, i * 0.37, 3, opts)
			table.insert(samples[g], P)
			local _, tr = world(Skin.toPose(P, 1))
			local count = 0
			for _, cf in tr do
				assert(finite(cf), g .. ": a finite transform")
				count += 1
			end
			assert(count >= 40, g .. ": drives the skeleton (" .. count .. " bones)")
		end
	end
	for _, a in gaits do
		for _, b in gaits do
			local P = Skin.blend(samples[a][2], samples[b][5], 0.4)
			for _, cf in Skin.transforms(rig, Skin.toPose(P, 1)) do
				assert(finite(cf), a .. " -> " .. b .. ": blends")
			end
		end
	end
	-- walking: the lower foot on the floor all the way through the stride
	-- (the floor: where the mesh's ankles and toes stand in its own rest pose, which the feet are planted to)
	local floor = rig.Plant.Foot
	local toeFloor = rig.Plant.Toe
	local lo, hi = math.huge, -math.huge
	local tlo, thi = math.huge, -math.huge
	for i = 0, 23 do
		local w = world(Skin.get("Walk", i * math.pi / 12, i * 0.1, 1))
		local y = math.min(w[J.LFoot].Position.Y, w[J.RFoot].Position.Y)
		lo, hi = math.min(lo, y), math.max(hi, y)
		local ty = math.min(w[J.LToe].Position.Y, w[J.RToe].Position.Y)
		tlo, thi = math.min(tlo, ty), math.max(thi, ty)
	end
	print(string.format("walk: lower toe %.2f..%.2f (standing %.2f)", tlo, thi, toeFloor))
	print(string.format("walk: lower ankle %.2f..%.2f (standing %.2f)", lo, hi, floor))
	assert(tlo > toeFloor - 0.45 * U and lo > floor - 0.45 * U and hi < floor + 0.6 * U, "walking, his feet stay on the floor")
	-- running: upright, his head level, never on all fours
	local lowest, hiY = math.huge, -math.huge
	for i = 0, 11 do
		local w = world(Skin.get("Chase", i * math.pi / 6, i * 0.1, 1))
		lowest, hiY = math.min(lowest, w[J.Head].Position.Y), math.max(hiY, w[J.Head].Position.Y)
	end
	print(string.format("chase: head %.2f..%.2f (standing %.2f)", lowest, hiY, standHead))
	assert(lowest > standHead - 3 * U and hiY - lowest < 1.6 * U, "he runs upright, the face level")
	-- the props: in every gait the head sits on the head bone and the lantern hangs straight under his hand
	for _, g in gaits do
		for i = 0, 3 do
			local pose = Skin.toPose(Skin.sample(g, i * 1.5, i * 0.7, 2, {}), 1)
			local w = world(pose)
			for e, cf in Skin.propFrames(rig, Skin.transforms(rig, pose), pose) do
				assert(finite(cf), g .. ": " .. e.Name)
				if e.Name == "Head" then
					assert((cf.Position - w[J.Head].Position).Magnitude < 0.35, g .. ": the head on its bone")
				elseif e.Name == "Lantern" then
					local hand = w[J.RHand].Position
					assert(hand.Y - cf.Position.Y > 0.25, g .. ": the lantern hangs below his hand")
					assert((hand - cf.Position).Magnitude < 1.1, g .. ": within reach of it")
				end
			end
		end
	end
	-- the scream: the maw opens down his face
	local shut, open = Skin.maw(0), Skin.maw(1)
	assert(shut.Y == 1 and open.Y > 8, "the scream opens the maw")
	assert(Skin.toPose(Skin.sample("Idle", 0, 0, 1, { Scream = 1 }), 1).Maw == 1, "and the pose says so")
end)
if ok then
	print("skin_test: all checks passed")
else
	print("skin_test: FAILED " .. tostring(err))
end
