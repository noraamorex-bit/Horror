--[[
	SkinPose — how he moves (v112): procedural animation for the skinned creature
	(ReplicatedStorage.Assets.Creature: one MeshPart with a Rigify skeleton). The client drives the
	bones every frame (client/Controllers/Creature); tools/creature/pose_dump.luau runs this same
	module offline to render previews.

		local rig = SkinPose.rig(bodyMeshPart)
		local pose = SkinPose.get(gait, phase, t, seed, opts)   -- { [joint]: CFrame (rotation), Root = CFrame? }
		for bone, transform in SkinPose.transforms(rig, pose) do bone.Transform = transform end

	Joint rotations are written in the creature's own axes, whatever way each bone happens to point:
	X to his right, Y up, -Z forward. A limb hanging down swings forward with +X; the spine leans
	forward with -X; a positive Y turn looks to his left; a positive Z roll tips to his left. Each
	rotation turns the bone (and everything below it) about its own pivot, on top of its parent's.
	Fingers curl about their own bend axes instead (opts / pose.Curl).

	(v174, the owner: "my games monster is just a typical zombie I want some sophistication") the Lodger: a very tall gentleman in a
	mourning coat with a porcelain face mended in gold, a low top hat and a candle lantern (assets/Creature.rbxm from
	tools/creature/make_lodger.luau): 4 skinned pieces on a 58-bone biped, and rigid props (the head and hat, the collar, the
	lantern, the maw) that ride its bones: SkinPose.bindProps / propFrames. The body rests in an A-pose: each limb gets a rest
	correction (K) into the pose the gaits were written from, and the gaits' body offsets (in the first body's units) grow by Units.
	He doesn't lurch or crawl: he walks like a man crossing a ballroom, and he runs upright.
]]

local SkinPose = {}

