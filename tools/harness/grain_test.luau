-- grain_test (v185): real surfaces on the built house. With no pack, nothing changes; with part of it, only those surfaces do; with all
-- of it the pictures they replace are gone and World/Surfaces leaves the carpet alone. Also the soft shades under the furniture (on a
-- floor, out of everyone's way), the windows' moon tags (which way is in), lampshades that glow with their bulb and die with the power.
local H = require("./env")
local R = H.roblox
local ok, err = pcall(function()
	-- the pack, as the server gets it: a double, one of the wrong kind, one nobody asked for
	local pack = R.Instance.new("Folder")
	for _, e in { { "Old planks", "WoodPlanks" }, { "Old planks", "WoodPlanks" }, { "Burnt brick", "Slate" }, { "Something else", "Brick" } } do
		local v = R.Instance.new("MaterialVariant")
		v.Name = e[1]
		v.BaseMaterial = R.Enum.Material[e[2]]
		v.Parent = pack
	end
	local asked = 0
	H.services.AssetService = { LoadAssetAsync = function(_, id)
		if id ~= 13538302090 then error("no such asset") end
		asked += 1
		return H.wrap(pack)
	end }
	H.services.MaterialService = H.Instance.new("Folder")
	local ctx: any = {}
	for _, n in { "Config", "Rooms", "Sounds", "Story", "Util" } do ctx[n] = H.load("RS/Shared/" .. n) end
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { FireClient = function() end, FireAllClients = function() end, OnServerEvent = H.signal(), OnClientEvent = H.signal() }
		rawset(t, k, r)
		return r
	end })
	local names = {}
	for _, n in { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "PlayerState=PlayerStateService", "Hiding=HidingService", "Capture=CaptureService", "Objectives=ObjectiveService", "Dialogue=DialogueService", "Phone=PhoneService", "Escape=EscapeService", "Winter=WinterService" } do
		local key, file = n:match("(%w+)=(%w+)")
		ctx[key] = H.load("Server/Services/" .. file)
		table.insert(names, key)
	end
	ctx.World = H.load("Server/World/World")
	table.insert(names, "World")
	for _, k in names do if ctx[k].init then ctx[k].init(ctx) end end
	ctx.World.build()
	local root = ctx.World.folder()
	local Grain = H.load("Server/World/Grain")
	local Surfaces = H.load("Server/World/Surfaces")
	local function count()
		local tex, by = 0, {}
		for _, d in root:GetDescendants() do
			if d:IsA("Texture") and string.sub(d.Name, 1, 4) == "Tex_" then tex += 1 end
			local g = d:IsA("BasePart") and d:GetAttribute("Grain")
			if g then by[g] = (by[g] or 0) + 1 end
		end
		return tex, by
	end
	-- no pack: not a thing changes
	local t0 = count()
	local _, first = count()
	assert(first.OldBoards and not first.OldBrick, "the build wears what loaded, and only that")
	assert(Grain.apply(root, {}) == 0 and count() == t0, "no materials: nothing touched")
	-- one of them
	local n = Grain.apply(root, { Flagstone = true })
	local by
	_, by = count()
	assert(n == 1 and by.Flagstone == 1, "only the cellar's floor: " .. n)
	-- all of them
	local have = {}
	for k in Grain.List do have[k] = true end
	Grain.apply(root, have)
	local t1
	t1, by = count()
	for k in Grain.List do assert((by[k] or 0) > 0, "nothing wears " .. k) end
	assert(t1 < t0, "their pictures are gone")
	for _, d in root:GetDescendants() do
		local g = d:IsA("BasePart") and d:GetAttribute("Grain")
		if g then
			assert(d.Material == Grain.List[g].Base and d.MaterialVariant == "Attic_" .. g, d.Name .. ": its material and variant")
			Surfaces.fix(d)
			assert(d.Material == Grain.List[g].Base, "Surfaces leaves it: " .. d.Name)
			for _, c in d:GetChildren() do assert(not (c:IsA("Texture") and string.sub(c.Name, 1, 4) == "Tex_"), d.Name .. " still has a picture over it") end
		end
	end
	-- the shades
	local shades = root:FindFirstChild("ContactShade")
	assert(shades and #shades:GetChildren() > 60, "soft shades under the furniture")
	for _, s in shades:GetChildren() do
		assert(not s.CanCollide and not s.CanQuery and not s.CanTouch and s.Transparency == 1 and s:FindFirstChild("Shade"), "a shade is only a picture")
		local y, on = s.CFrame.Y, false
		for _, f in ctx.Layout.Y do if y > f - 0.15 and y < f + 0.4 then on = true end end
		assert(on, "a shade off the floor: " .. y)
	end
	-- the windows: a step the way it says is in must be in a room
	local CS = H.services.CollectionService
	local wins = CS:GetTagged("MoonWindow")
	assert(#wins >= 18, "windows tagged: " .. #wins)
	for _, m in wins do
		local at = m:GetAttribute("At") + m:GetAttribute("In") * 3
		assert(ctx.Rooms.isInside(at), m.Name .. ": that's not in")
		assert(not ctx.Rooms.isInside(m:GetAttribute("At") - m:GetAttribute("In") * 3) , m.Name .. ": out is out")
		assert(m:GetAttribute("At").Y > m:GetAttribute("FloorY"), m.Name .. " above its floor")
	end
	-- lampshades
	local lit, dead = 0, 0
	local function shadesNow()
		local a, b = 0, 0
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "LampShade" or d.Name == "SconceShade") then
				if d.Material == R.Enum.Material.Neon then a += 1 else b += 1 end
			end
		end
		return a, b
	end
	ctx.Power.start()
	lit = shadesNow()
	assert(lit > 5, "shades with a bulb on glow: " .. lit)
	ctx.Power.setMain(false)
	lit, dead = shadesNow()
	assert(lit == 0 and dead > 5, "the power's out: no shade glows: " .. lit)
	ctx.Power.setMain(true)
	assert(shadesNow() > 5, "and they come back")
	print("windows", #wins, "shades", #shades:GetChildren(), "pictures", t0, "->", t1)
	-- the pack: loaded once, only the names we want, only of the right kind
	local got = Grain.load()
	assert(asked == 1, "asked for once: " .. asked)
	assert(got.OldBoards and not got.OldBrick, "the wrong kind isn't used")
	local ms = H.services.MaterialService:GetChildren()
	assert(#ms == 1 and ms[1].Name == "Attic_OldBoards" and ms[1].StudsPerTile == Grain.List.OldBoards.Studs, "one copy of each: " .. #ms)
end)
print(ok and "GRAIN OK" or ("GRAIN FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
