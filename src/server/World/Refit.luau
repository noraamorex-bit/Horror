--[[
	Refit (v179, the owner: "just rework a lot of map and models").
	The rooms that still read as a level: a cellar that was one huge empty floor, a den with nothing behind the sofa,
	an attic of white blocks, bathrooms of boxes. Built after Furnish and Haunt, checked by dress_test like them.

	  • the cellar is a cellar: two rows of wine racks and a larder of old jars standing across the floor in front of
	    the boiler room, so you can't see who's behind them, barrels, crates, dress forms in a corner, a wheelchair
	    pulled up beside the couch to watch the dead TV
	  • the living room: an upright piano (Director.Piano plays it on its own one night)
	  • the den: a pool table under its own lamp
	  • Dad's office: a deer's head over a long table with his globe and typewriter, a gramophone
	  • the front hall: a marble bust at the back; a hat stand by the door with a long black coat and a top hat on it
	    that nobody in the family wears (Refit.uninvited: they're gone once the lights are)
	  • old valve radios (tagged HouseRadio) in the kitchen, the cellar and the attic: dead, until he's near them
	    (client Dread)

	Stand-ins for Creator Store models are thin ghosts of the model's size (Kit.standin): nothing to see if one can't load.
]]

local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)

local Refit = {}

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

local PX, NX, PZ, NZ = V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1)

local function F(x: number, y: number, z: number, dir: Vector3): CFrame
	return CFrame.lookAt(V(x, y, z), V(x + dir.X, y, z + dir.Z))
end

-- the black coat and the top hat on the family's hat stand: his. Gone when he's in the house
function Refit.uninvited(root: Instance)
	local m = root:FindFirstChild("Uninvited", true)
	if m then
		m:Destroy()
	end
end

