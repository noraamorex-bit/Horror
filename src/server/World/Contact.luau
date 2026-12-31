--[[
	Contact (v185) — the soft dark patch under a piece of furniture where it meets the floor. Roblox's own ambient
	occlusion only runs at high graphics quality, so on a phone every sofa and table looked cut out and laid on top.
	One see-through sheet a hair above the floor per piece, with a soft round shade on it, a little bigger than the piece.
]]

local Contact = {}

-- the soft round glow ("glow", 2017, a public decal), tinted black
Contact.Image = "rbxassetid://867619398"

local WORDS = {
	"Sofa", "Armchair", "Bookcase", "Table", "Chair", "Nightstand", "Dresser", "Desk", "Console", "Toilet", "Bed", "Wardrobe",
	"Piano", "Fridge", "Stove", "Island", "Cabinet", "Washer", "Dryer", "Chest", "Crate", "Bench", "Stool", "Plant", "Heater", "Shelf",
	"Beanbag", "Tub", "Vanity", "Trunk", "Rack", "Sideboard", "Hutch", "Clock", "Tipi", "RockingHorse", "Cradle", "Crib",
}
-- (things on tables, on walls, or that aren't furniture at all)
local NOT = { "Cloth", "Lamp", "Runner", "Bedding", "Chairs", "Clocks", "Tablet", "Setting", "Bedroom" }

local function wanted(name: string): boolean
	for _, w in NOT do
		if string.find(name, w, 1, true) then
			return false
		end
	end
	for _, w in WORDS do
		if string.find(name, w, 1, true) then
			return true
		end
	end
	return false
end

local function box(model: Instance): (Vector3?, Vector3?)
	local mn: Vector3?, mx: Vector3?
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.98 then
			local cf, h = d.CFrame, d.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local e = Vector3.new(
				math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z,
				math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z,
				math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
			)
			local a, b = cf.Position - e, cf.Position + e
			mn = mn and Vector3.new(math.min(mn.X, a.X), math.min(mn.Y, a.Y), math.min(mn.Z, a.Z)) or a
			mx = mx and Vector3.new(math.max(mx.X, b.X), math.max(mx.Y, b.Y), math.max(mx.Z, b.Z)) or b
		end
	end
	return mn, mx
end

--[[ `floors`: the heights things stand on (Layout.Y). Returns how many were laid. ]]
function Contact.build(root: Instance, floors: { [string]: number }): number
	local folder = Instance.new("Folder")
	folder.Name = "ContactShade"
	local n = 0
	for _, m in root:GetDescendants() do
		if not (m:IsA("Model") and wanted(m.Name)) then
			continue
		end
		-- (a drawer or a door inside a piece: the piece itself has the shade)
		local up, inside = m.Parent, false
		while up and up ~= root do
			if up:IsA("Model") and wanted(up.Name) then
				inside = true
			end
			up = up.Parent
		end
		if inside then
			continue
		end
		local mn, mx = box(m)
		if not mn or not mx then
			continue
		end
		local w, d, h = mx.X - mn.X, mx.Z - mn.Z, mx.Y - mn.Y
		if w < 1 or d < 0.8 or h < 1.2 or w > 14 or d > 14 then
			continue
		end
		local on = false
		for _, y in floors do
			if mn.Y > y - 0.15 and mn.Y < y + 0.35 then
				on = true
			end
		end
		if not on then
			continue
		end
		local p = Instance.new("Part")
		p.Name = "ContactShade"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(w * 1.3 + 1.1, 0.02, d * 1.3 + 1.1)
		p.CFrame = CFrame.new((mn.X + mx.X) / 2, mn.Y + 0.03, (mn.Z + mx.Z) / 2)
		local s = Instance.new("Decal")
		s.Name = "Shade"
		s.Face = Enum.NormalId.Top
		s.Texture = Contact.Image
		s.Color3 = Color3.new(0, 0, 0)
		s.Transparency = 0.42
		s.Parent = p
		p.Parent = folder
		n += 1
	end
	folder.Parent = root
	return n
end

return Contact