SkinPose.Scale = 2.52 -- (the body's scale in the game: Rig.SkinScale; v174: ~3.9 units to the top of his hat once drawn out, ~9.8 studs)
-- (v156) the gaits' body offsets were written in the first mesh's units (13.66 tall): this mesh's units per old unit
SkinPose.Units = 3.9 / 13.66

local A = CFrame.fromEulerAnglesYXZ
local sin, cos, abs, max, min, floor = math.sin, math.cos, math.abs, math.max, math.min, math.floor
local PI = math.pi

-- the skeleton's bones (names as the asset has them)
local JOINTS = {
	Hips = "ValveBiped.Bip01_Pelvis_78",
	Spine = "ValveBiped.Bip01_Spine_67",
	Spine2 = "ValveBiped.Bip01_Spine1_66",
	Chest = "ValveBiped.Bip01_Spine4_64",
	Neck = "ValveBiped.Bip01_Neck1_3",
	Head = "ValveBiped.Bip01_Head1_2",
	LClav = "ValveBiped.Bip01_L_Clavicle_57",
	RClav = "ValveBiped.Bip01_R_Clavicle_31",
	LArm = "ValveBiped.Bip01_L_UpperArm_56",
	RArm = "ValveBiped.Bip01_R_UpperArm_30",
	LFore = "ValveBiped.Bip01_L_Forearm_55",
	RFore = "ValveBiped.Bip01_R_Forearm_29",
	LHand = "ValveBiped.Bip01_L_Hand_52",
	RHand = "ValveBiped.Bip01_R_Hand_24",
	LThigh = "ValveBiped.Bip01_L_Thigh_77",
	RThigh = "ValveBiped.Bip01_R_Thigh_72",
	LShin = "ValveBiped.Bip01_L_Calf_76",
	RShin = "ValveBiped.Bip01_R_Calf_71",
	LFoot = "ValveBiped.Bip01_L_Foot_75",
	RFoot = "ValveBiped.Bip01_R_Foot_70",
	LToe = "ValveBiped.Bip01_L_Toe0_74",
	RToe = "ValveBiped.Bip01_R_Toe0_69",
}
-- (v156) joints the old body had and this one doesn't: their rotation goes onto the joint above (Neck2 sat on Neck)
local MERGE = { Neck2 = "Neck" }
-- (v156) the old body's rest pose: each limb's direction to the next joint, in the creature's axes (X right, Y up, -Z forward).
-- The biped stands in an A-pose (arms ~50 degrees out, the old body's hung ~25): K turns it into this before a gait applies
local REST_DIR = {
	LClav = Vector3.new(-0.88, -0.16, 0.44),
	LArm = Vector3.new(-0.43, -0.88, 0.19),
	LFore = Vector3.new(-0.33, -0.90, -0.28),
	LThigh = Vector3.new(-0.00, -0.99, 0.11),
	LShin = Vector3.new(-0.09, -0.99, 0.05),
	-- (no foot: the two skeletons put the toe bone in different places; the biped's feet stay flat as they stand)
}
local CHILD = { Clav = "Arm", Arm = "Fore", Fore = "Hand", Thigh = "Shin", Shin = "Foot", Foot = "Toe" }
local PARENT = { Clav = "Chest", Arm = "Clav", Fore = "Arm", Hand = "Fore", Thigh = "Hips", Shin = "Thigh", Foot = "Shin", Toe = "Foot" }
SkinPose.MinJoints = 20 -- (the client waits for a whole skeleton: v133)
SkinPose.CurlSign = -1
-- (v174) his eyes: two bones make_lodger puts far inside the porcelain (the jumpscare's camera, the face light, the eyeshine)
SkinPose.Eyes = { "EyeL", "EyeR" }
SkinPose.Joints = JOINTS


export type Rig = {
	Joints: { [string]: { Bone: Instance, Rot: CFrame, Inv: CFrame, Local: CFrame, K: CFrame?, KpInv: CFrame? } },
	Plant: { Base: CFrame, Foot: number, Toe: number }?,
	Fingers: { L: { { Bone: Instance, K: number, Thumb: boolean } }, R: { { Bone: Instance, K: number, Thumb: boolean } } },
}

local function rotOnly(c: CFrame): CFrame
	return c - c.Position
end

-- the bones of a skinned MeshPart, with each one's rest orientation relative to the part
function SkinPose.rig(body: Instance): Rig
	local byName = {}
	for _, d in body:GetDescendants() do
		if d:IsA("Bone") then
			byName[d.Name] = d
		end
	end
	local restWorld = {}
	local function rest(b: any): CFrame
		local cached = restWorld[b]
		if cached then
			return cached
		end
		local p = b.Parent
		local w = ((p and p:IsA("Bone")) and rest(p) or CFrame.identity) * b.CFrame
		restWorld[b] = w
		return w
	end
	local rig = { Joints = {}, Fingers = { L = {}, R = {} } }
	for joint, name in JOINTS do
		local b = byName[name]
		if b then
			local r = rotOnly(rest(b))
			rig.Joints[joint] = { Bone = b, Rot = r, Inv = r:Inverse(), Local = (b :: any).CFrame }
		end
	end
	-- (for keeping his feet on the floor: where the ankles and toes sit at rest)
	local hips, foot, toe = byName[JOINTS.Hips], byName[JOINTS.LFoot], byName[JOINTS.LToe]
	if hips and foot and toe and rig.Joints.LThigh and rig.Joints.RThigh and rig.Joints.LShin and rig.Joints.RShin then
		local p = hips.Parent
		rig.Plant = {
			Base = (p and p:IsA("Bone")) and rest(p) or CFrame.identity,
			Foot = rest(foot).Position.Y,
			Toe = rest(toe).Position.Y,
		}
	end
	-- (v156) the rest corrections, shoulder to fingertip and hip to toe: K at each joint turns its rest direction (after the joints
	-- above have been corrected) into the old body's
	local function align(a: Vector3, b: Vector3): CFrame
		local axis = a:Cross(b)
		local d = math.clamp(a:Dot(b), -1, 1)
		if axis.Magnitude < 1e-5 then
			return CFrame.identity
		end
		return CFrame.fromAxisAngle(axis.Unit, math.acos(d))
	end
	for _, side in { "L", "R" } do
		local K: { [string]: CFrame } = {}
		for _, part in { "Clav", "Arm", "Fore", "Hand", "Thigh", "Shin", "Foot", "Toe" } do
			local j = rig.Joints[side .. part]
			local pName = PARENT[part]
			local Kp = (pName == "Chest" or pName == "Hips") and CFrame.identity or (K[pName] or CFrame.identity)
			local Kj = Kp
			local want = REST_DIR["L" .. part]
			local child = CHILD[part] and rig.Joints[side .. CHILD[part]]
			if j and want and child then
				local here = rest(j.Bone).Position
				local dNew = (rest(child.Bone).Position - here).Unit
				if side == "R" then
					want = Vector3.new(-want.X, want.Y, want.Z)
				end
				Kj = align(Kp:VectorToWorldSpace(dNew), want.Unit) * Kp
			end
			K[part] = Kj
			if j then
				j.K = Kj
				j.KpInv = Kp:Inverse()
			end
		end
	end
	-- fingers (the biped's Finger<finger><knuckle>: "Finger2" the base, "Finger21", "Finger22"; finger 0 the thumb)
	for name, b in byName do
		local side, f, k = string.match(name, "_([LR])_Finger(%d)(%d?)_%d+$")
		if side and f and k then
			table.insert(rig.Fingers[side], { Bone = b, K = (tonumber(k) or 0) + 1, Thumb = f == "0" })
		end
	end
	return rig :: any
end

-- (v147) drawn out longer than a man (each bone's offset from its parent grown, so the skinned mesh stretches between the joints): the
-- shins and thighs, the arms, the fingers, a little in the neck. Once per body (the server, before it replicates; Prank's copy;
-- the reel tools). (v174) His body is lifted by what the legs gained, so the soles stay where they were, and the props move
-- with the bones they ride.
SkinPose.Stretch = { LShin = 1.14, RShin = 1.14, LFoot = 1.16, RFoot = 1.16, LFore = 1.12, RFore = 1.1, LHand = 1.16, RHand = 1.1, Head = 1.25 }
SkinPose.FingerStretch = 1.45
SkinPose.ThumbStretch = 1.2
local function restIn(b: any): CFrame
	local cf = CFrame.identity
	while b and b:IsA("Bone") do
		cf = b.CFrame * cf
		b = b.Parent
	end
	return cf
end
SkinPose.restIn = restIn -- (a bone's rest frame in the body's space)
function SkinPose.stretch(body: Instance)
	if body:GetAttribute("Stretched") then
		return
	end
	body:SetAttribute("Stretched", true)
	local byName = {}
	for _, d in body:GetDescendants() do
		if d:IsA("Bone") then
			byName[d.Name] = d
		end
	end
	local props = {}
	local holder: any = body.Parent
	for _, p in (holder and holder:GetChildren() or {}) :: { any } do
		local bone = p:GetAttribute("Bone")
		local motor = p:FindFirstChildOfClass("Motor6D")
		if type(bone) == "string" and byName[bone] and motor then
			table.insert(props, { Motor = motor, Bone = byName[bone], Rel = restIn(byName[bone]):Inverse() * (motor :: any).C0 })
		end
	end
	local footBone = byName[JOINTS.LFoot]
	local footWas = footBone and restIn(footBone).Position.Y or 0
	local function grow(b: any, k: number)
		local c = b.CFrame
		b.CFrame = (c - c.Position) + c.Position * k
	end
	for joint, k in SkinPose.Stretch do
		local b = byName[JOINTS[joint]]
		if b then
			grow(b, k)
		end
	end
	for name, b in byName do
		local side, f, k = string.match(name, "_([LR])_Finger(%d)(%d?)_%d+$")
		-- (from the second knuckle on: the palm keeps its size, the fingers grow)
		if side and k and k ~= "" then
			grow(b, f == "0" and SkinPose.ThumbStretch or SkinPose.FingerStretch)
		end
	end
	if footBone then
		local lift = footWas - restIn(footBone).Position.Y
		for _, b in body:GetChildren() do
			if b:IsA("Bone") then
				(b :: any).CFrame = CFrame.new(0, lift, 0) * (b :: any).CFrame
			end
		end
	end
	for _, p in props do
		local cf = restIn(p.Bone) * p.Rel
		local part = p.Motor.Parent
		p.Motor.C0 = cf
		-- (for copies whose joints are taken out: Prank's)
		part:SetAttribute("PropC0", cf)
		part:SetAttribute("PropSize", part.Size)
	end
end

-- (v174) the rigid props: { Part, Chain (the bones down to its own), Rel (its frame on the bone), C0 (its rest frame in the body's space), Hang, Kids }. Call it on
-- the model after ScaleTo and stretch. Where a prop has no motor (a copy with its joints taken out) its C0 is read from the
-- attribute freezeProps left.
function SkinPose.bindProps(rig: any, model: Instance): { any }
	local list = {}
	local chains: { [string]: any } = {}
	local body = model:FindFirstChild("Body")
	for _, p in model:GetChildren() do
		local bone = p:GetAttribute("Bone")
		if type(bone) == "string" and body then
			local b = body:FindFirstChild(bone, true)
			local motor: any = p:FindFirstChildOfClass("Motor6D")
			local c0 = motor and motor.C0 or p:GetAttribute("PropC0")
			if b and c0 then
				-- the way down to its bone: each bone's rest, and the one transforms() keys its Transform by
				local function chainTo(of: any): any
					if chains[of.Name] then
						return chains[of.Name]
					end
					local chain, x = {}, of
					while x and x:IsA("Bone") do
						local key = nil
						for _, j in rig.Joints do
							if j.Bone.Name == x.Name then
								key = j.Bone
							end
						end
						table.insert(chain, 1, { Local = x.CFrame, Key = key })
						x = x.Parent
					end
					chains[of.Name] = chain
					return chain
				end
				-- (v177) lying on cloth that bends between two bones: "Bone=weight;Bone=weight", the cloth's own skin weights
				local blend, sum = nil, 0
				for name, w in string.gmatch(p:GetAttribute("Blend") or "", "([^=;]+)=([%d%.]+)") do
					local o = body:FindFirstChild(name, true)
					if o then
						blend = blend or {}
						sum += tonumber(w) :: number
						table.insert(blend :: any, { Chain = chainTo(o), Rel = restIn(o):Inverse() * c0, K = (tonumber(w) :: number) / sum })
					end
				end
				-- (no motor: whatever is welded to it is moved by hand, too)
				local kids = {}
				if not motor then
					for _, k in model:GetChildren() do
						if k:GetAttribute("PropPart") == p:GetAttribute("Prop") then
							table.insert(kids, { Part = k, Rel = (p :: any).CFrame:ToObjectSpace((k :: any).CFrame) })
						end
					end
				end
				local e = { Part = p, Kids = kids, Size = p:GetAttribute("PropSize") or (p :: any).Size, Name = p:GetAttribute("Prop"), Chain = chainTo(b), Blend = blend, Motor = motor, C0 = c0, Rel = restIn(b):Inverse() * c0,
					Hang = p:GetAttribute("Hang") and (p:GetAttribute("Drop") or 0) * (p :: any).Size.Y or nil }
				table.insert(list, e)
			end
		end
	end
	rig.Props = list
	return list
end

-- where each prop sits in the body's space for a pose (tr: transforms()' result)
function SkinPose.propFrames(rig: any, tr: { [any]: CFrame }, pose: { [string]: any }): { [any]: CFrame }
	local out = {}
	local frames: { [any]: CFrame } = {}
	local function boneAt(chain: any): CFrame
		local bf = frames[chain]
		if not bf then
			bf = CFrame.identity
			for _, c in chain do
				bf = bf * c.Local
				if c.Key and tr[c.Key] then
					bf = bf * tr[c.Key]
				end
			end
			frames[chain] = bf
		end
		return bf
	end
	for _, e in rig.Props or {} do
		local bf = boneAt(e.Chain)
		if e.Blend then
			local cf = nil
			for _, o in e.Blend do
				local at = boneAt(o.Chain) * o.Rel
				cf = cf and cf:Lerp(at, o.K) or at
			end
			out[e] = cf
		elseif e.Hang then
			-- the lantern hangs from his fingers, swinging a little whatever the hand does
			local grip = (bf * e.Rel * (e.C0 - e.C0.Position):Inverse() * CFrame.new(0, e.Hang, 0)).Position
			local t, sw = pose.T or 0, pose.Swing or 0.05
			-- (v177: the ribbon ends at his nape are silk: they stream out behind him in a run and barely stir otherwise)
			local silk = e.Name == "Ribbon"
			if silk then
				t = t * 1.9 + 2
			end
			local swing = silk and A((pose.SwingX or 0) * 2.3 - 0.06 + sw * 1.4 * sin(t * 2.6), 0, sw * 1.5 * sin(t * 1.9 + 1)) or A(sw * sin(t * 2.6) + (pose.SwingX or 0), 0.12 * sin(t * 0.7), sw * 0.8 * sin(t * 1.9 + 1))
			out[e] = CFrame.new(grip) * swing * CFrame.new(0, -e.Hang, 0) * (e.C0 - e.C0.Position)
		else
			out[e] = bf * e.Rel
		end
	end
	return out
end

-- the props put where a pose has them. Joined ones through their motors ({ [Motor6D]: Transform }, for the client to write again
-- before each render); loose ones moved outright
function SkinPose.placeProps(rig: any, tr: { [any]: CFrame }, pose: { [string]: any }): { [any]: CFrame }
	local motors = {}
	local body = rig.Body
	for e, cf in SkinPose.propFrames(rig, tr, pose) do
		if e.Name == "Maw" then
			local size, down = SkinPose.maw(pose.Maw or 0)
			local want = e.Size * size
			if (e.Part.Size - want).Magnitude > 1e-3 then
				e.Part.Size = want
			end
			cf = cf * CFrame.new(0, down * e.Size.Y, 0)
		end
		if e.Motor then
			local x = e.C0:Inverse() * cf
			e.Motor.Transform = x
			motors[e.Motor] = x
		elseif body then
			local at = body.CFrame * cf
			e.Part.CFrame = at
			for _, k in e.Kids do
				k.Part.CFrame = at * k.Rel
			end
		end
	end
	return motors
end

-- the maw's size for a scream of 0..1, as a multiple of its size at rest, and how far down his face it slides (in rest heights)
function SkinPose.maw(open: number): (Vector3, number)
	local k = max(0, min(1, open))
	return Vector3.new(1 + 0.12 * k, 1 + 10.6 * k, 1 + 1.08 * k), -2.45 * k
end

-- pose -> { [Bone]: Transform }
function SkinPose.transforms(rig: Rig, pose: { [string]: any }): { [Instance]: CFrame }
	local out = {}
	-- (v156) joints this body doesn't have: onto the joint above
	for from, to in MERGE do
		if pose[from] and not rig.Joints[from] then
			pose[to] = (pose[to] or CFrame.identity) * pose[from]
			pose[from] = nil
		end
	end
	for joint, j in rig.Joints do
		local r = pose[joint]
		-- (v156) the rest corrections: K_parent^-1 * gait * K_joint
		if j.K then
			r = j.KpInv * (r or CFrame.identity) * j.K
		end
		local move = joint == "Hips" and pose.Root or nil
		if r or move then
			local t = j.Inv * (r or CFrame.identity) * j.Rot
			if move then
				t = CFrame.new(j.Inv:VectorToWorldSpace(move)) * t
			end
			out[j.Bone] = t
		else
			out[j.Bone] = CFrame.identity
		end
	end
	-- feet on the floor: the whole body lifted or lowered so the lower ankle (or toe) is where it
	-- is standing at rest, whatever the legs are doing (pose.Plant: 0..1, how much)
	local plant = pose.Plant or 0
	if plant > 0 and rig.Plant and rig.Joints.Hips and out[rig.Joints.Hips.Bone] then
		local pl = rig.Plant
		local hips = rig.Joints.Hips
		local base = pl.Base * hips.Local
		local hw = base * out[hips.Bone]
		local err = math.huge
		for _, sd in { "L", "R" } do
			local th, sh, ft, to = rig.Joints[sd .. "Thigh"], rig.Joints[sd .. "Shin"], rig.Joints[sd .. "Foot"], rig.Joints[sd .. "Toe"]
			-- (v152: a body whose leg bones haven't all arrived: one device logged this 16,104 times. Skip that leg)
			if not (th and sh and ft and out[th.Bone] and out[sh.Bone]) then
				continue
			end
			local a = hw * th.Local * out[th.Bone] * sh.Local * out[sh.Bone] * ft.Local
			err = min(err, a.Position.Y - pl.Foot)
			if to then
				err = min(err, (a * out[ft.Bone] * to.Local).Position.Y - pl.Toe)
			end
		end
		if err < math.huge then
			out[hips.Bone] = base:Inverse() * CFrame.new(0, -err * plant, 0) * hw
		end
	end
	-- fingers: each knuckle bends about its own X (the curl), spreading a little with the base ones
	local curl = pose.Curl or { L = 0.35, R = 0.35 }
	local t, tw = pose.T or 0, pose.Twitch or 0
	for side, list in rig.Fingers do
		local c = curl[side] or 0.35
		for i, f in list do
			-- (each finger a little on its own, twitching when he's agitated)
			local own = tw * 0.22 * sin(t * 6.3 + i * 1.7) * sin(t * 2.1 + i * 0.9)
			local amt = (f.Thumb and c * 0.5 or c) + own
			-- (the biped's knuckles bend about their own Z)
			out[f.Bone] = CFrame.Angles(0, 0, SkinPose.CurlSign * (f.Thumb and -1 or 1) * amt * (f.K == 1 and 0.7 or 1.0))
		end
	end
	return out
end

---------------------------------------------------------------------------
-- the gaits
--
-- A gait is sampled as plain numbers first (P[joint] = { x, y, z } angles, P.Root = { x, y, z }
-- offset in mesh units, P.CurlL / P.CurlR finger curl, P.Mouth 0..1 the chest splitting open),
-- so two gaits blend by simple interpolation (SkinPose.blend), then turned into CFrames.
---------------------------------------------------------------------------

local JOINT_LIST = { "Hips", "Spine", "Spine2", "Chest", "Neck", "Neck2", "Head", "LClav", "RClav", "LArm", "RArm", "LFore",
	"RFore", "LHand", "RHand", "LThigh", "RThigh", "LShin", "RShin", "LFoot", "RFoot", "LToe", "RToe" }

local function hash(n: number): number
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end

-- smooth organic drift in [-1, 1]
local function drift(t: number, s: number): number
	return sin(t * 0.73 + s * 3.1) * 0.5 + sin(t * 1.31 + s * 7.3) * 0.3 + sin(t * 2.17 + s * 1.9) * 0.2
end

-- now and then his head turns right round, holds, and comes back
local function owl(t: number, seed: number): number
	local every = 13
	local slot = floor(t / every)
	if hash(slot + seed * 5.7) < 0.55 then
		return 0
	end
	local dt = t - slot * every - hash(slot + 1.3 + seed) * 6
	if dt < 0 or dt > 3.4 then
		return 0
	end
	local k = dt < 0.5 and dt / 0.5 or (dt < 2.4 and 1 or 1 - (dt - 2.4))
	k = k * k * (3 - 2 * k)
	return k * ((hash(slot + 4.4 + seed) < 0.5) and -1 or 1)
end

local function set(P, joint: string, x: number, y: number?, z: number?)
	local v = P[joint]
	if v then
		v[1] += x
		v[2] += y or 0
		v[3] += z or 0
	else
		P[joint] = { x, y or 0, z or 0 }
	end
end

-- (v174) the bearing every gait starts from: upright and unhurried, a little bowed because the house is too small for him; the left
-- hand folded behind his back, the right holding the lantern out at his side
local function stance(P, bow: number)
	set(P, "Spine", -0.05 * bow)
	set(P, "Spine2", -0.07 * bow)
	set(P, "Chest", -0.08 * bow)
	set(P, "Neck", 0.06 * bow)
	set(P, "Head", 0.02 * bow)
	set(P, "LThigh", 0.02)
	set(P, "RThigh", -0.02)
	P.Root = { 0, 0, 0 }
	P.CurlL, P.CurlR = 0.35, 1.0
	P.Mouth = 0
end
-- the left arm folded behind his back
local function folded(P, k: number)
	set(P, "LClav", -0.12 * k)
	set(P, "LArm", -0.36 * k, 0, 0.12 * k)
	set(P, "LFore", -0.02 * k, 0, 1.3 * k)
	P.CurlL += 0.3 * k
end
-- hanging, a little out from the coat
local function hanging(P, side: string, k: number)
	local s = side == "L" and 1 or -1
	set(P, side .. "Arm", 0.06 * k, 0, 0.3 * s * k)
	set(P, side .. "Fore", 0.16 * k, 0, 0.18 * s * k)
end
-- the lantern arm: raised 0 (low at his side) .. 1 (held up and out before him)
local function lantern(P, up: number)
	set(P, "RArm", 0.22 + 0.62 * up, 0, -0.02 - 0.12 * up)
	set(P, "RFore", 0.75 + 0.5 * up, 0, -0.1)
	set(P, "RHand", 0.1)
	P.CurlR = 1.15
end

-- the life on top of everything: hardly any (that's what's wrong with him). A slow breath, and now and then the porcelain head
-- ticks a few degrees over, like clockwork, and stays there
local function tick(t: number, seed: number, every: number): number
	local slot = floor(t / every)
	local a, b = hash(slot + seed * 3.7) - 0.5, hash(slot + 1 + seed * 3.7) - 0.5
	local k = min(1, max(0, (t - slot * every - (every - 0.12)) / 0.12))
	return a + (b - a) * k
end
local function life(P, t: number, seed: number, amount: number)
	local breath = sin(t * 1.1 + seed)
	set(P, "Chest", -0.012 * breath)
	set(P, "LClav", 0, 0, 0.012 * breath)
	set(P, "RClav", 0, 0, -0.012 * breath)
	set(P, "Head", 0, 0.22 * tick(t, seed, 3.1) * amount, 0.34 * tick(t + 1.3, seed + 5, 4.3) * amount)
	P.Twitch = 0.25 * amount
end

function SkinPose.sample(gait: string, phase: number, t: number, seed: number?, opts: any?): { [string]: any }
	local sd = seed or 1
	local o = opts or {}
	local P: { [string]: any } = {}
	local s, c = sin(phase), cos(phase)
	if gait == "Chase" then
		-- (v174) he runs like a man late for something: upright, enormous even strides, the coat flying, the lantern thrown out
		-- to the side, his left arm already out for you with the long fingers open; the porcelain face never moves
		stance(P, 1)
		local function leg(side: string, ph: number)
			local ss, cc = sin(ph), cos(ph)
			local thigh = 0.22 + 0.78 * ss
			local knee = -0.25 - 1.15 * max(0, cc) ^ 1.2 - 0.15 * max(0, -ss)
			set(P, side .. "Thigh", thigh)
			set(P, side .. "Shin", knee)
			set(P, side .. "Foot", -(thigh + knee) * 0.55 - 0.35 * max(0, -ss))
			set(P, side .. "Toe", 0.4 * max(0, -ss))
		end
		leg("L", phase)
		leg("R", phase + PI)
		set(P, "Hips", -0.14, 0.16 * s, 0.05 * c)
		set(P, "Spine", -0.1, -0.08 * s)
		set(P, "Spine2", -0.08, -0.08 * s)
		set(P, "Chest", -0.06, -0.12 * s)
		-- (the face stays level, on you)
		set(P, "Neck", 0.2, 0.06 * s)
		set(P, "Head", 0.12, 0.06 * s, 0.1 + 0.04 * c)
		set(P, "LClav", 0.25, 0, 0)
		set(P, "LArm", 1.38 + 0.12 * c, 0, 0.12)
		set(P, "LFore", 0.12 + 0.1 * abs(s))
		set(P, "LHand", -0.25)
		P.CurlL = 0.12 + 0.12 * c
		set(P, "RArm", 0.35 - 0.3 * s, 0, 0.42)
		set(P, "RFore", 0.7 + 0.15 * s)
		P.CurlR = 1.15
		P.Root = { 0.05 * c, -0.35 + 0.35 * abs(c), 0 }
		P.Plant = 0.55
		P.Swing, P.SwingX = 0.16, -0.45
		P.Mouth = 0.1
		P.Twitch = 0.3
	elseif gait == "Walk" or gait == "Search" then
		local search = gait == "Search"
		stance(P, 1)
		-- (v174) a long, slow, level stride: heel, sole, toe; nothing above the hips moves but the lantern
		local function leg(side: string, ph: number)
			local ss, cc = sin(ph), cos(ph)
			local thigh = 0.05 + 0.4 * ss
			local knee = -0.06 - 0.62 * max(0, cc) ^ 1.5
			set(P, side .. "Thigh", thigh)
			set(P, side .. "Shin", knee)
			set(P, side .. "Foot", -(thigh + knee) * 0.85 + 0.12 * max(0, ss) - 0.22 * max(0, -ss))
			set(P, side .. "Toe", 0.3 * max(0, -ss))
		end
		leg("L", phase)
		leg("R", phase + PI)
		set(P, "Hips", 0, 0.09 * s, 0.025 * c)
		set(P, "Chest", 0, -0.09 * s, -0.02 * c)
		P.Root[2] -= 0.08 * abs(s)
		P.Swing, P.SwingX = 0.05, 0.12 * sin(phase * 2)
		if search then
			-- he lifts the lantern and turns the whole of himself after its light, bending to look into the low places
			local scan = sin(t * 0.5 + sd)
			local bend = max(0, sin(t * 0.31 + sd * 2)) ^ 2
			lantern(P, 0.75 + 0.15 * scan)
			set(P, "Spine", -0.18 * bend, 0.12 * scan)
			set(P, "Chest", -0.12 * bend, 0.2 * scan)
			set(P, "Neck", 0.05, 0.25 * scan, 0)
			set(P, "Head", -0.12 * bend, 0.4 * scan, 0.16 * scan)
			folded(P, 1 - 0.75 * bend)
			set(P, "LArm", 0.75 * bend, 0, 0.1 * bend)
			P.CurlL = 0.35
		else
			folded(P, 1)
			lantern(P, 0.28)
			set(P, "Head", 0, 0, 0.07)
		end
		life(P, t, sd, 0.8)
	elseif gait == "Reach" then
		-- the grab: he bows down over you, the free hand out, the long fingers opening and closing, the lantern lifted to see
		stance(P, 1)
		local pulse = 0.5 + 0.5 * sin(t * 2.4)
		set(P, "Hips", -0.1)
		set(P, "Spine", -0.16)
		set(P, "Spine2", -0.14)
		set(P, "Chest", -0.1, -0.15)
		set(P, "Neck", 0.12)
		set(P, "Head", 0.02, 0.08 * drift(t, sd), 0.24)
		set(P, "LClav", 0.25)
		set(P, "LArm", 1.4 + 0.1 * pulse, 0, 0.1)
		set(P, "LFore", 0.1)
		set(P, "LHand", -0.2)
		lantern(P, 1)
		P.CurlL = 0.05 + 0.55 * pulse
		P.Root[2] -= 0.1
		P.Mouth = 0.15
		life(P, t, sd, 0.4)
	elseif gait == "Stunned" then
		-- the taser: down on one knee, one hand on the floor, the head jarring round like a cracked mechanism
		stance(P, 1)
		local function jit(k: number): number
			return sin(t * 47 + k * 2.3) * 0.6 + sin(t * 71 + k * 5.1) * 0.4
		end
		set(P, "LThigh", 1.66)
		set(P, "LShin", -1.74)
		set(P, "LFoot", 0.08)
		set(P, "RThigh", 0.1)
		set(P, "RShin", -1.72)
		set(P, "RFoot", -0.5)
		set(P, "RToe", 0.6)
		P.Root[2] -= 3.0
		set(P, "Spine", -0.3 + 0.03 * jit(1))
		set(P, "Spine2", -0.25)
		set(P, "Chest", -0.15 + 0.04 * jit(2), 0.05 * jit(3))
		set(P, "Neck", -0.1 + 0.08 * jit(4), 0, 0.1 * jit(5))
		set(P, "Head", -0.15 + 0.12 * jit(6), 0.25 * jit(7), 0.3 + 0.2 * jit(8))
		set(P, "LArm", 0.85 + 0.05 * jit(9), 0, 0.15)
		set(P, "LFore", 0.2 + 0.08 * jit(13))
		set(P, "LHand", -0.9)
		set(P, "RArm", 0.3 + 0.08 * jit(11), 0, 0.5)
		set(P, "RFore", 1.0 + 0.08 * jit(14))
		P.CurlL, P.CurlR = 0.15 + 0.1 * jit(15), 1.1
		P.Mouth = 0.4
		P.Twitch = 1
		P.Swing = 0.3
	elseif gait == "Bow" then
		-- he's seen you, and he has manners: a deep, slow bow from the waist, the left hand behind his back, the lantern swept out
		-- wide, the porcelain face still lifted to you the whole way down. Then he comes. (o.K: how far down, 1 by default)
		local k = o.K or 1
		stance(P, 1)
		folded(P, 1)
		lantern(P, 0.2)
		set(P, "RArm", 0.1 * k, 0, -0.55 * k)
		set(P, "LArm", 0.42 * k)
		set(P, "LFore", 0, 0, 0.25 * k)
		set(P, "Hips", -0.12 * k)
		set(P, "Spine", -0.3 * k)
		set(P, "Spine2", -0.28 * k)
		set(P, "Chest", -0.2 * k)
		set(P, "Neck", 0.42 * k)
		set(P, "Head", 0.34 * k, 0, 0.2 * k)
		P.Root[2] -= 0.12 * k
		P.Swing = 0.06
		life(P, t, sd, 0.3)
	elseif gait == "Peek" then
		-- leaning out from behind a door frame: the brim of the hat, then half the porcelain face, laid over, quite still; the left hand
		-- stays behind his back, the lantern down at his side (v188: a hand held out to the edge looked like a wave, and the lantern
		-- held before him came through the wall). o.Lean: how far, and to which side: 1 to his left, -1 to his right, 0 upright
		local n = o.Lean or 1
		stance(P, 0.4)
		folded(P, 1)
		set(P, "RArm", -0.12, 0, 0.02)
		set(P, "RFore", 0.18)
		P.CurlR = 1.15
		set(P, "Hips", 0, 0, 0.1 * n)
		set(P, "Spine", 0, 0, 0.1 * n)
		set(P, "Chest", 0, 0, 0.1 * n)
		set(P, "Neck", 0.03, 0, 0.12 * n)
		set(P, "Head", 0.02, 0.05 * drift(t, sd), 0.2 * n + 0.03 * drift(t * 0.7, sd + 2))
		P.Root[1] -= 0.4 * n
		P.Swing = 0.04
		life(P, t, sd, 0.25)
	elseif gait == "Sit" or gait == "Piano" then
		-- (v115, for the reels: sitting at the head of the family's table) on a chair, his back straight, one hand on the table, the
		-- lantern set beside the plate; seat height ~2.2 studs
		stance(P, 0.4)
		set(P, "LThigh", 1.48, 0.05, 0.06)
		set(P, "RThigh", 1.48, -0.05, -0.06)
		set(P, "LShin", -1.5)
		set(P, "RShin", -1.5)
		set(P, "LFoot", 0.05)
		set(P, "RFoot", 0.05)
		set(P, "LArm", 0.7, 0, 0.12)
		set(P, "RArm", 0.7, 0, -0.12)
		set(P, "LFore", 0.95)
		set(P, "RFore", 0.95)
		set(P, "LHand", -0.2)
		P.CurlL = 0.2
		local tilt = 0.16 + 0.05 * drift(t * 0.4, sd)
		set(P, "Head", -0.03, 0.06 * drift(t * 0.5, sd + 1), tilt)
		if gait == "Piano" then
			-- (v179) his hands on the keys, one after the other, slow
			local a, b = sin(t * 2.1), sin(t * 2.1 + 2.2)
			set(P, "LArm", -0.12 + 0.05 * a, 0, -0.16)
			set(P, "RArm", -0.12 + 0.05 * b, 0, 0.16)
			set(P, "LFore", -0.12 + 0.07 * a)
			set(P, "RFore", -0.12 + 0.07 * b)
			set(P, "Neck", -0.16 + 0.03 * sin(t * 1.05))
		end
		life(P, t, sd, 0.6)
		P.Root = { 0, -3.7, 0.1 }
		P.Plant = 0
	elseif gait == "Leap" then
		-- over the furniture in one stride: a leg thrown out ahead, the coat behind, the arm out for you
		stance(P, 1)
		set(P, "Spine", -0.2)
		set(P, "Neck", 0.2)
		set(P, "Head", 0.12)
		set(P, "LClav", 0.25)
		set(P, "LArm", 1.65, 0, 0.05)
		set(P, "LFore", 0.1)
		set(P, "RArm", 0.2, 0, 0.8)
		set(P, "RFore", 0.6)
		set(P, "LThigh", -0.7)
		set(P, "LShin", -0.7)
		set(P, "LFoot", -0.4)
		set(P, "RThigh", 1.35)
		set(P, "RShin", -0.75)
		set(P, "RFoot", 0.1)
		P.Root = { 0, 0.2, 0 }
		P.CurlL, P.Mouth = 0.08, 0.3
		P.Twitch = 0.3
		P.Swing, P.SwingX = 0.2, -0.5
	else
		-- Stare / Idle: perfectly still, the hand behind his back, the lantern a little raised, the head laid over a few degrees as if
		-- to ask you something; now and then it turns right round
		local stare = gait == "Stare"
		stance(P, stare and 1.1 or 0.9)
		folded(P, 1)
		lantern(P, stare and 0.5 or 0.2)
		local tilt = (stare and 0.24 or 0.08) + 0.03 * drift(t * 0.3, sd)
		set(P, "Neck", 0, 0, 0.2 * tilt)
		set(P, "Head", -0.03, 0, tilt)
		set(P, "Hips", 0, 0.02 * drift(t * 0.2, sd + 2), 0.012 * drift(t * 0.2, sd + 3))
		local turn = owl(t, sd)
		if turn ~= 0 then
			set(P, "Neck", 0, 0.9 * turn)
			set(P, "Head", 0, 1.2 * turn, -tilt * abs(turn))
		end
		P.Swing = 0.025
		life(P, t, sd, 0.6)
	end
	if P.Plant == nil then
		P.Plant = gait == "Leap" and 0 or 1
	end
	-- where he's looking (the head turns to it, the neck helps)
	if o.Look then
		set(P, "Neck", 0.3 * (o.Look[2] or 0), 0.35 * (o.Look[1] or 0))
		set(P, "Head", 0.5 * (o.Look[2] or 0), 0.5 * (o.Look[1] or 0))
	end
	-- stooping under a door frame or a low ceiling
	local duck = o.Duck or 0
	if duck > 0 then
		set(P, "Spine", -0.35 * duck)
		set(P, "Spine2", -0.2 * duck)
		set(P, "Neck", 0.35 * duck)
		set(P, "LThigh", 0.45 * duck)
		set(P, "RThigh", 0.45 * duck)
		set(P, "LShin", -0.7 * duck)
		set(P, "RShin", -0.7 * duck)
		set(P, "LFoot", 0.25 * duck)
		set(P, "RFoot", 0.25 * duck)
		P.Root[2] -= 0.75 * duck
	end
	-- (v174) the scream: he comes down to your face, the arm wide, the whole of him shaking, and the serene porcelain opens: a long black
	-- maw from the nose to below the chin (SkinPose.maw)
	local scream = o.Scream or 0
	if scream > 0 then
		local sh = sin(t * 53) * 0.6 + sin(t * 37) * 0.4
		set(P, "Spine", -0.06 * scream)
		set(P, "Chest", (-0.05 + 0.04 * sh) * scream)
		set(P, "Neck", 0.06 * scream)
		set(P, "Head", (0.05 + 0.07 * sh) * scream, 0.05 * sh * scream, 0.12 * sh * scream)
		set(P, "LArm", 0.5 * scream, 0, (-0.9 + 0.1 * sh) * scream)
		set(P, "LFore", 0.4 * scream)
		P.CurlL += (0.02 - P.CurlL) * scream
		P.Mouth = max(P.Mouth, scream)
		P.Swing = (P.Swing or 0.05) + 0.3 * scream
	end
	P.Scream = scream
	P.T = t
	return P
end

-- a and b mixed: w = 0 is a, 1 is b
function SkinPose.blend(a: { [string]: any }, b: { [string]: any }, w: number): { [string]: any }
	if w <= 0 then
		return a
	elseif w >= 1 then
		return b
	end
	local out: { [string]: any } = {}
	for _, j in JOINT_LIST do
		local va, vb = a[j], b[j]
		if va or vb then
			va = va or { 0, 0, 0 }
			vb = vb or { 0, 0, 0 }
			out[j] = { va[1] + (vb[1] - va[1]) * w, va[2] + (vb[2] - va[2]) * w, va[3] + (vb[3] - va[3]) * w }
		end
	end
	local ra, rb = a.Root or { 0, 0, 0 }, b.Root or { 0, 0, 0 }
	out.Root = { ra[1] + (rb[1] - ra[1]) * w, ra[2] + (rb[2] - ra[2]) * w, ra[3] + (rb[3] - ra[3]) * w }
	for _, k in { "CurlL", "CurlR", "Mouth", "Twitch", "Plant", "Scream", "Swing", "SwingX" } do
		local x, y = a[k] or 0, b[k] or 0
		out[k] = x + (y - x) * w
	end
	out.T = b.T or a.T
	return out
end

-- sampled numbers -> what transforms() takes; scale: the model's scale (the Root offset is in mesh units)
function SkinPose.toPose(P: { [string]: any }, scale: number?): { [string]: any }
	local pose: { [string]: any } = {}
	for _, j in JOINT_LIST do
		local v = P[j]
		if v then
			pose[j] = A(v[1], v[2], v[3])
		end
	end
	local r = P.Root
	if r then
		local k = SkinPose.Units * (scale or 1)
		pose.Root = Vector3.new(r[1] * k, r[2] * k, r[3] * k)
	end
	pose.Curl = { L = P.CurlL or 0.5, R = P.CurlR or 0.5 }
	pose.T = P.T
	pose.Twitch = P.Twitch
	pose.Plant = P.Plant
	pose.Mouth = P.Mouth
	pose.Maw = P.Scream or 0
	pose.Swing, pose.SwingX = P.Swing, P.SwingX
	return pose
end

function SkinPose.get(gait: string, phase: number, t: number, seed: number?, opts: any?): { [string]: any }
	if gait == "Test" then
		local o = opts or {}
		local p: { [string]: any } = {}
		for k, v in o do
			if type(v) == "table" and #v == 3 then
				p[k] = A(v[1], v[2], v[3]) -- (x pitch, y yaw, z roll)
			end
		end
		if o.Root then
			p.Root = Vector3.new(o.Root[1], o.Root[2], o.Root[3])
		end
		if o.Curl then
			p.Curl = { L = o.Curl, R = o.Curl }
		end
		return p
	end
	return SkinPose.toPose(SkinPose.sample(gait, phase, t, seed, opts), opts and opts.Scale)
end

-- stride phase per stud travelled (in the game's studs, at the game's scale)
function SkinPose.phaseRate(gait: string): number
	-- (his strides are long: ~4.7 studs of leg)
	if gait == "Chase" then
		return 0.5
	end
	return 0.78
end

return SkinPose
