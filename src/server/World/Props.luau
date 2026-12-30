--[[
	Props — swaps some of the hand-built small props for nicer free models from the Creator Store.

	The level is built from parts first (Kit), so everything works even if a model can't load.
	Then, in the background, each placeholder model with a name listed below gets the Creator
	Store model loaded into it (AssetService:LoadAssetAsync, allowed by the place setting
	AllowInsertFreeAssets, see tools/place_flags.py), scaled to fit the placeholder's size and
	sat on the same spot. The placeholder's own parts turn invisible but stay, so prompts,
	lights and particles on them keep working.

	Every model is stripped of scripts, sounds and physics before use.
]]

local AssetService = game:GetService("AssetService")

local Props = {}

-- placeholder model name -> Creator Store model (free, public)
Props.Models = {
	PopcornBowl = 5500390682, -- "Bowl of Popcorn" (NightBawnana)
	BrokenPlate = 105938394147326, -- "Broken Plate 2" (Mental_Name)
	Plate = 8279305093, -- "Dinner Plate" (5vx7)
	Mug = 90427741343379, -- a mug with a hot drink
	FruitBowl = 16177301112, -- wooden bowl of fruit
	Pumpkin = 11600489662, -- a plain pumpkin
	Flowers = 5675479692, -- pink flowers in a white vase
	Kettle = 17604332991, -- stovetop kettle
	-- furniture (front = -Z after Yaw; checked with tools/assets/preview.mjs and stage.mjs)
	Sofa = { Id = 11290198233, Yaw = 0 }, -- "Couch (Old Sofa)": a patterned three-seater, cushions
	DenSofa = { Id = 14393549681, Yaw = 0, Fit = "width" }, -- "Realistic Sofa": worn brown leather, taped up (a two-seater: as wide as the old one)
	Armchair = { Id = 11213986020, Yaw = 180 }, -- "Regal_Chair": a wingback (built facing +Z)
	Bookcase = { Id = 9914694425, Yaw = 0, Stretch = true }, -- (v179: the office's old books: the painted ones looked like toys)
	KidBookcase = { Id = 15077805709, Yaw = 0, Fit = "width", Back = true }, -- "Bookshelf (For Libraries)": painted books, four shelves (Jamie's)
	OldDoll = { Id = 127123980793521, Yaw = 0 }, -- a grimy old doll, hair over its face [19,460]
	OfficeBookcase = { Id = 9914694425, Yaw = 0, Fit = "width", Back = true }, -- "Bookshelf (With Books)": tall, two columns of old books
	DiningChair = { Id = 17056776920, Yaw = 180 }, -- "Wooden Chair (Doors)" (built facing +Z)
	DadChair = { Id = 17056797478, Yaw = 180 }, -- "Office Chair (Doors)": old leather, swivel (built facing +Z)
	Plant_tree = { Id = 8704290264, Yaw = 0 }, -- a palm in a clay pot
	Plant_leafy = { Id = 14278794019, Yaw = 0 }, -- a monstera on a wooden stand
	Plant_snake = { Id = 10508319719, Yaw = 0 }, -- a spiky dracaena in a tall white pot
	-- (v90, the looks pass: checked with preview.mjs, inspected for scripts and private meshes)
	Washer = { Id = 2106113027, Yaw = 0 }, -- "Wash Machine" (StarModelX): white front-loader, round glass door
	Dryer = { Id = 2106113027, Yaw = 0 }, -- (the same, as its pair)
	FloorLamp = { Id = 4128475322, Yaw = 0 }, -- "Old Floor Lamp (Mesh)": brass stand, pleated shade
	Stool = { Id = 13001590550, Yaw = 0 }, -- "Bar Chair Stool": black seat on a chrome stem
	WaterHeater = { Id = 1037614531, Yaw = 0 }, -- "Electric Water Heater": white tank, copper pipes
	Guitar = { Id = 1491240459, Yaw = 180 }, -- "Acoustic Guitar Mesh" (v153: Yaw 0 showed its back to the room: the owner's screenshot)
	-- (the dressing pass, World/Dress: inspected for scripts, one mesh or a few plain parts each)
	Toaster = 12981691084, -- a brushed-steel two-slot toaster (one mesh)
	KnifeBlock = 15764570325, -- "Knife block thing": a wooden block, three handles
	PaperTowels = 5516760880, -- a roll on a wooden stand
	CoffeeMaker = 85020801176631, -- "coffee_maker": black drip machine, steel carafe
	LaundryBasket = { Id = 13443196851, Yaw = 0 }, -- a white plastic laundry basket (one mesh)
	Tipi = { Id = 12553825132, Yaw = 0 }, -- "OpenTipi": a canvas play tent on poles
	RockingHorse = { Id = 5674846912, Yaw = 0 }, -- "rocking horse_01": a wooden rocking horse (one mesh)
	TeaSet = { Id = 5390429524, Yaw = 0, MeshOnly = true }, -- a white teapot and three cups [10,608] (v179: the strawberry one was 83,000 triangles)
	TeddyPink = 8820218869, -- "Stuffed Toy Teddy Bear" in a pink dress
	TeddyBrown = 4919878545, -- a brown teddy bear
	Cooler = { Id = 5221805197, Yaw = 0 }, -- "Camping Cooler": red with a white lid
	-- (v146, the owner: "the models are still blocky/squares. Make them proper models") furniture other things stand on,
	-- stretched to its placeholder's box (Stretch) so the lamps, plates and mugs on it and the space under it stay put
	Nightstand = { Id = 4639962356, Yaw = 180, Stretch = true }, -- a mesh nightstand, three drawers (built facing +Z)
	Dresser = { Id = 15306056862, Yaw = 0, Stretch = true }, -- an old carved chest of drawers (mesh; its drawer rig stripped)
	CoffeeTable = { Id = 56449842, Yaw = 0, Stretch = true }, -- a low wooden coffee table with a shelf
	DiningTable = { Id = 14123656458, Yaw = 90, Stretch = true }, -- "Dining Table": turned legs, plank top (mesh; long along Z)
	Desk = { Id = 14931952518, Yaw = 0, Stretch = true }, -- a wooden desk, a pedestal of drawers, open knee space
	ConsoleTable = { Id = 5801579726, Yaw = 90, Stretch = true }, -- "Antique Table": turned legs, a drawer (mesh; long along Z)
	MediaConsole = { Id = 14443577919, Yaw = 0, Stretch = true }, -- "TVstand": mid-century, open shelves, tapered legs (one mesh)
	SideTable = { Id = 12969071665, Yaw = 0, Stretch = true }, -- "End Table": round, carved legs, a shelf (mesh)
	Toilet = { Id = 11456534986, Yaw = 0 }, -- "Meshes/toilet": a white porcelain toilet (one mesh; its spinning-gag movers stripped)
	Chair = { Id = 17056776920, Yaw = 180 }, -- (the same wooden chair as the dining chairs)
	OfficeChair = { Id = 17056797478, Yaw = 180 }, -- (Jamie's desk chair: the same as Dad's)
	-- (v172, the winter event: World/Frost)
	ChristmasTree = { Id = 8348481002, Yaw = 0 }, -- "Christmas tree": a real-looking fir, baubles, lights, a star, presents in front (its script stripped)
	-- (v184, the lobby's pass stands: World/PassStands)
	PassTaser = { Id = 8567261803, Yaw = 0 }, -- "Taser": a yellow X26, its barrel to -Z
	PassRocket = { Id = 145390525, Yaw = 0 }, -- "A Bazooka/Rocket Launcher": an RPG-7 lying along X
	PassCrown = { Id = 119918889816166, Yaw = 0 }, -- "Gold Crown"
	Snowman = { Id = 11901972106, Yaw = 180 }, -- "Snowman Mesh": lumpy, a red scarf, a battered top hat (built facing +Z)
	Wreath = { Id = 574828008, Yaw = 0 }, -- a green wreath, baubles, a red bow (one mesh)
	Present1 = { Id = 190791868, Yaw = 0 }, -- gingerbread wrapping, a red bow (one mesh each)
	Present2 = { Id = 334718293, Yaw = 0 }, -- red and green stripes
	Present3 = { Id = 6004679536, Yaw = 0 }, -- silver with gold stars
	-- (v177) bare winter trees, one mesh each; Base: where the trunk stands in the model's box (it leans: parts of its width / depth
	-- from the middle), put on the spot the tree was planted
	TreeGnarled = { Id = 9728467356, Yaw = 0, Fit = "height", Base = { 0.149, -0.052 } }, -- "Dead Forest Tree": a crooked trunk, clawing branches
	TreeTall = { Id = 12382391273, Yaw = 0, Fit = "height", Base = { 0.026, -0.046 } }, -- a tall thin one
	-- (v177) cars: every one was built of boxes. 140 to 5,000 triangles each (one with 104,000 was turned down: phones), no scripts in any; Fit "depth": as long as ours
	FamilyCar = { Id = 126948462715684, Yaw = 90, Fit = "depth" }, -- "Red Car": a burgundy family sedan (built facing +X)
	GreenCar = { Id = 1972486675, Yaw = 0, Fit = "depth" }, -- "Robloxian 3000": a sage-green 1930s saloon, spare wheel on its back (one mesh)
	BlueCar = { Id = 1972485322, Yaw = 180, Fit = "depth" }, -- "Robloxian model T": its slate-blue sister, a cloth roof (one mesh; built facing +Z)
	Van = { Id = 132238843192358, Yaw = -90, Fit = "depth" }, -- "White Van": a weathered gray step van (one mesh; built facing -X)
	PoliceCar = { Id = 9059477172, Yaw = 0, Fit = "depth" }, -- "Ford Crown Victoria (Police)": black and white, push bar, roof lights
	-- (v179, the refit: World/Refit; triangles in brackets)
	UprightPiano = { Id = 6909948137, Yaw = 0, Stretch = true }, -- an old walnut upright [2,154]
	Bathtub = { Id = 976268856, Yaw = 0, Fit = "width" }, -- a white clawfoot tub, gold feet and taps [1,722]
	Boiler = { Id = 9406945411, Yaw = 90, Stretch = true }, -- "Relay": a cast-iron furnace on a stone foot (built facing +X) [7,580]
	Bicycle = { Id = 10669419850, Yaw = 0, Fit = "depth" }, -- "fahrrad": an old green city bicycle [4,970]
	PoolTable = { Id = 9856376945, Yaw = 0 }, -- a pool table, the balls racked, cues against it [600]
	SheetedFurniture = { Id = 8222038485, Yaw = 180 }, -- something long under a brown cloth [677]
	DrapedTable = { Id = 15810242699, Yaw = 0 }, -- a round table under a white sheet [2,048]
	Gramophone = { Id = 14496845040, Yaw = 0 }, -- a wooden horn [4,752]
	SteamerTrunk = { Id = 12656385680, Yaw = 90, Stretch = true }, -- (built facing +X) [2,800]
	Mannequin = { Id = 71710150759107, Yaw = 0 }, -- a white dress form on a turned stand [6,000]
	MannequinBlack = { Id = 128678261152647, Yaw = 0 }, -- [6,000]
	Typewriter = { Id = 15220997208, Yaw = 180 }, -- a sheet in it (built facing +Z) [1,985]
	Globe = { Id = 2545440762, Yaw = 0 }, -- [1,504]
	DeerHead = { Id = 7969827411, Yaw = -90, Back = true, MeshOnly = true }, -- mounted on a shield [1,046]
	OldRadio = { Id = 2545482985, Yaw = -135 }, -- a green valve radio (built turned) [470]
	BirdCage = { Id = 13074571925, Yaw = 0 }, -- an empty wire birdcage [1,153]
	Wheelchair = { Id = 14990822577, Yaw = 0 }, -- [6,640]
	StandingMirror = { Id = 492910277, Yaw = 0 }, -- a cheval mirror [336]
	Radiator = { Id = 8465818614, Yaw = 0 }, -- a cast-iron radiator [3,264]
	MarbleBust = { Id = 1638790660, Yaw = 180 }, -- a young man's head in marble (built facing +Z) [8,752]
	HatStand = { Id = 135220968239005, Yaw = 0 }, -- [7,282]
	Crates = { Id = 137577456185908, Yaw = 0, Stretch = true }, -- five dark wooden crates (long along Z) [540]
	SewingMachine = { Id = 2036235415, Yaw = 0 }, -- a white Singer [312]
	GasGrill = { Id = 8222521613, Yaw = 0 }, -- a black barbecue on wheels [612]
	OldCouch = { Id = 14393549681, Yaw = 0, Fit = "width" }, -- (the cellar's: the den's leather sofa, worse for wear)
	Loveseat = { Id = 14393549681, Yaw = 0, Fit = "width" }, -- (Dad's office loveseat: the den's leather sofa)
}

-- flat things are fitted by their width only (a scattered heap of shards is only a few
-- hundredths of a stud tall)
local FLAT = { BrokenPlate = true, Plate = true }
-- the floors' tops (World/Layout.Y): Basement, Ground, Upstairs, Attic
local FLOORS = { -13, 1, 15, 29 }

local cache = {} -- assetId -> Model template | false (failed)
local loading = {} -- assetId -> true while a load is in flight

local STRIP = { "Script", "LocalScript", "ModuleScript", "Sound", "ProximityPrompt", "ClickDetector", "Tool", "Humanoid", "Light", "Constraint", "JointInstance", "WeldConstraint", "BodyMover" }

local function strip(root: Instance)
	for _, d in root:GetDescendants() do
		for _, cls in STRIP do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			d.Massless = true
		end
	end
end

local function template(assetId: number): Model?
	if cache[assetId] ~= nil then
		return cache[assetId] or nil
	end
	while loading[assetId] do
		task.wait(0.2)
	end
	if cache[assetId] ~= nil then
		return cache[assetId] or nil
	end
	loading[assetId] = true
	local ok, container = pcall(function()
		return (AssetService :: any):LoadAssetAsync(assetId)
	end)
	loading[assetId] = nil
	if not ok or not container then
		cache[assetId] = false
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Prop" .. assetId
	for _, c in (container :: Instance):GetChildren() do
		c.Parent = model
	end
	strip(model)
	local parts = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	if parts == 0 then
		cache[assetId] = false
		return nil
	end
	cache[assetId] = model
	return model
end

-- put the loaded model where the placeholder is, as big as it is
-- the world-space box around a model's visible parts (min corner, max corner)
local function worldBox(model: Instance): (Vector3?, Vector3?)
	local mn, mx
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			local cf, sz = d.CFrame, d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz2 in { -1, 1 } do
						local p = cf:PointToWorldSpace(Vector3.new(sx * sz.X, sy * sz.Y, sz2 * sz.Z))
						mn = mn and mn:Min(p) or p
						mx = mx and mx:Max(p) or p
					end
				end
			end
		end
	end
	return mn, mx
end

-- (v145: no settle() any more. It probed the model's lowest point with 5 rays up through the middle of its
-- footprint and the surface under it with one ray down; but the rays up hit a chair's seat or a sofa's base instead
-- of its legs, and the ray down only meets CanQuery parts (colliders, the structure), never the visible table top a
-- mug stands on. So dining chairs sank 1.3 studs into the floor, armchairs, bookcases, the monsteras and the rocking
-- horse half a stud, the teddies and two mugs floated. Step 3 already stands every model's box on its placeholder's
-- base, which is where the placeholder was built to rest: tools/assets/settle_check.mjs replays this for every prop.)

-- the box around a model's visible parts in a frame's own axes (min, max)
local function localBox(model: Instance, frame: CFrame): (Vector3?, Vector3?)
	local mn, mx
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 and not d:GetAttribute("PropKeep") then
			local cf, sz = d.CFrame, d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz2 in { -1, 1 } do
						local p = frame:PointToObjectSpace(cf:PointToWorldSpace(Vector3.new(sx * sz.X, sy * sz.Y, sz2 * sz.Z)))
						mn = mn and mn:Min(p) or p
						mx = mx and mx:Max(p) or p
					end
				end
			end
		end
	end
	return mn, mx
end
Props._localBox = localBox

-- (v146) fill the box pmn..pmx (in frame's axes) with the model: per-axis scale about the box centres. A part's size grows
-- along its own axes by how much those axes point along each of the frame's (exact for parts square to the frame)
function Props.stretch(prop: Instance, frame: CFrame, pmn: Vector3, pmx: Vector3)
	local lmn, lmx = localBox(prop, frame)
	if not lmn or not lmx then
		return
	end
	local function ratio(a: number, b: number): number
		return math.clamp(a / math.max(b, 0.01), 0.4, 2.5)
	end
	local r = Vector3.new(ratio(pmx.X - pmn.X, lmx.X - lmn.X), ratio(pmx.Y - pmn.Y, lmx.Y - lmn.Y), ratio(pmx.Z - pmn.Z, lmx.Z - lmn.Z))
	local lc, tc = (lmn + lmx) / 2, (pmn + pmx) / 2
	local function along(v: Vector3): number
		return math.sqrt((v.X * r.X) ^ 2 + (v.Y * r.Y) ^ 2 + (v.Z * r.Z) ^ 2)
	end
	for _, d in prop:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = frame:ToObjectSpace(d.CFrame)
			local rot = rel.Rotation
			local f = Vector3.new(along(rot.RightVector), along(rot.UpVector), along(-rot.LookVector))
			local pos = tc + (rel.Position - lc) * r
			d.Size = d.Size * f
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			if mesh then
				mesh.Scale = mesh.Scale * f
				mesh.Offset = mesh.Offset * f
			end
			d.CFrame = frame * CFrame.new(pos) * rot
		end
	end
end

-- Props.Models entries: an asset id, or { Id, Yaw = degrees (turns the model about the vertical
-- so its front faces -Z, the way our furniture faces), Fit = "inside" (default: as big as fits
-- inside the placeholder's box) | "width" (as wide as the placeholder, height allowed 25% over) | "height" (as tall) | "depth" (as long, front to back),
-- Back = true (its back lines up with the placeholder's back: against a wall, a deeper model
-- reaches into the room instead of into the wall), Stretch = true (v146: then stretched to fill the box exactly) }
local function entryOf(v: any): any
	if type(v) == "number" then
		return { Id = v }
	end
	return v
end

-- Put the loaded model where the placeholder is, in the placeholder's frame. Creators build their
-- models upright in the world but rarely facing a known way, so each entry says how far to turn it
-- (checked with tools/assets/preview.mjs); furniture from Kit carries its frame as its WorldPivot
-- (front = local -Z). Then it's scaled to the placeholder's box and stood on the floor under it.
local function fit(placeholder: Model, raw: any)
	local entry = entryOf(raw)
	local tpl = template(entry.Id)
	if not tpl or not placeholder.Parent or placeholder:GetAttribute("PropSwapped") then
		return
	end
	-- (upright only: its turn about the vertical, from where it looks. Not ToOrientation, whose Y
	-- comes out 0 for a frame turned right round, as (180, 0, 180))
	local pivot = placeholder:GetPivot()
	local look = pivot.LookVector
	local frame = CFrame.new(pivot.Position) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
	local pmn, pmx = localBox(placeholder, frame)
	if not pmn or not pmx then
		return
	end
	-- (v146) a placeholder reaching a little under its floor (World/Depth pushes faces that sit on the floor down a few
	-- hundredths each time they fight; the office desk's went 0.18 under) would sink its model by as much: its base is
	-- the floor
	local baseY = pivot.Position.Y + pmn.Y
	for _, fy in FLOORS do
		if baseY < fy and baseY > fy - 0.3 then
			pmn = Vector3.new(pmn.X, fy - pivot.Position.Y, pmn.Z)
		end
	end
	local psize = pmx - pmn
	local prop = tpl:Clone()
	prop.Name = "Prop"
	-- (v179, MeshOnly) only the model's meshes: a stand or a box its maker built round it from plain parts goes
	if entry.MeshOnly then
		for _, d in prop:GetDescendants() do
			if d:IsA("BasePart") and not d:IsA("MeshPart") and not d:FindFirstChildWhichIsA("SpecialMesh") then
				d:Destroy()
			end
		end
	end
	-- furniture casts shadows like the house around it (the small things on tables don't need to:
	-- without them, a sofa looked pasted on under the Future lighting)
	if type(raw) == "table" then
		for _, d in prop:GetDescendants() do
			if d:IsA("BasePart") then
				d.CastShadow = true
			end
		end
	end
	-- 1. turn it about its own centre so its front faces -Z
	local bmn, bmx = worldBox(prop)
	if not bmn or not bmx then
		prop:Destroy()
		return
	end
	prop.WorldPivot = CFrame.new((bmn + bmx) / 2)
	prop:PivotTo(prop.WorldPivot * CFrame.Angles(0, math.rad(entry.Yaw or 0), 0))
	bmn, bmx = worldBox(prop)
	if not bmn or not bmx then
		prop:Destroy()
		return
	end
	prop.WorldPivot = CFrame.new((bmn + bmx) / 2)
	local bsize = bmx - bmn
	-- 2. its size
	local rx, ry, rz = psize.X / math.max(bsize.X, 0.01), psize.Y / math.max(bsize.Y, 0.01), psize.Z / math.max(bsize.Z, 0.01)
	local s
	if FLAT[placeholder.Name] then
		s = math.max(rx, rz)
	elseif entry.Fit == "width" then
		s = math.min(rx, ry * 1.25)
	elseif entry.Fit == "height" then
		s = ry
	elseif entry.Fit == "depth" then
		s = rz
	else
		s = math.min(rx, ry, rz)
	end
	s = math.clamp(s, 0.02, 50)
	pcall(function()
		prop:ScaleTo(prop:GetScale() * s)
	end)
	local nmn, nmx = worldBox(prop)
	local h = (nmn and nmx) and (nmx.Y - nmn.Y) or bsize.Y * s
	-- 3. in the placeholder's frame: centred on its footprint, standing on its base
	local c = (pmn + pmx) / 2
	local cz = c.Z
	if entry.Back then
		local lmn, lmx = localBox(prop, prop.WorldPivot)
		local d = (lmn and lmx) and (lmx.Z - lmn.Z) or bsize.Z * s
		cz = pmx.Z - d / 2
	end
	local cx = c.X
	if entry.Base then
		local lmn, lmx = localBox(prop, prop.WorldPivot)
		if lmn and lmx then
			cx, cz = -entry.Base[1] * (lmx.X - lmn.X), -entry.Base[2] * (lmx.Z - lmn.Z)
		end
	end
	local at = frame:PointToWorldSpace(Vector3.new(cx, pmn.Y + h / 2, cz))
	prop:PivotTo(CFrame.new(at) * frame.Rotation)
	-- 4. (v146, Stretch = true) furniture other things stand on or that players hide under: stretched to fill the
	-- placeholder's box exactly (each axis on its own), so its top is where the lamp, the plates, the mug were set and
	-- the space under it is the same. Every part keeps its turn; its size and its place scale along the frame's axes.
	if entry.Stretch then
		Props.stretch(prop, frame, pmn, pmx)
	end
	for _, d in placeholder:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("PropKeep") then
			continue -- (the pizza car's roof sign, the police car's light bar: still shown, on the model)
		elseif d:IsA("BasePart") then
			d.Transparency = 1
			d.CastShadow = false
		elseif d:IsA("Decal") or d:IsA("Texture") then
			d.Transparency = 1
		end
	end
	placeholder:SetAttribute("PropSwapped", true)
	prop.Parent = placeholder
end
Props._fit = fit

-- Paintings: a canvas part with an "ArtDecal" attribute (World/Finish) gets the decal's picture
local textures = {} -- decal asset id -> image content id | false
local function decalTexture(assetId: number): string?
	if textures[assetId] ~= nil then
		return textures[assetId] or nil
	end
	while loading[assetId] do
		task.wait(0.2)
	end
	if textures[assetId] ~= nil then
		return textures[assetId] or nil
	end
	loading[assetId] = true
	local ok, container = pcall(function()
		return (AssetService :: any):LoadAssetAsync(assetId)
	end)
	loading[assetId] = nil
	local tex = nil
	if ok and container then
		local d = (container :: Instance):FindFirstChildWhichIsA("Decal", true)
		if d and d.Texture ~= "" then
			tex = d.Texture
		end
		(container :: Instance):Destroy()
	end
	textures[assetId] = tex or false
	return tex
end

local function paint(canvas: BasePart)
	-- (a string: numeric attributes can't be trusted to keep every digit of a long asset id)
	local id = tonumber(canvas:GetAttribute("ArtDecal"))
	if not id then
		return
	end
	local tex = decalTexture(id)
	if not tex or not canvas.Parent then
		return
	end
	local face = canvas:GetAttribute("ArtFace")
	local decal = Instance.new("Decal")
	decal.Name = "Art"
	decal.Texture = tex
	decal.Face = (Enum.NormalId :: any)[type(face) == "string" and face or "Front"]
	-- a touch of age on the varnish
	decal.Color3 = Color3.fromRGB(235, 228, 212)
	decal.Parent = canvas
end

local function consider(inst: Instance)
	if inst:IsA("BasePart") and inst:GetAttribute("ArtDecal") then
		task.spawn(paint, inst)
		return
	end
	if inst:IsA("Model") and inst.Name ~= "Prop" and not inst:FindFirstAncestor("Prop") then
		-- (a placement can name its own model: the den's sofa isn't the living room's)
		local key = inst:GetAttribute("PropKey")
		local entry = Props.Models[type(key) == "string" and key or inst.Name]
		if entry then
			task.spawn(fit, inst, entry)
		end
	end
end

-- fetch these entries' models ahead of time (the police car arrives already whole)
function Props.preload(...: string)
	for _, key in { ... } do
		local entry = Props.Models[key]
		if entry then
			task.spawn(template, entryOf(entry).Id)
		end
	end
end

-- just this one thing and what's in it, once (the lobby's Christmas things: nothing else there is swapped)
function Props.swap(root: Instance)
	consider(root)
	for _, d in root:GetDescendants() do
		consider(d)
	end
end

-- swap everything under root now, and anything placed there later (the popcorn on the coffee
-- table, the broken plate on the kitchen floor)
function Props.watch(root: Instance)
	for _, d in root:GetDescendants() do
		consider(d)
	end
	root.DescendantAdded:Connect(function(d)
		-- let the builder finish filling the model first
		task.defer(consider, d)
	end)
end

return Props
