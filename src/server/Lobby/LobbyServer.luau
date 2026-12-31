--[[
	LobbyServer — the lobby that players land in.

	Alder Lane on a rainy night: the Whitaker house with its porch light on, the neighbors, the
	street and the gray van. Four white circles on the front patio queue groups of 1, 2, 3 and 4. When a circle is full it counts down, reserves
	a private game server and teleports the group there together.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

-- (v118, the owner: "create a barrier preventing them from leaving and only press the leave button")
-- invisible walls round every circle that only queued players bump into: anyone can walk in, nobody
-- queued can walk out; LEAVE is the way out
pcall(function()
	local PhysicsService = game:GetService("PhysicsService")
	PhysicsService:RegisterCollisionGroup("QueueWall")
	PhysicsService:RegisterCollisionGroup("Queued")
	PhysicsService:CollisionGroupSetCollidable("QueueWall", "Default", false)
	PhysicsService:CollisionGroupSetCollidable("QueueWall", "Queued", true)
end)

local Kit = require(script.Parent.Parent.World.Kit)
local Props = require(script.Parent.Parent.World.Props)
local Cat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Economy"))

local LobbyServer = {}

local V = Vector3.new
local ORIGIN = V(0, 0, 400) -- far from the house coordinates, so nothing mistakes it for a room
local PAD_RADIUS = 5.5
-- (v107) on a phone, nudging the stick to look around used to step you off and cancel it; (v118) since
-- v112 124 of 452 who queued were never sent, nearly all of them walked off: once you're queued you stay
-- queued until you press LEAVE (the walls hold you in; anyone pushed out is put back)
local HOLD_RADIUS = PAD_RADIUS + 1.6
-- (v107) the open-night lookup (MemoryStore) gets this long; then a fresh house, straight away
local MATCH_WAIT = 2.5

local ctx
local pads = {}
local teleporting: { [Player]: boolean } = {}
local leftAt: { [Player]: number } = {} -- (pressed LEAVE: not put straight back in)
local setGroup, holdIn
local lastSent: { [Player]: string } = {}
local spawnCF: CFrame

---------------------------------------------------------------------------
-- The place
---------------------------------------------------------------------------
local TRIM = Color3.fromRGB(236, 233, 226)

-- the Whitaker house's dark upstairs window, where someone stands now and then (buildHouse
-- opts.Haunt = window index; the loop is in LobbyServer.run)
local haunt: { Glass: BasePart, Figure: { BasePart }, Lit: Color3 }? = nil

-- A two-storey colonial. Front wall at z = frontZ (faces +Z), centered on cx.
-- opts: Width, Depth, Siding, Shutter, Door, Lit = { [windowIndex] = true }, Garage, Porch, Detail
local function buildHouse(parent: Instance, cx: number, frontZ: number, opts)
	local B = ctx.Builder
	local M = B.M
	local model = Instance.new("Model")
	model.Name = opts.Name or "House"
	model.Parent = parent
	local W, D = opts.Width or 52, opts.Depth or 24
	local x0, x1 = cx - W / 2, cx + W / 2
	local zb, zf = frontZ - D, frontZ
	local base, f1, f2 = 1.5, 13.5, 25.5
	local siding = opts.Siding or Color3.fromRGB(150, 162, 172)
	local function box(name, a: Vector3, b: Vector3, color, mat, extra)
		return B.box(model, name, ORIGIN + a, ORIGIN + b, color, mat, extra)
	end
	local DECOR = { CanCollide = false, CanQuery = false }

	-- foundation, walls, lap-siding lines, corner boards and bands
	box("Foundation", V(x0 - 0.3, 0, zb - 0.3), V(x1 + 0.3, base, zf + 0.3), Color3.fromRGB(120, 72, 60), Enum.Material.Brick)
	box("Walls", V(x0, base, zb), V(x1, f2, zf), siding, M.Siding)
	if opts.Detail then
		for y = base + 1.2, f2 - 0.6, 1.2 do
			box("Lap", V(x0, y, zf), V(x1, y + 0.12, zf + 0.08), siding:Lerp(Color3.new(), 0.18), M.Plastic, DECOR)
		end
	end
	for _, x in { x0 - 0.2, x1 - 0.8 } do
		box("CornerBoard", V(x, base, zf - 0.4), V(x + 1, f2, zf + 0.25), TRIM, M.Wood, DECOR)
	end
	box("Band", V(x0 - 0.2, f1 - 0.3, zf), V(x1 + 0.2, f1 + 0.4, zf + 0.25), TRIM, M.Wood, DECOR)
	box("Frieze", V(x0 - 0.2, f2 - 0.8, zb - 0.2), V(x1 + 0.2, f2, zf + 0.3), TRIM, M.Wood, DECOR)

	-- roof: a gable along X with overhangs, fascia boards and gable ends
	local rise, run = 10, D / 2 + 1.5
	local slope = math.sqrt(rise * rise + run * run)
	local angle = math.atan2(rise, run)
	local midZ = (zb + zf) / 2
	local roofColor = opts.Roof or Color3.fromRGB(52, 50, 52)
	for sgn = -1, 1, 2 do
		B.part(model, {
			Name = "Roof",
			Size = V(W + 3, 0.8, slope),
			CFrame = CFrame.new(ORIGIN + V(cx, f2 + rise / 2 + 0.3, midZ + sgn * run / 2)) * CFrame.Angles(sgn * angle, 0, 0),
			Color = roofColor,
			Material = M.Roof,
		})
		box("Fascia", V(x0 - 1.5, f2 - 0.2, midZ + sgn * (run + 0.1) - 0.3), V(x1 + 1.5, f2 + 0.6, midZ + sgn * (run + 0.1) + 0.3), TRIM, M.Wood, DECOR)
	end
	box("Ridge", V(x0 - 1.5, f2 + rise + 0.3, midZ - 0.6), V(x1 + 1.5, f2 + rise + 1, midZ + 0.6), roofColor, M.Roof)
	for _, x in { x0 + 0.3, x1 - 0.3 } do
		-- each half of the gable rises toward the ridge in the middle
		B.part(model, { ClassName = "WedgePart", Name = "Gable", Size = V(0.6, rise, D / 2), CFrame = CFrame.new(ORIGIN + V(x, f2 + rise / 2, midZ + D / 4)) * CFrame.Angles(0, math.pi, 0), Color = siding, Material = M.Siding })
		B.part(model, { ClassName = "WedgePart", Name = "Gable", Size = V(0.6, rise, D / 2), CFrame = CFrame.new(ORIGIN + V(x, f2 + rise / 2, midZ - D / 4)), Color = siding, Material = M.Siding })
	end
	-- chimney
	local chx = x0 + 6
	box("Chimney", V(chx - 2, f2, midZ - 4), V(chx + 2, f2 + rise + 5, midZ), Color3.fromRGB(125, 70, 58), Enum.Material.Brick)
	box("ChimneyCap", V(chx - 2.4, f2 + rise + 5, midZ - 4.4), V(chx + 2.4, f2 + rise + 5.6, midZ + 0.4), Color3.fromRGB(90, 88, 86), M.Concrete)

	-- windows with frames, muntins, sills, shutters; some glow warm
	local shutter = opts.Shutter or Color3.fromRGB(38, 56, 48)
	local wz = zf
	local function window(i: number, x: number, sill: number, w: number, h: number)
		local lit = opts.Lit and opts.Lit[i]
		local glass = box("Glass", V(x - w / 2, sill, wz - 0.1), V(x + w / 2, sill + h, wz + 0.05),
			lit and Color3.fromRGB(205, 150, 88) or Color3.fromRGB(24, 28, 36),
			lit and Enum.Material.Neon or M.Glass, lit and DECOR or { Reflectance = 0.25 })
		if lit then
			local l = Instance.new("PointLight")
			l.Range = 10
			l.Brightness = 0.9
			l.Color = Color3.fromRGB(255, 185, 120)
			l.Parent = glass
			-- a curtain drawn half across
			box("Curtain", V(x - w / 2, sill, wz + 0.06), V(x - w / 2 + w * 0.3, sill + h, wz + 0.1), Color3.fromRGB(170, 110, 80), M.Fabric, DECOR)
		end
		if opts.Haunt == i and not lit then
			-- a silhouette flat against the glass, unseen until the light behind it comes on
			local figure = {}
			local shoulders = box("Figure", V(x - 1.35, sill, wz + 0.06), V(x + 1.35, sill + h * 0.5, wz + 0.12), Color3.fromRGB(8, 8, 10), M.SmoothPlastic, DECOR)
			local neck = box("Figure", V(x - 0.35, sill + h * 0.5, wz + 0.06), V(x + 0.35, sill + h * 0.58, wz + 0.12), Color3.fromRGB(8, 8, 10), M.SmoothPlastic, DECOR)
			local headPart = box("Figure", V(x - 0.62, sill + h * 0.58, wz + 0.06), V(x + 0.62, sill + h * 0.82, wz + 0.12), Color3.fromRGB(8, 8, 10), M.SmoothPlastic, DECOR)
			for _, f in { shoulders, neck, headPart } do
				f.Transparency = 1
				f.CastShadow = false
				table.insert(figure, f)
			end
			haunt = { Glass = glass, Figure = figure, Lit = Color3.fromRGB(200, 120, 70) }
		end
		local t = 0.35
		box("Frame", V(x - w / 2 - t, sill + h, wz), V(x + w / 2 + t, sill + h + t, wz + 0.35), TRIM, M.Wood, DECOR)
		box("Frame", V(x - w / 2 - t, sill - t, wz), V(x + w / 2 + t, sill, wz + 0.35), TRIM, M.Wood, DECOR)
		box("Frame", V(x - w / 2 - t, sill, wz), V(x - w / 2, sill + h, wz + 0.35), TRIM, M.Wood, DECOR)
		box("Frame", V(x + w / 2, sill, wz), V(x + w / 2 + t, sill + h, wz + 0.35), TRIM, M.Wood, DECOR)
		box("Muntin", V(x - 0.08, sill, wz), V(x + 0.08, sill + h, wz + 0.2), TRIM, M.Wood, DECOR)
		box("Muntin", V(x - w / 2, sill + h / 2 - 0.08, wz), V(x + w / 2, sill + h / 2 + 0.08, wz + 0.2), TRIM, M.Wood, DECOR)
		box("Sill", V(x - w / 2 - 0.7, sill - t - 0.25, wz), V(x + w / 2 + 0.7, sill - t, wz + 0.7), TRIM, M.Wood, DECOR)
		box("Head", V(x - w / 2 - 0.7, sill + h + t, wz), V(x + w / 2 + 0.7, sill + h + t + 0.45, wz + 0.55), TRIM, M.Wood, DECOR)
		for sgn = -1, 1, 2 do
			local sx = x + sgn * (w / 2 + t + 1.05)
			box("Shutter", V(sx - 0.9, sill - 0.1, wz), V(sx + 0.9, sill + h + 0.1, wz + 0.25), shutter, M.Wood, DECOR)
			for k = 1, 3 do
				box("Louver", V(sx - 0.7, sill + k * h / 4 - 0.06, wz + 0.25), V(sx + 0.7, sill + k * h / 4 + 0.06, wz + 0.32), shutter:Lerp(Color3.new(), 0.3), M.Wood, DECOR)
			end
		end
	end
	local i = 0
	for _, x in opts.GroundWindows or { cx - 19, cx - 11, cx + 11, cx + 19 } do
		i += 1
		window(i, x, base + 3, 4.2, 6.5)
	end
	for _, x in opts.UpperWindows or { cx - 19, cx - 11, cx, cx + 11, cx + 19 } do
		i += 1
		window(i, x, f1 + 2.5, 4.2, 6.5)
	end

	-- front door with sidelights and a glowing transom
	box("DoorCasing", V(cx - 3.6, base, wz), V(cx + 3.6, base + 10.2, wz + 0.4), TRIM, M.Wood, DECOR)
	box("Door", V(cx - 2.1, base, wz + 0.2), V(cx + 2.1, base + 8.4, wz + 0.5), opts.Door or Color3.fromRGB(125, 32, 30), M.Wood)
	for _, dy in { 2.2, 5.6 } do
		box("DoorPanel", V(cx - 1.6, base + dy - 1.2, wz + 0.5), V(cx + 1.6, base + dy + 1.2, wz + 0.58), (opts.Door or Color3.fromRGB(125, 32, 30)):Lerp(Color3.new(), 0.2), M.Wood, DECOR)
	end
	box("Knob", V(cx + 1.3, base + 4, wz + 0.5), V(cx + 1.7, base + 4.4, wz + 0.8), Color3.fromRGB(200, 170, 100), M.Metal, DECOR)
	box("Transom", V(cx - 2.1, base + 8.6, wz + 0.2), V(cx + 2.1, base + 9.9, wz + 0.45), Color3.fromRGB(215, 160, 95), Enum.Material.Neon, DECOR)
	for sgn = -1, 1, 2 do
		box("Sidelight", V(cx + sgn * 2.4 - 0.5, base + 1, wz + 0.2), V(cx + sgn * 2.4 + 0.5, base + 8, wz + 0.45), Color3.fromRGB(190, 140, 85), Enum.Material.Neon, DECOR)
	end

	-- porch: deck, steps, columns, railing, roof and a warm light
	if opts.Porch ~= false then
		local px0, px1 = cx - 10, cx + 10
		local pz = zf + 7
		box("PorchDeck", V(px0, 0, zf), V(px1, base, pz), Color3.fromRGB(128, 122, 116), M.Wood)
		for k = 1, 3 do
			box("Step", V(cx - 4, 0, pz + (k - 1) * 1.1), V(cx + 4, base - (k - 1) * 0.5, pz + k * 1.1), Color3.fromRGB(128, 122, 116), M.Wood)
		end
		for _, x in { px0 + 0.8, cx - 4.4, cx + 4.4, px1 - 0.8 } do
			B.cylinder(model, "Column", ORIGIN + V(x, base + 5.4, pz - 0.8), 10.8, 1.1, TRIM, M.Wood)
			box("ColumnBase", V(x - 0.8, base, pz - 1.6), V(x + 0.8, base + 0.6, pz), TRIM, M.Wood, DECOR)
		end
		box("PorchBeam", V(px0 - 0.3, base + 10.8, pz - 1.6), V(px1 + 0.3, base + 11.8, pz), TRIM, M.Wood)
		box("PorchRoof", V(px0 - 0.8, base + 11.8, zf), V(px1 + 0.8, base + 12.5, pz + 0.8), opts.Roof or Color3.fromRGB(52, 50, 52), M.Roof)
		for _, span in { { px0 + 0.8, cx - 4.4 }, { cx + 4.4, px1 - 0.8 } } do
			box("Rail", V(span[1], base + 3, pz - 1), V(span[2], base + 3.35, pz - 0.6), TRIM, M.Wood)
			for x = span[1] + 0.8, span[2] - 0.5, 0.9 do
				box("Baluster", V(x - 0.1, base, pz - 0.9), V(x + 0.1, base + 3, pz - 0.7), TRIM, M.Wood, DECOR)
			end
		end
		local lamp = box("PorchLight", V(cx + 4.2, base + 6.4, zf + 0.3), V(cx + 4.9, base + 7.6, zf + 0.9), Color3.fromRGB(255, 205, 140), Enum.Material.Neon, DECOR)
		local pl = Instance.new("PointLight")
		pl.Range = 20
		pl.Brightness = 1.3
		pl.Color = Color3.fromRGB(255, 190, 120)
		pl.Shadows = true
		pl.Parent = lamp
	end

	-- attached garage
	if opts.Garage then
		local g0, g1 = x1, x1 + 20
		local gz0 = zf - 20
		box("GarageWalls", V(g0, base, gz0), V(g1, f1, zf), siding, M.Siding)
		box("GarageFrieze", V(g0, f1 - 0.6, gz0), V(g1 + 0.2, f1, zf + 0.3), TRIM, M.Wood, DECOR)
		B.part(model, { ClassName = "WedgePart", Name = "GarageRoof", Size = V(21.5, 6, 21.5), CFrame = CFrame.new(ORIGIN + V((g0 + g1) / 2, f1 + 3, (gz0 + zf) / 2)), Color = opts.Roof or Color3.fromRGB(52, 50, 52), Material = M.Roof })
		box("GarageDoor", V(g0 + 2.5, base, zf), V(g1 - 2.5, base + 9, zf + 0.3), TRIM, M.Metal)
		for r = 1, 3 do
			box("GarageSeam", V(g0 + 2.5, base + r * 2.25, zf + 0.3), V(g1 - 2.5, base + r * 2.25 + 0.12, zf + 0.36), Color3.fromRGB(190, 188, 182), M.Metal, DECOR)
		end
		box("GarageWindows", V(g0 + 4, base + 6.8, zf + 0.3), V(g1 - 4, base + 8, zf + 0.34), Color3.fromRGB(30, 34, 40), M.Glass, DECOR)
		for _, x in { g0 + 1.4, g1 - 1.4 } do
			local cl = box("CoachLight", V(x - 0.35, base + 6, zf + 0.3), V(x + 0.35, base + 7.2, zf + 0.9), Color3.fromRGB(255, 205, 140), Enum.Material.Neon, DECOR)
			local l = Instance.new("PointLight")
			l.Range = 12
			l.Brightness = 0.8
			l.Color = Color3.fromRGB(255, 190, 120)
			l.Parent = cl
		end
	end
	return model
end

local function lampPost(root: Instance, pos: Vector3, lit: boolean?)
	local _, head = Kit.streetLamp(root, CFrame.lookAt(ORIGIN + pos, ORIGIN + pos + V(0, 0, 1)), 16)
	if lit ~= false then
		local pl = Instance.new("PointLight")
		pl.Range = 32
		pl.Brightness = 1.4
		pl.Color = Color3.fromRGB(255, 196, 130)
		pl.Shadows = true
		pl.Parent = head
	end
end

-- a white outline ring on the ground (the queue circle)
local function ring(root: Instance, center: Vector3, radius: number): { BasePart }
	local B = ctx.Builder
	local parts = {}
	local n = 40
	local chord = 2 * math.pi * radius / n + 0.08
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local p = center + V(math.cos(a) * radius, 0, math.sin(a) * radius)
		local t = V(-math.sin(a), 0, math.cos(a))
		table.insert(parts, B.part(root, {
			Name = "Ring",
			Size = V(0.35, 0.1, chord),
			CFrame = CFrame.lookAt(p, p + t),
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Transparency = 0.3,
		}))
	end
	return parts
end

local function setupLighting()
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 0.2 -- the moon high overhead
	Lighting.Brightness = 1.2
	Lighting.Ambient = Color3.fromRGB(34, 36, 46)
	Lighting.OutdoorAmbient = Color3.fromRGB(72, 80, 104)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.8
	Lighting.ExposureCompensation = 0.25
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		-- thick, cold fog: past the street everything fades out, so the town never ends
		atmo.Density = 0.58
		atmo.Offset = 0.22
		atmo.Color = Color3.fromRGB(100, 108, 124)
		atmo.Decay = Color3.fromRGB(58, 64, 80)
		atmo.Haze = 2.8
	end
end

local function build(root: Folder)
	local B = ctx.Builder
	local C, M = B.C, B.M
	local function box(name, a: Vector3, b: Vector3, color, mat, extra)
		return B.box(root, name, ORIGIN + a, ORIGIN + b, color, mat, extra)
	end
	local GRASS = Color3.fromRGB(48, 64, 42)
	local CONCRETE = Color3.fromRGB(128, 128, 124)

	-- ground, sidewalks, the wet street
	-- the ground, street and sidewalks run on far past the invisible walls, into the fog
	local FAR = 900
	-- (the grass stops at the sidewalks, so it never covers the street)
	box("Ground", V(-FAR, -3, -FAR), V(FAR, 0.5, 20), GRASS, Enum.Material.Grass)
	box("Ground", V(-FAR, -3, 54), V(FAR, 0.5, FAR), GRASS, Enum.Material.Grass)
	box("Subgrade", V(-FAR, -3, 20), V(FAR, 0.3, 54), Color3.fromRGB(40, 40, 40), M.Concrete)
	box("Sidewalk", V(-FAR, 0.5, 20), V(FAR, 0.75, 28), CONCRETE, M.Concrete)
	box("Curb", V(-FAR, 0.3, 27.6), V(FAR, 0.85, 28.2), Color3.fromRGB(150, 150, 146), M.Concrete)
	box("Street", V(-FAR, 0.3, 28.2), V(FAR, 0.45, 46), Color3.fromRGB(30, 31, 35), M.Asphalt, { Reflectance = 0.08 })
	box("Curb", V(-FAR, 0.3, 46), V(FAR, 0.85, 46.6), Color3.fromRGB(150, 150, 146), M.Concrete)
	box("SidewalkFar", V(-FAR, 0.5, 46.6), V(FAR, 0.75, 54), CONCRETE, M.Concrete)
	for x = -600, 600, 16 do
		box("LaneMark", V(x, 0.45, 36.8), V(x + 8, 0.5, 37.4), Color3.fromRGB(205, 185, 95), M.Plastic, { CanCollide = false })
	end
	for _, pd in { { -30, 31, 9, 6 }, { 12, 39, 7, 4 }, { 55, 32, 10, 5 }, { -70, 40, 8, 5 } } do
		box("Puddle", V(pd[1], 0.45, pd[2]), V(pd[1] + pd[3], 0.47, pd[2] + pd[4]), Color3.fromRGB(40, 46, 58), M.Glass, { Reflectance = 0.45, Transparency = 0.2, CanCollide = false })
	end

	-- front walk and the patio where the circles are
	box("Walk", V(-3, 0.5, -30), V(3, 0.72, 20), Color3.fromRGB(140, 134, 126), M.Concrete)
	box("Patio", V(-34, 0.5, -22), V(34, 0.7, -4), Color3.fromRGB(110, 106, 100), Enum.Material.Pebble)
	box("PatioEdge", V(-34.4, 0.5, -22.4), V(34.4, 0.78, -21.9), Color3.fromRGB(150, 146, 140), M.Concrete)
	box("PatioEdge", V(-34.4, 0.5, -4.1), V(34.4, 0.78, -3.6), Color3.fromRGB(150, 146, 140), M.Concrete)
	box("Driveway", V(28, 0.5, -40), V(44, 0.7, 28), Color3.fromRGB(100, 100, 98), M.Concrete)

	-- the Whitaker house and the neighbors
	buildHouse(root, 0, -40, {
		Name = "WhitakerHouse",
		Detail = true,
		Garage = true,
		Lit = { [2] = true, [7] = true },
		Haunt = 6,
	})
	buildHouse(root, -96, -34, {
		Name = "NeighborLeft",
		Width = 36,
		Siding = Color3.fromRGB(176, 160, 132),
		Shutter = Color3.fromRGB(60, 40, 30),
		Door = Color3.fromRGB(40, 60, 70),
		GroundWindows = { -108, -84 },
		UpperWindows = { -108, -96, -84 },
		Lit = { [1] = true, [4] = true },
	})
	buildHouse(root, 92, -34, {
		Name = "NeighborRight",
		Width = 36,
		Siding = Color3.fromRGB(120, 130, 120),
		Shutter = Color3.fromRGB(30, 30, 34),
		GroundWindows = { 80, 104 },
		UpperWindows = { 80, 92, 104 },
		Lit = { [2] = true },
	})

	-- hedges, flower beds, picket fence, mailbox, trees
	for _, span in { { -26, -11 }, { 11, 26 } } do
		box("Mulch", V(span[1], 0.5, -40), V(span[2], 0.62, -36), Color3.fromRGB(60, 40, 30), M.Fabric)
		Kit.hedge(root, CFrame.lookAt(ORIGIN + V((span[1] + span[2]) / 2, 0.6, -38.2), ORIGIN + V((span[1] + span[2]) / 2, 0.6, -37)), span[2] - span[1] - 1, 3, 2.4)
	end
	for _, span in { { -130, -5 }, { 5, 26 }, { 46, 130 } } do
		Kit.picketFence(root, ORIGIN + V(span[1], 0.5, 18.8), ORIGIN + V(span[2], 0.5, 18.8), 3.4)
	end
	-- autumn on the Whitaker porch and fallen leaves on the lawns (matches the game)
	local toStreet = CFrame.Angles(0, math.pi, 0)
	for _, p in { { -6.5, 1.5, -35.2, 1.3 }, { -7.7, 1.5, -35.8, 0.8 }, { 6.8, 1.5, -35.3, 1.1 }, { -3.4, 1.5, -32.4, 0.8 }, { 3.4, 1.5, -32.5, 0.9 }, { -3.4, 1.0, -31.3, 0.7 } } do
		Kit.pumpkin(root, CFrame.new(ORIGIN + V(p[1], p[2], p[3])) * toStreet * CFrame.Angles(0, p[4] * 2, 0), p[4])
		-- Halloween (until 2 Nov): the bigger ones carved and lit, grinning at the queue circles
		if p[4] >= 1 and Cat.halloweenLive() then
			Kit.jackFace(root, CFrame.new(ORIGIN + V(p[1], p[2], p[3])), p[4], V(0, 0, 1))
		end
	end
	Kit.mums(root, CFrame.new(ORIGIN + V(8.4, 1.5, -37.6)), 1.3, Color3.fromRGB(200, 90, 40))
	Kit.mums(root, CFrame.new(ORIGIN + V(-8.4, 1.5, -37.6)), 1.3, Color3.fromRGB(230, 180, 60))
	do
		local rng = Random.new(77)
		local LEAVES = { Color3.fromRGB(196, 96, 36), Color3.fromRGB(170, 60, 32), Color3.fromRGB(210, 150, 50), Color3.fromRGB(120, 76, 40) }
		for _, ar in { { -60, -34, -30, 18 }, { -34, -3, -3.5, 18 }, { 3, 27, -3.5, 18 }, { 45, 60, -30, 18 } } do
			for _ = 1, math.floor((ar[2] - ar[1]) * (ar[4] - ar[3]) / 7) do
				local x, z = rng:NextNumber(ar[1], ar[2]), rng:NextNumber(ar[3], ar[4])
				Kit.box(root, "Leaf", CFrame.new(ORIGIN + V(x, 0.53, z)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 6.28), 0), V(0.42, 0.03, 0.3), LEAVES[rng:NextInteger(1, #LEAVES)], Kit.M.Fabric, { CanCollide = false, CanQuery = false, CastShadow = false })
			end
		end
	end
	Kit.mailbox(root, CFrame.lookAt(ORIGIN + V(5.4, 0.5, 20.6), ORIGIN + V(5.4, 0.5, 22)))
	-- the donation board on the front lawn, turned toward where you spawn (ShopService)
	if ctx.Shop then
		ctx.Shop.buildBoard(root, CFrame.lookAt(ORIGIN + V(15, 0.5, 5), ORIGIN + V(2, 0.5, 13)))
	end
	-- (v184) four of the game passes on plinths either side of the walk
	if ctx.Shop then
		require(script.Parent.Parent.World.PassStands).build(ctx, root, ORIGIN)
	end
	-- (v123) the feedback mailbox, across the walk from the donation board: its prompt opens Roblox's own
	-- feedback window (client Social.feedback; what's sent shows in Creator Hub → Audience → Feedback)
	do
		local cf = CFrame.lookAt(ORIGIN + V(-14, 0.5, 5), ORIGIN + V(-2, 0.5, 13))
		local box = Kit.mailbox(root, cf, Color3.fromRGB(26, 26, 30))
		box.Name = "FeedbackBox"
		local body = box:FindFirstChild("MailBody") :: BasePart
		local glow = Instance.new("PointLight")
		glow.Range = 9
		glow.Brightness = 0.8
		glow.Color = Color3.fromRGB(255, 236, 200)
		glow.Parent = body
		local sign = Instance.new("BillboardGui")
		sign.Name = "FeedbackSign"
		sign.Size = UDim2.fromScale(7, 1.3)
		sign.StudsOffsetWorldSpace = V(0, 2.4, 0)
		sign.MaxDistance = 70
		sign.LightInfluence = 0
		sign.Parent = body
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.Text = "📝 LEAVE FEEDBACK!"
		label.TextColor3 = Color3.fromRGB(245, 242, 235)
		label.TextStrokeTransparency = 0.2
		label.TextStrokeColor3 = Color3.fromRGB(10, 10, 12)
		label.Parent = sign
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "FeedbackPrompt"
		prompt.ActionText = "Send message"
		prompt.ObjectText = "Leave some feedback!"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = body
		-- (counted on the visit's lobby log: did anyone use it)
		pcall(function()
			prompt.Triggered:Connect(function(p)
				if ctx.Journey and ctx.Journey.lobbyMark then
					ctx.Journey.lobbyMark(p, "Feedback")
				end
			end)
		end)
	end
	-- two boards beside the queue circles (top 10, refreshed): nights survived, and fastest wins
	-- (facing: what it looks at; none: straight across the patio)
	local function leaderboard(name: string, at: Vector3, heading: string, empty: string, which: string?, facing: Vector3?)
		-- (the survivors' board is a little taller: the top 10, and a line about the secret ending)
		local endless = which == "Endless"
		local tall = which == nil or endless
		local h = tall and 8 or 7
		local boardCF = CFrame.lookAt(ORIGIN + at, ORIGIN + (facing or V(0, at.Y, at.Z))) * CFrame.new(0, tall and 0.5 or 0, 0)
		for _, s in { -1, 1 } do
			Kit.box(root, "BoardPost", boardCF * CFrame.new(s * 5.2, -3.3 - (tall and 0.5 or 0), 0.3), V(0.5, 7.4, 0.5), Color3.fromRGB(60, 44, 32), Kit.M.Wood, { CanCollide = true })
		end
		local sign = Kit.box(root, name, boardCF, V(11, h, 0.4), Color3.fromRGB(26, 22, 20), Kit.M.Wood, { CanCollide = true })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(550, h * 50)
		gui.LightInfluence = 0.2
		gui.Parent = sign
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, 0, 0, 56)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Merriweather
		title.TextScaled = true
		title.TextColor3 = Color3.fromRGB(255, 200, 130)
		title.Text = heading
		title.Parent = gui
		local body = Instance.new("TextLabel")
		body.Position = UDim2.fromOffset(24, 64)
		body.Size = UDim2.new(1, -48, 1, -76)
		body.BackgroundTransparency = 1
		body.Font = Enum.Font.GothamMedium
		body.TextSize = 24
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.TextColor3 = Color3.fromRGB(230, 224, 212)
		body.Text = empty
		body.Parent = gui
		local lamp = Kit.box(root, "BoardLamp", boardCF * CFrame.new(0, h / 2 + 0.5, -0.6), V(3, 0.3, 0.6), Color3.fromRGB(255, 210, 150), Enum.Material.Neon)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Range = 12
		l.Brightness = 2
		l.Angle = 80
		l.Color = Color3.fromRGB(255, 200, 140)
		l.Parent = lamp
		-- (the survivors' board: one small line at the bottom about the secret ending)
		local footer: TextLabel? = nil
		if tall then
			local f = Instance.new("TextLabel")
			f.AnchorPoint = Vector2.new(0, 1)
			f.Position = UDim2.new(0, 24, 1, -8)
			f.Size = UDim2.new(1, -48, 0, 24)
			f.BackgroundTransparency = 1
			f.Font = Enum.Font.GothamMedium
			f.TextSize = 18
			f.TextColor3 = Color3.fromRGB(255, 120, 100)
			f.TextXAlignment = Enum.TextXAlignment.Left
			if endless then
				f.Name = "YourBest"
				f.TextColor3 = Color3.fromRGB(255, 216, 130)
				f.Text = "How long can you last?"
				f.Parent = gui
			else
				f.Text = "Secret ending: found by nobody yet"
				f.Parent = gui
				footer = f
			end
		end
		task.spawn(function()
			while sign.Parent do
				local top = ctx.Stats and ctx.Stats.top(10, which) or {}
				local found = footer and ctx.Stats and ctx.Stats.global and ctx.Stats.global("SecretFound")
				if footer and found then
					footer.Text = found > 0 and string.format("Secret ending: found by %d player%s", found, found == 1 and "" or "s") or "Secret ending: found by nobody yet"
				end
				if #top > 0 then
					local lines = {}
					for i, e in top do
						local value = if which == "Fastest" or which == "Endless" then ctx.Util.formatSeconds(e.Value)
							elseif which == "Level" then ("LV " .. tostring((Cat.levelOf(e.Value)))) else tostring(e.Value)
						table.insert(lines, string.format("%d.  %s  —  %s", i, e.Name, value))
					end
					body.Text = table.concat(lines, "\n")
				end
				task.wait(90)
			end
		end)
	end
	leaderboard("SurvivorBoard", V(-39, 7, -13), "NIGHTS SURVIVED", "Survive a night to get on the board.", nil)
	-- (v126: was FASTEST WINS; every win sat at the night's minimum length, so the board was a list of ties)
	leaderboard("LevelBoard", V(-39, 7, 1), "TOP LEVELS", "Play a night to earn XP.", "Level")
	-- (v177, the owner: "I don't see a most time survived leaderboard from endless": it only took turns on TOP LEVELS' sign, 15 s at a
	-- time) a sign of its own on the front lawn, turned to where you come in; its last line is your own record (client LobbyHub)
	leaderboard("EndlessBoard", V(28.5, 7, 6), "ENDLESS: LONGEST SURVIVED", "Nobody yet. Finish a night, then vote ENDLESS.", "Endless", V(4, 7, 19))
	Kit.hydrant(root, CFrame.new(ORIGIN + V(-34, 0.75, 22.5)))
	for i, t in { { -48, -50 }, { 58, -52 }, { -58, 2 }, { 62, 4 }, { -118, 8 }, { 118, 10 }, { -20, 70 }, { 40, 72 }, { -90, 72 } } do
		if i % 3 == 0 then
			Kit.pine(root, ORIGIN + V(t[1], 0.5, t[2]), 28, i)
		else
			Props.swap(Kit.tree(root, ORIGIN + V(t[1], 0.5, t[2]), 24, i))
		end
	end
	-- beyond the walls: woods and more street lamps fading into the fog
	local rng = Random.new(4242)
	for i = 1, 70 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(150, 420)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if z > 14 and z < 60 then
			z += 60 -- keep the street clear
		end
		if rng:NextNumber() < 0.55 then
			Kit.pine(root, ORIGIN + V(x, 0.5, z), rng:NextNumber(26, 40), i)
		else
			Props.swap(Kit.tree(root, ORIGIN + V(x, 0.5, z), rng:NextNumber(22, 30), i))
		end
	end
	for x = -420, 420, 70 do
		if math.abs(x) > 130 then
			lampPost(root, V(x, 0.75, 24), false)
		end
	end

	-- street lamps and the gray van at the curb across the street
	for _, x in { -60, -16, 16, 60 } do
		lampPost(root, V(x, 0.75, 24))
	end
	lampPost(root, V(-40, 0.75, 50))
	lampPost(root, V(40, 0.75, 50))
	local van = Kit.van(root, CFrame.lookAt(ORIGIN + V(68, 0.45, 41.5), ORIGIN + V(60, 0.45, 41.5)), Color3.fromRGB(122, 125, 128))
	van.Name = "GrayVan"
	Props.swap(van)
	Props.swap(Kit.sedan(root, CFrame.lookAt(ORIGIN + V(-50, 0.45, 32.5), ORIGIN + V(-40, 0.45, 32.5)), Color3.fromRGB(110, 28, 30), "GreenCar"))
	Props.swap(Kit.sedan(root, CFrame.lookAt(ORIGIN + V(37.6, 0.7, -18), ORIGIN + V(37.6, 0.7, -28)), Color3.fromRGB(40, 60, 90), "FamilyCar"))

	-- (v99) across the street, under the far streetlamp in the fog: him. Dead still, head laid over
	-- on one side, looking at the house; the clients animate him like the real one (Creature), so
	-- now and then his head snaps, or turns right round. He never comes any closer.
	local okRig, watcher = pcall(function()
		local Rig = require(script.Parent.Parent.Intruder.Rig)
		local m = Rig.build(B)
		m.Name = "Watcher"
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.Anchored = d.Name == "HumanoidRootPart"
			end
		end
		local feet = ORIGIN + V(-36.5, 0.75, 52.5)
		local at = CFrame.lookAt(feet + V(0, Rig.RootY, 0), ORIGIN + V(0, Rig.RootY, -10))
		local from = (m.PrimaryPart :: BasePart).CFrame
		m:PivotTo(at)
		if ((m.PrimaryPart :: BasePart).Position - at.Position).Magnitude > 0.1 then
			-- (somewhere PivotTo doesn't move models, the test harness: each part moved by hand)
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = at * from:Inverse() * d.CFrame
				end
			end
		end
		m:SetAttribute("Gait", "Stare")
		m.Parent = root
		return m
	end)
	if okRig and watcher then
		task.spawn(function()
			-- (mostly the head-on-one-side stare; sometimes idle, which is when it turns round)
			while watcher.Parent do
				task.wait(14 + math.random() * 10)
				watcher:SetAttribute("Gait", watcher:GetAttribute("Gait") == "Stare" and "Idle" or "Stare")
			end
		end)
	end

	-- (v168, the owner: "place a big light over the lobby circles that area is quite dark") a floodlight gantry along the back of
	-- the patio: two tall dark poles, a crossbar, and over each circle a big lamp aimed down at it
	do
		local POLE = Color3.fromRGB(28, 28, 30)
		local TOP, ZB = 20, -22.6
		for _, px in { -33.2, 33.2 } do
			B.part(root, { Name = "FloodPole", Size = V(0.8, TOP, 0.8), CFrame = CFrame.new(ORIGIN + V(px, 0.7 + TOP / 2, ZB)), Color = POLE, Material = Enum.Material.Metal })
			B.part(root, { Name = "FloodFoot", Size = V(1.6, 0.4, 1.6), CFrame = CFrame.new(ORIGIN + V(px, 0.9, ZB)), Color = POLE, Material = Enum.Material.Metal })
		end
		B.part(root, { Name = "FloodBar", Size = V(67.2, 0.6, 0.6), CFrame = CFrame.new(ORIGIN + V(0, 0.7 + TOP - 0.6, ZB)), Color = POLE, Material = Enum.Material.Metal, CastShadow = false })
		for i in ctx.Config.Lobby.QueueSizes do
			local cx = (i - (#ctx.Config.Lobby.QueueSizes + 1) / 2) * 18
			local at = ORIGIN + V(cx, 0.7 + TOP - 1.3, ZB + 0.6)
			local aim = ORIGIN + V(cx, 0.7, -14)
			local cf = CFrame.lookAt(at, aim)
			-- the lamp: a dark box, a glowing face, a hood over it
			B.part(root, { Name = "FloodLamp", Size = V(3.4, 2.2, 1.2), CFrame = cf, Color = POLE, Material = Enum.Material.Metal, CastShadow = false })
			B.part(root, { Name = "FloodHood", Size = V(3.8, 0.2, 1.1), CFrame = cf * CFrame.new(0, 1.2, -0.9), Color = POLE, Material = Enum.Material.Metal, CastShadow = false })
			local lens = B.part(root, { Name = "FloodLens", Size = V(3.0, 1.8, 0.1), CFrame = cf * CFrame.new(0, 0, -0.62), Color = Color3.fromRGB(255, 244, 222), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false })
			local spot = Instance.new("SpotLight")
			spot.Face = Enum.NormalId.Front
			spot.Range = 42
			spot.Angle = 62
			spot.Brightness = 4.5
			spot.Color = Color3.fromRGB(255, 240, 215)
			spot.Shadows = i == 2 -- (one casting shadows: the people on the circles under the lamps)
			spot.Parent = lens
		end
		-- a soft fill so the whole patio reads, not four pools
		local fill = B.part(root, { Name = "FloodFill", Size = V(1, 1, 1), CFrame = CFrame.new(ORIGIN + V(0, 12, -13)), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
		local pl = Instance.new("PointLight")
		pl.Range = 40
		pl.Brightness = 1.1
		pl.Color = Color3.fromRGB(255, 236, 210)
		pl.Shadows = false
		pl.Parent = fill
	end

	-- queue circles on the patio: plain white outlines
	for i, size in ctx.Config.Lobby.QueueSizes do
		-- (spread out, with room to walk between: the signs over them never overlap)
		local x = (i - (#ctx.Config.Lobby.QueueSizes + 1) / 2) * 18
		local center = ORIGIN + V(x, 0.72, -14)
		local segments = ring(root, center, PAD_RADIUS)
		-- the barrier: tall, invisible, solid only to queued players (collision group QueueWall)
		local WALLS = 24
		local wr = PAD_RADIUS + 0.7
		for w = 0, WALLS - 1 do
			local a = w / WALLS * math.pi * 2
			local p = center + V(math.cos(a) * wr, 7, math.sin(a) * wr)
			local wall = B.part(root, {
				Name = "QueueWall",
				Size = V(0.6, 14, 2 * math.pi * wr / WALLS + 0.3),
				CFrame = CFrame.lookAt(p, p + V(-math.sin(a), 0, math.cos(a))),
				Transparency = 1,
				CanCollide = true,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
			})
			pcall(function()
				wall.CollisionGroup = "QueueWall"
			end)
		end
		local anchor = B.part(root, {
			Name = "Pad" .. size,
			Size = V(1, 1, 1),
			CFrame = CFrame.new(center + V(0, 0.5, 0)),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		local bb = Instance.new("BillboardGui")
		bb.Name = "QueueSign"
		bb.Size = UDim2.fromScale(7.5, 3.4)
		bb.StudsOffset = V(0, 4.6, 0)
		bb.LightInfluence = 0
		bb.MaxDistance = 110
		bb.Parent = anchor
		local function line(name, y, h, font, color3)
			local l = Instance.new("TextLabel")
			l.Name = name
			l.BackgroundTransparency = 1
			l.Position = UDim2.fromScale(0, y)
			l.Size = UDim2.fromScale(1, h)
			l.Font = font
			l.TextScaled = true
			l.TextColor3 = color3
			l.TextStrokeTransparency = 0.5
			l.Text = ""
			l.Parent = bb
			return l
		end
		local head = line("Title", 0, 0.42, Enum.Font.GothamBold, Color3.new(1, 1, 1))
		head.Text = size == 1 and "1 PLAYER" or (size .. " PLAYERS")
		local count = line("Count", 0.44, 0.3, Enum.Font.GothamBold, Color3.fromRGB(235, 235, 235))
		local status = line("Status", 0.76, 0.24, Enum.Font.GothamMedium, Color3.fromRGB(190, 190, 190))

		table.insert(pads, {
			Size = size,
			Center = center,
			Anchor = anchor,
			Segments = segments,
			Count = count,
			Status = status,
			Members = {},
			CountdownEnd = nil,
			Short = false, -- (the countdown is for fewer than Size)
			Teleporting = false,
			CooldownUntil = 0,
		})
	end

	-- spawn on the front walk, facing the circles and the house
	spawnCF = CFrame.lookAt(ORIGIN + V(0, 3.5, 8), ORIGIN + V(0, 3.5, -13))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = V(10, 0.2, 6)
	spawn.CFrame = CFrame.new(ORIGIN + V(0, 0.9, 8))
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = root
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

	-- invisible walls
	for _, b in { { V(-126, -5, -126), V(-125, 60, 126) }, { V(125, -5, -126), V(126, 60, 126) }, { V(-126, -5, -126), V(126, 60, -125) }, { V(-126, -5, 125), V(126, 60, 126) } } do
		box("Bounds", b[1], b[2], C.Black, M.Plastic, { Transparency = 1 })
	end
	setupLighting()
end

---------------------------------------------------------------------------
-- Queues
---------------------------------------------------------------------------
local function padOf(player: Player)
	for _, pad in pads do
		if table.find(pad.Members, player) then
			return pad
		end
	end
	return nil
end

-- (v160) who's on a circle, so friends can see where each other are waiting: up to two display names, short, then "+N"
local function nameList(list: { Player }, except: Player?): string?
	local out, more = {}, 0
	for _, p in list do
		if p ~= except and p.Parent then
			if #out < 2 then
				local n = p.DisplayName ~= "" and p.DisplayName or p.Name
				table.insert(out, #n > 12 and (string.sub(n, 1, 11) .. "…") or n)
			else
				more += 1
			end
		end
	end
	if #out == 0 then
		return nil
	end
	return table.concat(out, ", ") .. (more > 0 and (" +" .. more) or "")
end

local function send(player: Player, payload)
	local key = payload and string.format("%d|%d|%s|%s|%s", payload.Size, payload.Count, tostring(payload.Countdown), payload.Status, tostring(payload.Names)) or "none"
	if lastSent[player] == key then
		return
	end
	lastSent[player] = key
	ctx.Remotes.Queue:FireClient(player, payload)
	if payload and ctx.Telemetry then
		ctx.Telemetry.onboard(player, 2)
	end
	if payload and ctx.Journey then
		ctx.Journey.lobbyQueued(player, payload.Size)
	end
end

-- an open night for `count` players (MatchService), or nil; never waits more than `limit` seconds
-- (a MemoryStore call that hangs used to hold the whole circle on "Starting in 0...")
local function findWithin(count: number, limit: number, group: { Player }): string?
	local result, done = nil, false
	task.spawn(function()
		local ok, code = pcall(ctx.Match.find, count)
		if not done then
			done = true
			result = ok and code or nil
		elseif ok and code and ctx.Match.release then
			-- (too late: the places it claimed go back)
			pcall(ctx.Match.release, code, count)
		end
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < limit do
		task.wait(0.1)
	end
	if not done then
		done = true
		if ctx.Journey and ctx.Journey.lobbyMark then
			for _, p in group do
				ctx.Journey.lobbyMark(p, "MatchSlow")
			end
		end
	end
	return result
end
LobbyServer._findWithin = findWithin -- (tests)

-- (v122) everyone else in this lobby when a short group goes in alone (friends first): the group is told
-- who can still follow them, and those left behind are told they can (the v116-121 logs: 30 of 35 new
-- players who left a lone night within 30 s had others in the lobby when they were sent, and went
-- back to them, while players alone in the lobby stayed and played)
local function leftBehind(group: { Player }): { Player }
	local out, friends = {}, {}
	for _, p in Players:GetPlayers() do
		if not table.find(group, p) and not teleporting[p] then
			local isFriend = false
			for _, g in group do
				local ok, yes = pcall(function()
					return g:IsFriendsWith(p.UserId)
				end)
				if ok and yes then
					isFriend = true
					break
				end
			end
			table.insert(isFriend and friends or out, p)
		end
	end
	for i = #friends, 1, -1 do
		table.insert(out, 1, friends[i])
	end
	return out
end
LobbyServer._leftBehind = leftBehind -- (tests)

-- joinCode: an open night's server (MatchService) to join instead of a fresh house
local function teleportGroup(pad, group: { Player }, joinCode: string?)
	pad.Teleporting = true
	pad.Group = group
	for _, p in group do
		teleporting[p] = true
		if ctx.Journey then
			ctx.Journey.lobbyTeleport(p, joinCode ~= nil)
		end
	end
	task.spawn(function()
		local placeId = ctx.Mode.gamePlaceId()
		local ok, err
		-- Roblox's teleport service fails now and then: one quiet retry before telling anyone
		for attempt = 1, 2 do
			ok, err = pcall(function()
				if RunService:IsStudio() then
					error("Teleports don't work in a Studio test. Publish, then play in the Roblox app.")
				end
				local here = {}
				for _, p in group do
					if p.Parent then
						table.insert(here, p)
					end
				end
				if #here == 0 then
					return
				end
				local code = joinCode or TeleportService:ReserveServer(placeId)
				pad.LastCode, pad.LastCount = code, #here
				local options = Instance.new("TeleportOptions")
				options.ReservedServerAccessCode = code
				-- (Code and Cap let the game server offer its empty places to the next lobby: MatchService)
				local td: any = { PartySize = #here, Mode = "Game", Code = code, Cap = pad.Size }
				local short = not joinCode and pad.Size > 1 and #here < pad.Size and ctx.Match ~= nil and ctx.Match.listNew ~= nil
					and ctx.Config.Lobby.MatchStrangers == true
				local behind = short and leftBehind(here) or {}
				if #behind > 0 then
					local names = {}
					for i = 1, math.min(2, #behind) do
						table.insert(names, behind[i].DisplayName)
					end
					td.Behind = #behind
					td.BehindNames = table.concat(names, " and ")
				end
				options:SetTeleportData(td)
				TeleportService:TeleportAsync(placeId, here, options)
				-- (a short group to a fresh house: the next lone circle can join them from the start)
				if short then
					task.spawn(ctx.Match.listNew, code, #here)
					local who = here[1].DisplayName .. (#here > 1 and (" and " .. (#here - 1) .. (#here == 2 and " other" or " others")) or "")
					for _, p in behind do
						-- (someone already in a group circle is matched there anyway)
						local inPad = padOf(p)
						if p.Parent and not (inPad and inPad.Size > 1) then
							ctx.Remotes.Notify:FireClient(p, who .. " just went into a house with room for you. Press FIND PLAYERS: you'll land with them.", "info")
						end
					end
				end
			end)
			if ok or RunService:IsStudio() then
				break
			end
			task.wait(2)
		end
		if not ok and joinCode then
			-- (the night we tried to join is gone or full: a fresh house instead, straight away)
			for _, p in group do
				teleporting[p] = nil
			end
			pad.Teleporting = false
			teleportGroup(pad, group)
			return
		elseif not ok then
			warn("[Lobby] teleport failed: " .. tostring(err))
			for _, p in group do
				teleporting[p] = nil
				if p.Parent then
					ctx.Remotes.Notify:FireClient(p, RunService:IsStudio() and tostring(err) or "Couldn't reach the house. Step back into a circle to try again.", "danger")
				end
			end
			pad.Teleporting = false
			pad.CountdownEnd = nil
			pad.CooldownUntil = os.clock() + 8
		else
			-- if they're somehow still here a while later, free the circle
			task.delay(30, function()
				pad.Teleporting = false
				for _, p in group do
					teleporting[p] = nil
				end
			end)
		end
	end)
end

-- a character's collision group (Queued: the circle's walls hold it in)
setGroup = function(char: Model?, group: string)
	if not char or char:GetAttribute("CollisionGroup") == group then
		return
	end
	char:SetAttribute("CollisionGroup", group)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			pcall(function()
				d.CollisionGroup = group
			end)
		end
	end
end
LobbyServer._setGroup = setGroup -- (tests)

-- queued: walls hold you in; and if you're somehow outside (a respawn, a fling), you're put back
holdIn = function(p: Player, pad, root: BasePart, queued: boolean)
	setGroup(p.Character, "Queued")
	if queued and not pad.Teleporting then
		local d = root.Position - pad.Center
		if V(d.X, 0, d.Z).Magnitude > HOLD_RADIUS or math.abs(d.Y) >= 8 then
			local a = math.random() * math.pi * 2
			-- (moving the root part carries the whole character)
			root.CFrame = CFrame.new(pad.Center + V(math.cos(a) * 2, 3.2, math.sin(a) * 2))
			if ctx.Journey and ctx.Journey.lobbyMark then
				ctx.Journey.lobbyMark(p, "Off")
			end
		end
	end
end

local function tick()
	local now = os.clock()
	for _, pad in pads do
		-- the group it sent off has left the server: the circle is free again right away
		if pad.Teleporting and pad.Group then
			local still = false
			for _, p in pad.Group do
				if p.Parent then
					still = true
				end
			end
			if not still then
				pad.Teleporting = false
				pad.Group = nil
			end
		end
		-- who is standing on it; anyone already queued here stays queued until they press LEAVE (or go)
		local inside = {}
		for _, p in Players:GetPlayers() do
			local root = ctx.Util.getRoot(p)
			if root and not teleporting[p] and not (leftAt[p] and now - leftAt[p] < 1.5) then
				local d = root.Position - pad.Center
				local queued = table.find(pad.Members, p) ~= nil
				if queued or (V(d.X, 0, d.Z).Magnitude <= PAD_RADIUS and math.abs(d.Y) < 8) then
					inside[p] = true
					holdIn(p, pad, root, queued)
				end
			end
		end
		-- keep queue order: people already queued stay ahead of newcomers
		local members = {}
		for _, p in pad.Members do
			if inside[p] or (pad.Teleporting and teleporting[p]) then
				table.insert(members, p)
				inside[p] = nil
			end
		end
		for p in inside do
			if not padOf(p) or padOf(p) == pad then
				table.insert(members, p)
			end
		end
		pad.Members = members

		local counted = math.min(#members, pad.Size)
		-- every circle: a 15 s countdown from the moment someone steps in, down to 5 s once it's full (v159);
		-- at 0 it goes with whoever's on it (the owner's rule: no waiting for players)
		local L = ctx.Config.Lobby
		if counted == 0 or pad.Teleporting then
			pad.CountdownEnd = nil
		elseif now >= pad.CooldownUntil then
			if not pad.CountdownEnd then
				pad.CountdownEnd = now + (L.Countdown or 15)
			end
			if counted >= pad.Size then
				pad.CountdownEnd = math.min(pad.CountdownEnd, now + (L.FullCountdown or 5))
			end
		end
		pad.Short = counted < pad.Size
		if pad.Teleporting then
			pad.Status.Text = "Heading to 14 Alder Lane..."
		elseif pad.CountdownEnd then
			local left = math.max(0, math.ceil(pad.CountdownEnd - now))
			local who = nameList(members)
			pad.Status.Text = "Starting in " .. left .. "..." .. (who and ("  ·  " .. who) or "")
			if now >= pad.CountdownEnd and not pad.Matching then
				local group = {}
				for i = 1, counted do
					table.insert(group, members[i])
				end
				if pad.Size > 1 and ctx.Match and L.MatchStrangers then
					-- a group night that started short and has room for them all first (MatchService): a
					-- lone player there gets company, and a bigger group abandons far less often (v150: off,
					-- players found strangers joining at random annoying)
					pad.Matching = true
					task.spawn(function()
						local code = findWithin(#group, MATCH_WAIT, group)
						pad.Matching = false
						if not pad.Teleporting then
							if code then
								pad.Status.Text = "Joining a night that's under way..."
							end
							teleportGroup(pad, group, code)
						end
					end)
				else
					teleportGroup(pad, group)
				end
			end
		else
			pad.Status.Text = "Step in to queue"
		end
		pad.Count.Text = counted .. " / " .. pad.Size
		local glow = counted > 0 and 0 or 0.3
		if pad.Segments[1].Transparency ~= glow then
			for _, seg in pad.Segments do
				seg.Transparency = glow
			end
		end

		for i, p in members do
			local status
			if pad.Teleporting then
				status = "Teleporting"
			elseif i > pad.Size then
				status = "Full"
			elseif pad.CountdownEnd then
				status = "Starting"
			else
				status = "Waiting"
			end
			send(p, {
				Size = pad.Size,
				Count = counted,
				Countdown = pad.CountdownEnd and math.max(0, math.ceil(pad.CountdownEnd - now)) or nil,
				Status = status,
				Short = pad.Short or nil,
				Names = nameList(members, p), -- (v160: who else is on it)
			})
		end
	end
	for _, p in Players:GetPlayers() do
		if not padOf(p) then
			send(p, nil)
		end
	end
end

---------------------------------------------------------------------------
function LobbyServer.run(c)
	ctx = c
	local root = Instance.new("Folder")
	root.Name = "Lobby"
	root.Parent = workspace
	build(root)
	-- (v172) the winter event: snow, lights, the big tree and its present a day
	require(script.Parent.Parent.Services.WinterService).lobby(ctx, root, ORIGIN)
	-- (v185) the houses in real clapboard
	require(script.Parent.Parent.World.Grain).watch(root)

	-- now and then a light comes on in the dark upstairs window, and someone is standing in it
	if haunt then
		local h = haunt
		local dark = { Color = h.Glass.Color, Material = h.Glass.Material }
		local light = Instance.new("PointLight")
		light.Range = 9
		light.Brightness = 0
		light.Color = h.Lit
		light.Parent = h.Glass
		local function show(on: boolean)
			h.Glass.Material = on and Enum.Material.Neon or dark.Material
			h.Glass.Color = on and h.Lit or dark.Color
			light.Brightness = on and 0.8 or 0
		end
		task.spawn(function()
			while root.Parent do
				task.wait(35 + math.random() * 40)
				-- the light flickers on...
				for _ = 1, 2 do
					show(true)
					task.wait(0.07)
					show(false)
					task.wait(0.12)
				end
				show(true)
				task.wait(0.4)
				-- ...and he's there
				for _, f in h.Figure do
					f.Transparency = 0
				end
				task.wait(1.8 + math.random())
				for _, f in h.Figure do
					f.Transparency = 1
				end
				task.wait(0.25)
				show(false)
			end
		end)
	end

	local function setup(player: Player)
		if ctx.Telemetry then
			ctx.Telemetry.onboard(player, 1)
		end
		-- third person here; the house itself is first person
		player.CameraMode = Enum.CameraMode.Classic
		-- a minimum zoom forces the camera out behind the character (the game itself is first person); the client lowers it a
		-- moment later so you can zoom right in (v166, LobbyHub)
		player.CameraMaxZoomDistance = 22
		player.CameraMinZoomDistance = 9
		player.CharacterAdded:Connect(function(char)
			local hum = char:WaitForChild("Humanoid") :: Humanoid
			hum.WalkSpeed = 16
			-- everyone carries their flashlight out here, in the colour they've picked (so you can
			-- see it, and show it off)
			task.spawn(function()
				local head = char:WaitForChild("Head", 10) :: BasePart?
				if not head then
					return
				end
				local mount = Instance.new("Attachment")
				mount.Name = "FlashlightMount"
				mount.Position = Vector3.new(0.4, -0.3, -0.6)
				mount.Orientation = Vector3.new(-12, 0, 0)
				mount.Parent = head
				local light = Instance.new("SpotLight")
				light.Name = "Flashlight"
				light.Face = Enum.NormalId.Front
				light.Range = 40
				light.Angle = 45
				light.Brightness = 2.6
				light.Shadows = false
				light.Parent = mount
				local function tint()
					local c = player:GetAttribute("StatBeamColor")
					light.Color = typeof(c) == "Color3" and c or Color3.fromRGB(255, 244, 222)
				end
				tint()
				local conn = player:GetAttributeChangedSignal("StatBeamColor"):Connect(tint)
				char.Destroying:Connect(function()
					conn:Disconnect()
				end)
			end)
			task.defer(function()
				char:PivotTo(spawnCF * CFrame.new(math.random(-4, 4), 0, math.random(-2, 2)))
			end)
		end)
	end
	-- straight into a night's server, no circles: an invite into a friend's night (its house's code rides
	-- in the invite: Social.invite), or (v124) JOIN on a friend's house the lobby found (Match.friendHouse)
	local function sendTo(player: Player, code: string, note: string)
		teleporting[player] = true
		ctx.Remotes.Notify:FireClient(player, note, "info")
		if ctx.Journey then
			ctx.Journey.lobbyTeleport(player, true)
		end
		task.spawn(function()
			local done = false
			for _ = 1, 2 do
				done = pcall(function()
					if RunService:IsStudio() then
						error("no teleports in Studio")
					end
					local options = Instance.new("TeleportOptions")
					options.ReservedServerAccessCode = code
					options:SetTeleportData({ PartySize = 1, Mode = "Game", Code = code, Invited = true })
					TeleportService:TeleportAsync(ctx.Mode.gamePlaceId(), { player }, options)
				end)
				if done then
					break
				end
				task.wait(2)
			end
			if not done and player.Parent then
				teleporting[player] = nil
				ctx.Remotes.Notify:FireClient(player, "That night has ended. Step into a circle to start your own.", "info")
			end
		end)
	end
	local function invited(player: Player)
		local ok, data = pcall(function()
			return player:GetJoinData()
		end)
		local launch = ok and data and data.LaunchData
		local code = type(launch) == "string" and string.match(launch, "^night:(.+)$")
		if not code then
			return
		end
		sendTo(player, code, "Joining your friend's night...")
	end
	LobbyServer._invited = invited -- (tests)
	for _, p in Players:GetPlayers() do
		setup(p)
		task.spawn(invited, p)
	end
	Players.PlayerAdded:Connect(setup)
	Players.PlayerAdded:Connect(invited)
	Players.PlayerRemoving:Connect(function(p)
		teleporting[p] = nil
		lastSent[p] = nil
	end)

	-- (v124) friends find each other: a Roblox friend's house that can still take you is offered as
	-- JOIN ▶ (client Social), and that house is told you're here (MatchService). The v121-122 logs: 33 of
	-- 36 first-nighters who left a night in its first 30 s came straight back to the lobby, sent ahead by
	-- a circle's countdown before their friend arrived.
	local friendCode: { [Player]: string? } = {}
	local friendName: { [Player]: string? } = {}
	local function friendCheck(p: Player)
		if teleporting[p] or not (ctx.Match and ctx.Match.friendHouse) then
			return
		end
		local c, name = ctx.Match.friendHouse(p)
		if c and c ~= friendCode[p] and ctx.Journey and ctx.Journey.lobbyMark then
			ctx.Journey.lobbyMark(p, "FriendSeen")
		end
		friendCode[p] = c
		friendName[p] = name
		p:SetAttribute("FriendHouse", name)
		if c then
			ctx.Match.friendSeen(c, p.DisplayName)
		end
	end
	LobbyServer._friendCheck = friendCheck -- (tests)
	task.spawn(function()
		while root.Parent do
			for _, p in Players:GetPlayers() do
				task.spawn(friendCheck, p)
			end
			task.wait(5)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		friendCode[p] = nil
		friendName[p] = nil
		if ctx.Match and ctx.Match.forget then
			ctx.Match.forget(p)
		end
	end)
	ctx.Remotes.JoinFriend.OnServerEvent:Connect(function(player)
		local c = friendCode[player]
		if not c or teleporting[player] then
			return
		end
		-- (off any circle first: this isn't that circle's night)
		local pad = padOf(player)
		if pad then
			table.remove(pad.Members, table.find(pad.Members, player))
			setGroup(player.Character, "Default")
		end
		if ctx.Journey and ctx.Journey.lobbyMark then
			ctx.Journey.lobbyMark(player, "FriendJoin")
		end
		ctx.Match.friendSeen(c, player.DisplayName, true)
		player:SetAttribute("FriendHouse", nil)
		sendTo(player, c, "Joining " .. (friendName[player] or "your friend") .. "...")
	end)

	-- one-tap queueing (phones): put the player in the right circle
	ctx.Remotes.QuickPlay.OnServerEvent:Connect(function(player, kind)
		if teleporting[player] or padOf(player) then
			return
		end
		local char = player.Character
		if not char then
			return
		end
		local target
		if kind == "Solo" then
			for _, pad in pads do
				if pad.Size == 1 and not pad.Teleporting then
					target = pad
				end
			end
		else
			-- the group circle with the most people waiting; when they're all empty, the
			-- smallest one (quickest to fill)
			local best = -math.huge
			for _, pad in pads do
				if pad.Size > 1 and not pad.Teleporting and #pad.Members < pad.Size then
					local score = #pad.Members * 10 - pad.Size
					if score > best then
						best, target = score, pad
					end
				end
			end
		end
		if target then
			local a = math.random() * math.pi * 2
			local root = ctx.Util.getRoot(player)
			if root then
				-- moving the root part carries the whole character
				root.CFrame = CFrame.new(target.Center + V(math.cos(a) * 2, 3.2, math.sin(a) * 2))
			end
		else
			ctx.Remotes.Notify:FireClient(player, "Every circle is busy. Try again in a moment.", "info")
		end
	end)
	-- LEAVE: the only way out of a circle once you're in it
	ctx.Remotes.LeaveQueue.OnServerEvent:Connect(function(player)
		if teleporting[player] then
			return
		end
		local pad = padOf(player)
		if not pad then
			return
		end
		table.remove(pad.Members, table.find(pad.Members, player))
		leftAt[player] = os.clock()
		setGroup(player.Character, "Default")
		local root = ctx.Util.getRoot(player)
		if root then
			-- (just outside, in front of the circle, facing the house)
			root.CFrame = CFrame.lookAt(pad.Center + V(0, 3.2, PAD_RADIUS + 3.5), pad.Center + V(0, 3.2, -10))
		end
		if ctx.Journey and ctx.Journey.lobbyMark then
			ctx.Journey.lobbyMark(player, "Leave")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		leftAt[player] = nil
	end)
	-- (v107) a teleport that fails on the way: one quiet retry into the same house (the rest of the
	-- group is probably there already), then a fresh one; only then is the player told
	local retried: { [Player]: number } = {}
	TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		warn("[Lobby] TeleportInitFailed " .. player.Name .. ": " .. tostring(message))
		if ctx.Journey and ctx.Journey.lobbyMark then
			ctx.Journey.lobbyMark(player, "TpFail")
		end
		local n = (retried[player] or 0) + 1
		retried[player] = n
		local code = nil
		for _, pad in pads do
			if pad.Group and table.find(pad.Group, player) then
				code = pad.LastCode
			end
		end
		if n <= 2 and player.Parent and not RunService:IsStudio() then
			task.delay(1.5, function()
				if not player.Parent then
					return
				end
				local ok = pcall(function()
					local options = Instance.new("TeleportOptions")
					options.ReservedServerAccessCode = (n == 1 and code) or TeleportService:ReserveServer(ctx.Mode.gamePlaceId())
					options:SetTeleportData({ PartySize = 1, Mode = "Game", Code = options.ReservedServerAccessCode, Cap = 1 })
					TeleportService:TeleportAsync(ctx.Mode.gamePlaceId(), { player }, options)
				end)
				if not ok then
					teleporting[player] = nil
					ctx.Remotes.Notify:FireClient(player, "Couldn't reach the house. Step back into a circle to try again.", "danger")
				end
			end)
			return
		end
		teleporting[player] = nil
		if player.Parent then
			ctx.Remotes.Notify:FireClient(player, "Couldn't reach the house. Step back into a circle to try again.", "danger")
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		retried[p] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local ok, err = pcall(tick)
		if not ok then
			warn("[Lobby] " .. tostring(err))
		end
	end)
	print("[HomeAlone] lobby ready")
end

return LobbyServer