function Refit.build(ctx, root: Instance): { BasePart }
	local existing = {}
	for _, d in root:GetDescendants() do
		existing[d] = true
	end
	local L = ctx.Layout
	local G, U, BS = L.Y.Ground, L.Y.Upstairs, L.Y.Basement
	local AY = 29.2
	local KM, KC = Kit.M, Kit.C
	local WALNUT = KC.WoodDark
	local OAK = Color3.fromRGB(112, 80, 52)

	local function room(name: string): Instance
		return root:FindFirstChild(name) or root
	end
	local function radio(parent, cf: CFrame)
		local m = Kit.standin(parent, "OldRadio", cf, V(1.5, 0.92, 0.94))
		local p = m:FindFirstChild("OldRadio")
		if p then
			CollectionService:AddTag(p, "HouseRadio")
		end
	end

	---------------------------------------------------------------------------
	-- THE CELLAR
	---------------------------------------------------------------------------
	do
		local base = room("Basement")
		-- two rows across the floor between the stairs and the boiler room
		Kit.wineRack(base, F(-10, BS, 11.6, NZ), 9, 1.7, 7.2, 5)
		Kit.larder(base, F(-12.4, BS, 17.4, NZ), 4.4, 1.5, 7.0, 5)
		Kit.wineRack(base, F(-7.6, BS, 17.4, NZ), 4.8, 1.7, 7.2, 9)
		-- barrels in the corner by the boiler room, one on its side
		Kit.barrel(base, CF(-18.3, BS, 27.9), 3.6, 2.7)
		Kit.barrel(base, CF(-15.6, BS, 27.8), 3.3, 2.5)
		-- crates along the back wall (long along Z in the model: turned)
		local crates = Kit.standin(base, "Crates", F(-1.6, BS, 27.7, PX), V(3.3, 5.0, 9.0))
		Kit.collider(crates, F(-1.6, BS, 27.7, PX) * CF(0, 1.3, 0), V(3.2, 2.6, 8.8))
		Kit.collider(crates, F(-1.6, BS, 27.7, PX) * CF(0, 3.8, 0), V(3.0, 2.4, 5.6))
		-- the dress forms, all facing the stairs
		Kit.standin(base, "Mannequin", F(0.6, BS, -27.9, V(0.3, 0, 1)), V(1.42, 6.6, 1.36), true)
		Kit.standin(base, "MannequinBlack", F(3.0, BS, -28.3, V(0.2, 0, 1)), V(1.64, 6.6, 1.64), true)
		-- a wheelchair beside the couch, turned to the dead TV
		local wc = Kit.standin(base, "Wheelchair", F(-14.6, BS, -5.6, V(0.45, 0, -1)), V(3.0, 3.7, 4.0))
		Kit.collider(wc, F(-14.6, BS, -5.6, V(0.45, 0, -1)) * CF(0, 1.3, 0.2), V(2.4, 2.6, 2.6))
		-- a tall mirror by the bicycle
		Kit.standin(base, "StandingMirror", F(10.7, BS, -18.6, V(-1, 0, 0.12)), V(3.4, 5.7, 0.8), true)
		radio(base, F(-38.5, BS + 3.4, 2.1, PX))
	end

	---------------------------------------------------------------------------
	-- THE LIVING ROOM: the piano, against the kitchen wall beside the arch
	---------------------------------------------------------------------------
	do
		local living = room("Living")
		local pcf = F(-15.6, G, 0.3, NZ)
		local piano = Kit.piano(living, pcf)
		piano:SetAttribute("Piano", true)
		CollectionService:AddTag(piano, "Piano")
		Kit.candelabra(living, pcf * CF(1.7, 4.62, 0.3))
		Kit.photoFrame(living, pcf * CF(-1.6, 4.62, 0.25), 0.9, 0.7, KC.Brass, 91)
		Kit.photoFrame(living, pcf * CF(-0.5, 4.62, 0.3) * ANG(0, rad(12), 0), 0.7, 0.9, WALNUT, 92)
		-- the stool
		local st = Kit.model(living, "PianoStool")
		local scf = pcf * CF(0, 0, -2.75)
		Kit.vcyl(st, "StoolSeat", scf * CF(0, 1.78, 0), 0.22, 1.7, Color3.fromRGB(110, 30, 34), KM.Leather)
		Kit.vcyl(st, "StoolRim", scf * CF(0, 1.62, 0), 0.14, 1.74, WALNUT, KM.Wood)
		Kit.taper(st, "StoolStem", scf * CF(0, 0.25, 0), 1.32, 0.42, 0.26, 3, WALNUT, KM.Wood)
		for k = 0, 2 do
			local a = k / 3 * math.pi * 2 + 0.5
			Kit.box(st, "StoolFoot", scf * ANG(0, a, 0) * CF(0, 0.17, -0.42) * ANG(rad(-14), 0, 0), V(0.18, 0.18, 0.95), WALNUT, KM.Wood)
		end
		Kit.collider(st, scf * CF(0, 0.9, 0), V(1.4, 1.8, 1.4))
	end

	---------------------------------------------------------------------------
	-- THE DEN: a pool table behind the sofa, its lamp over it
	---------------------------------------------------------------------------
	do
		local den = room("Den")
		local tcf = F(24.9, G, 24.6, NZ)
		local t = Kit.standin(den, "PoolTable", tcf, V(7.4, 2.9, 5.2))
		Kit.collider(t, tcf * CF(-0.3, 1.4, 0.1), V(6.6, 2.8, 4.0))
		local GREEN = Color3.fromRGB(24, 66, 46)
		local lm = Kit.model(den, "BilliardLamp")
		local y = G + 7.6
		Kit.box(lm, "LampBar", CF(24.6, y + 0.75, 24.7), V(4.6, 0.12, 0.12), KC.Brass, KM.Metal)
		for _, s in { -1, 1 } do
			local x = 24.6 + s * 1.6
			Kit.box(lm, "LampChain", CF(24.6 + s * 2.1, (y + 0.8 + G + 13) / 2, 24.7), V(0.06, G + 13 - y - 0.8, 0.06), KC.Brass, KM.Metal)
			Kit.taper(lm, "LampShade", CF(x, y - 0.1, 24.7), 0.75, 1.7, 0.3, 6, GREEN, KM.Metal)
			local bulb = Kit.ball(lm, "Bulb", V(x, y + 0.02, 24.7), 0.45, Color3.fromRGB(255, 226, 170), KM.Neon)
			local light
			if s == 1 then
				light = Instance.new("SpotLight")
				light.Face = Enum.NormalId.Bottom
				light.Angle = 110
				light.Range = 14
				light.Brightness = 1.6
				light.Color = Color3.fromRGB(255, 214, 150)
				light.Parent = bulb
			end
			if ctx.Power then
				ctx.Power.registerLight("Den", bulb, light)
			end
		end
	end

	---------------------------------------------------------------------------
	-- DAD'S OFFICE
	---------------------------------------------------------------------------
	do
		local office = room("Office")
		local _, h = Kit.consoleTable(office, F(28.4, G, -11.45, NZ), 5.4, 1.6, WALNUT)
		Kit.standin(office, "Globe", F(26.7, G + h, -11.3, NZ), V(0.8, 2.1, 0.8))
		Kit.standin(office, "Typewriter", F(28.5, G + h, -11.35, NZ), V(1.9, 0.8, 1.45))
		Kit.bookStack(office, F(30.2, G + h, -11.2, NZ), 4, 95)
		-- (his shield is ours: the model's own is a thick box)
		Kit.standin(office, "DeerHead", F(28.4, G + 5.9, -11.72, NZ), V(3.6, 4.2, 2.5))
		Kit.box(office, "DeerShield", F(28.4, G + 7.2, -10.52, NZ), V(1.7, 2.5, 0.16), WALNUT, KM.Wood)
		Kit.box(office, "DeerShield", F(28.4, G + 7.2, -10.49, NZ), V(2.0, 2.0, 0.1), WALNUT, KM.Wood)
		local _, nh = Kit.consoleTable(office, F(17.4, G, -11.45, NZ), 2.8, 1.6, WALNUT)
		Kit.standin(office, "Gramophone", F(17.3, G + nh, -11.4, NZ), V(2.6, 2.2, 1.14))
	end

	---------------------------------------------------------------------------
	-- THE FRONT HALL
	---------------------------------------------------------------------------
	do
		local hall = room("Hallway")
		-- the bust on its column, past the stairs
		local bcf = F(-6.5, G, 19.9, PX)
		local col = Kit.model(hall, "Column")
		local MARBLE = Color3.fromRGB(214, 210, 202)
		Kit.box(col, "ColumnBase", bcf * CF(0, 0.2, 0), V(1.7, 0.4, 1.7), MARBLE, KM.Marble)
		Kit.vcyl(col, "ColumnShaft", bcf * CF(0, 1.95, 0), 3.1, 1.15, MARBLE, KM.Marble)
		Kit.vcyl(col, "ColumnRing", bcf * CF(0, 0.5, 0), 0.2, 1.4, MARBLE, KM.Marble)
		Kit.box(col, "ColumnTop", bcf * CF(0, 3.62, 0), V(1.6, 0.26, 1.6), MARBLE, KM.Marble)
		Kit.collider(col, bcf * CF(0, 2.9, 0), V(1.6, 5.8, 1.6))
		Kit.standin(hall, "MarbleBust", bcf * CF(0, 3.75, 0), V(1.45, 2.3, 1.55))
		-- the hat stand, between the bench and Dad's office
		local hcf = F(10.7, G, -23.45, NX)
		Kit.standin(hall, "HatStand", hcf, V(1.5, 6.1, 1.5))
		Kit.collider(hall, hcf * CF(0, 3, 0), V(0.7, 6, 0.7))
		local his = Kit.model(hall, "Uninvited")
		local BLACK = Color3.fromRGB(16, 15, 17)
		local hat = hcf * CF(-0.05, 6.05, -0.1) * ANG(rad(-6), 0, rad(9))
		Kit.vcyl(his, "HatBrim", hat, 0.07, 1.35, BLACK, KM.Fabric)
		Kit.taper(his, "HatCrown", hat * CF(0, 0.04, 0), 0.95, 0.82, 0.9, 2, BLACK, KM.Fabric)
		Kit.vcyl(his, "HatBand", hat * CF(0, 0.16, 0), 0.2, 0.86, Color3.fromRGB(86, 20, 24), KM.Fabric)
		local coat = hcf * CF(-0.1, 0, -0.42)
		Kit.soft(his, "CoatBody", coat * CF(0, 3.5, 0) * ANG(rad(2), 0, 0), V(0.95, 3.9, 0.42), 0.16, BLACK, KM.Fabric)
		Kit.soft(his, "CoatSkirt", coat * CF(0, 1.55, 0.02) * ANG(rad(-2), 0, 0), V(1.1, 1.2, 0.5), 0.18, BLACK, KM.Fabric)
		Kit.soft(his, "CoatCollar", coat * CF(0, 5.35, 0), V(0.75, 0.42, 0.5), 0.14, Color3.fromRGB(26, 24, 27), KM.Fabric)
		for _, s in { -1, 1 } do
			Kit.soft(his, "CoatSleeve", coat * CF(s * 0.47, 3.7, 0) * ANG(0, 0, rad(s * 2)), V(0.3, 2.9, 0.4), 0.14, BLACK, KM.Fabric)
		end
	end

	---------------------------------------------------------------------------
	-- THE KITCHEN: the radio, on the counter by the toaster
	---------------------------------------------------------------------------
	radio(room("Kitchen"), F(-38.4, G + 3.8, 11.1, PX))

	---------------------------------------------------------------------------
	-- UPSTAIRS
	---------------------------------------------------------------------------
	do
		local uhall = room("UpperHall")
		local r1 = Kit.standin(uhall, "Radiator", F(8.7, U, -28.4, PZ), V(4.4, 2.87, 0.96), true)
		r1:SetAttribute("Radiator", true)
		local jamie = room("Jamie")
		local r2 = Kit.standin(jamie, "Radiator", F(-24.1, U, 28.6, NZ), V(4.4, 2.87, 0.96), true)
		r2:SetAttribute("Radiator", true)
		-- the master bedroom: a cheval mirror by the bathroom door, angled at the bed
		Kit.standin(room("Master"), "StandingMirror", F(-23.3, U, -1.75, V(-0.25, 0, -1)), V(3.7, 6.2, 0.87), true)
		-- the guest room, half storage: a dress form behind the sewing table, a birdcage on what's under the sheet
		local guest = room("Guest")
		Kit.standin(guest, "MannequinBlack", F(36.9, U, -23.6, V(-1, 0, 0.35)), V(1.6, 6.4, 1.6), true)
		local dt = Kit.standin(guest, "DrapedTable", F(28.6, U, -16.0, NZ), V(3.6, 2.65, 3.6))
		Kit.collider(dt, F(28.6, U, -16.0, NZ) * CF(0, 1.3, 0), V(2.6, 2.6, 2.6))
		Kit.standin(guest, "BirdCage", F(28.5, U + 2.62, -16.05, NZ), V(1.3, 2.8, 1.3))
	end

	---------------------------------------------------------------------------
	-- THE ATTIC: an uncovered mirror, his gramophone, a radio
	---------------------------------------------------------------------------
	do
		local attic = root:FindFirstChild("AtticJunk") or root
		Kit.cardboardBox(attic, F(-16.4, AY + 0.2, 11.0, NZ), V(2.6, 2.0, 2.0), Color3.fromRGB(120, 96, 70), true)
		Kit.standin(attic, "Gramophone", F(-16.4, AY + 2.2, 11.0, V(0.5, 0, -1)), V(2.6, 2.2, 1.14))
		radio(attic, F(1.0, AY + 1.4, -7.5, PZ))
	end

	---------------------------------------------------------------------------
	-- THE GARAGE: a steel tool chest between the bench and the woodpile
	---------------------------------------------------------------------------
	do
		local garage = room("Garage")
		local tc = F(64.7, G, -14.3, NX)
		local m = Kit.model(garage, "ToolChest")
		local RED = Color3.fromRGB(128, 26, 24)
		Kit.solid(m, "ChestBody", tc * CF(0, 1.95, 0), V(2.7, 3.3, 1.5), RED, KM.Metal)
		Kit.box(m, "ChestTop", tc * CF(0, 3.64, 0), V(2.8, 0.1, 1.6), Color3.fromRGB(40, 40, 42), KM.Rubber)
		for i, dh in { 0.42, 0.42, 0.6, 0.6, 0.8 } do
			local yy = 3.45 - ({ 0.22, 0.68, 1.23, 1.87, 2.62 })[i]
			Kit.box(m, "ChestDrawer", tc * CF(0, yy, -0.77), V(2.5, dh - 0.06, 0.05), Kit.lighter(RED, 0.05), KM.Metal)
			Kit.box(m, "ChestPull", tc * CF(0, yy + dh / 2 - 0.12, -0.83), V(2.3, 0.07, 0.08), KC.Chrome, KM.Metal)
		end
		for _, sx in { -1, 1 } do
			for _, sz in { -0.5, 0.5 } do
				Kit.cyl(m, "Castor", tc * CF(sx * 1.05, 0.17, sz), 0.16, 0.34, KC.Black, KM.Rubber)
			end
		end
	end

	local added = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not existing[d] then
			table.insert(added, d)
		end
	end
	return added
end

return Refit
