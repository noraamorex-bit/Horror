--[[
	Textures — tiled image textures laid over the house's surfaces (wallpaper, hardwood,
	tile, carpet). Every image is a public Creator Store image; the Texture's Color3 tints it
	to fit each room. Parts keep their own material underneath, so if an image ever fails to
	load the surface still looks right.
]]

local Textures = {}

Textures.Id = {
	Damask = "rbxassetid://186378148",
	Stripes = "rbxassetid://2182184288",
	Floral = "rbxassetid://395734636",
	Roses = "rbxassetid://485870294",
	WoodDark = "rbxassetid://833817091",
	Parquet = "rbxassetid://475038838",
	TileWhite = "rbxassetid://748527930",
	Marble = "rbxassetid://958260983",
	Carpet = "rbxassetid://854737488",
	-- (v174) the grand old house: gold ginkgo fans on emerald, ivory damask, a black and ivory marble checker laid on
	-- the diagonal, green glazed brick tile
	Fans = "rbxassetid://124437509434024",
	Ivory = "rbxassetid://5994600585",
	Checker = "rbxassetid://95024256852981",
	TileGreen = "rbxassetid://13814334346",
	-- (v177) aged brick (the basement) and worn floorboards (the attic)
	Brick = "rbxassetid://4904799976",
	OldBoards = "rbxassetid://201367174",
	-- (v177) a Victorian geometric floor (the kitchen) and white octagons with black dots (the upstairs bathrooms)
	Mosaic = "rbxassetid://102353842643613",
	Octagon = "rbxassetid://18261417127",
}

-- (v177) whole rugs, each picture stretched once over the rug's field (`long`: the picture's long side runs along V)
Textures.Rug = {
	Emerald = { Id = "rbxassetid://730059323", Long = true }, -- green field, gold border
	Medallion = { Id = "rbxassetid://7039400444", Long = true }, -- brown and cream medallion
	Garnet = { Id = "rbxassetid://130588475871346", Long = false }, -- deep red, a dark medallion
	Faded = { Id = "rbxassetid://17416563351", Long = false }, -- worn gold and rose
	Ivory = { Id = "rbxassetid://17143471707", Long = true }, -- ivory and blue
	Rose = { Id = "rbxassetid://87772280553005", Long = true }, -- pale rose
	Midnight = { Id = "rbxassetid://111125552017554", Long = true }, -- navy, flowers
	-- (a runner's picture repeats down its length)
	Runner = { Id = "rbxassetid://114929231391767", Long = true, Runner = true },
}

-- how many studs one repeat of each image covers
Textures.Scale = { -- (a pair: across, down)
	Damask = 5, Stripes = 4, Floral = 6, Roses = 5,
	WoodDark = 9, Parquet = 8, TileWhite = 3, Marble = 7, Carpet = 6,
	Fans = 4.6, Ivory = 5, Checker = 6, TileGreen = 5, Brick = 9, OldBoards = 10, Mosaic = { 9.4, 5.6 }, Octagon = 6.6,
}

--[[ Put `key` on the given faces of `part`, tinted by `color`. ]]
function Textures.apply(part: BasePart, key: string, faces: { Enum.NormalId }, color: Color3?, transparency: number?)
	local id = Textures.Id[key]
	if not id then
		return
	end
	local scale: any = Textures.Scale[key] or 6
	local u, v = scale, scale
	if type(scale) == "table" then
		u, v = scale[1], scale[2]
	end
	for _, face in faces do
		local t = Instance.new("Texture")
		t.Name = "Tex_" .. key
		t.Texture = id
		t.Face = face
		t.StudsPerTileU = u
		t.StudsPerTileV = v
		t.Color3 = color or Color3.new(1, 1, 1)
		t.Transparency = transparency or 0
		t.Parent = part
	end
end

--[[ Lay the rug picture `key` over the top of `part` (w along its X, d along its Z). ]]
function Textures.rug(part: BasePart, key: string)
	local r = Textures.Rug[key]
	if not r then
		return
	end
	local t = Instance.new("Texture")
	t.Name = "Tex_Rug"
	t.Texture = r.Id
	t.Face = Enum.NormalId.Top
	local w, d = part.Size.X, part.Size.Z
	-- (on a Top face U runs along X and V along Z)
	t.StudsPerTileU = w
	t.StudsPerTileV = (r :: any).Runner and d / math.max(1, math.round(d / w)) or d
	t.Color3 = Color3.fromRGB(225, 220, 212)
	t.Parent = part
end

return Textures
