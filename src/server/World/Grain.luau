--[[
	Grain (v185, the owner's reel: a game going from flat paint to film, one rendering step at a time) — real surfaces.

	Until now a floor or a wall was a picture on a flat face. Here the big surfaces get a material made of four pictures
	that belong together: its colour, its bumps (light catches the edge of every board and brick), and how wet or dry it
	shines. They're MaterialVariants out of one free Creator Store pack, made in Studio with their maps baked in, loaded
	the same way as the furniture (AssetService:LoadAssetAsync), copied into MaterialService once and then only named on
	the parts. Nothing is taken away until its material is really there: if the pack can't load, or a name is missing,
	that surface keeps the picture it has had all along.

	Plain paint and the ceilings keep Roblox's own Plaster (a brushed one looked like stucco up close). The patterned papers
	and the marble checker (World/Textures) stay pictures: no pack has those.
	The renders know the maps through tools/assets/grain.json. Test: grain_test.
]]

local AssetService = game:GetService("AssetService")
local MaterialService = game:GetService("MaterialService")

local Grain = {}

Grain.Pack = 13538302090

-- key -> its name in the pack, the material it's a variant of, studs one repeat covers
local MAT = Enum.Material
Grain.List = {
	Parquet = { Name = "Modern planks", Base = MAT.WoodPlanks, Studs = 7 }, -- square parquet, waxed
	Mahogany = { Name = "Wood 14", Base = MAT.Wood, Studs = 9 }, -- narrow red boards
	OldBoards = { Name = "Old planks", Base = MAT.WoodPlanks, Studs = 6 }, -- grey nailed boards
	OldBrick = { Name = "Burnt brick", Base = MAT.Brick, Studs = 7 },
	Flagstone = { Name = "Stone Tiles", Base = MAT.Pavement, Studs = 13 },
	Carpet = { Name = "Beige Carpet Worn", Base = MAT.Fabric, Studs = 6 },
	Clapboard = { Name = "Wood_Wall", Base = MAT.Wood, Studs = 5.4 },
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- the material's own colour is multiplied by the part's: light parts let it show
local function lift(c: Color3, k: number): Color3
	return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
end

-- What a part becomes: its material and colour (nil: left as it is). `tex`: the picture laid over it, if any.
function Grain.rule(p: BasePart, tex: Texture?): (string?, Color3?)
	local name = p.Name
	if tex then
		local key = string.sub(tex.Name, 5)
		if key == "WoodDark" then
			if name == "Walkway" then
				return "OldBoards", rgb(255, 236, 206)
			end
			return "Parquet", rgb(238, 232, 220)
		elseif key == "Parquet" then
			return "Mahogany", rgb(200, 255, 238) -- (its red held back: v146, "too brown", and not red either)
		elseif key == "OldBoards" then
			return "OldBoards", rgb(236, 218, 196)
		elseif key == "Carpet" then
			return "Carpet", lift(tex.Color3, 0.92)
		elseif key == "Brick" then
			if p.CFrame.Y < 0 then
				return "OldBrick", rgb(214, 192, 176) -- (the cellar; the garage's painted brick stays as it was: nothing in the pack is that pale)
			end
		end
		return nil, nil
	end
	if p.Material == MAT.WoodPlanks and (name == "Siding" or name == "Gable" or name == "Walls" or name == "GarageWalls") then
		return "Clapboard", lift(p.Color, 1.12)
	elseif name == "BasementFloor" then
		return "Flagstone", rgb(226, 220, 214)
	end
	return nil, nil
end

local function picture(p: Instance): Texture?
	for _, c in p:GetChildren() do
		if c:IsA("Texture") and string.sub(c.Name, 1, 4) == "Tex_" then
			return c
		end
	end
	return nil
end

--[[ Dress everything under `root`. `have`: the materials that are really loaded ({ [key] = true }). Returns how many parts. ]]
function Grain.apply(root: Instance, have: { [string]: boolean }): number
	local n = 0
	for i, d in root:GetDescendants() do
		if i % 4000 == 0 then
			task.wait()
		end
		if d:IsA("BasePart") then
			local tex = picture(d)
			local key, color = Grain.rule(d, tex)
			local spec = key and have[key] and Grain.List[key]
			if key and spec then
				if tex then
					local pictured = tex.Name
					for _, c in d:GetChildren() do
						if c:IsA("Texture") and c.Name == pictured then
							c:Destroy()
						end
					end
				end
				d:SetAttribute("Grain", key) -- (World/Surfaces leaves it alone; the stage dump reads it)
				d.Material = spec.Base
				d.MaterialVariant = "Attic_" .. key
				if color then
					d.Color = color
				end
				n += 1
			end
		end
	end
	return n
end

-- the wanted materials out of the pack and into MaterialService: { [key] = true } for each one that's really there
local function unpack(pack: Instance): { [string]: boolean }
	local have: { [string]: boolean } = {}
	local want = {}
	for key, spec in Grain.List do
		want[spec.Name] = key
	end
	for _, d in pack:GetDescendants() do
		local key = d:IsA("MaterialVariant") and want[d.Name]
		local spec = key and Grain.List[key]
		if key and spec and not have[key] then
			-- (one that can't be used is skipped: its surfaces keep their pictures)
			local ok, put = pcall(function()
				if (d :: MaterialVariant).BaseMaterial ~= spec.Base then
					return false
				end
				local v = d:Clone() :: MaterialVariant
				v.Name = "Attic_" .. key
				v.StudsPerTile = spec.Studs
				v.MaterialPattern = Enum.MaterialPattern.Regular
				v.Parent = MaterialService
				return true
			end)
			if ok and put then
				have[key] = true
			end
		end
	end
	return have
end

local loaded: { [string]: boolean }? = nil
local loading = false
--[[ The materials, once per server (a second caller waits for the first). ]]
function Grain.load(): { [string]: boolean }
	while loading do
		task.wait(0.1)
	end
	if loaded then
		return loaded
	end
	loading = true
	local have: { [string]: boolean } = {}
	for try = 1, 3 do
		local ok, pack = pcall(function()
			return (AssetService :: any):LoadAssetAsync(Grain.Pack)
		end)
		if ok and pack then
			local ok2, got = pcall(unpack, pack)
			if ok2 then
				have = got
			else
				warn("[Grain] " .. tostring(got))
			end
			(pack :: Instance):Destroy()
			break
		end
		task.wait(2 * try)
	end
	loaded = have
	loading = false
	local n = 0
	for _ in have do
		n += 1
	end
	workspace:SetAttribute("Grain", n) -- (the night log says how many: JourneyService)
	print(("[Grain] %d real surfaces loaded"):format(n))
	return have
end

--[[ In the background: load the materials, then dress `root` (skipped if it's gone by then). ]]
function Grain.watch(root: Instance)
	task.spawn(function()
		local have = Grain.load()
		if root.Parent and next(have) then
			Grain.apply(root, have)
		end
	end)
end

return Grain
