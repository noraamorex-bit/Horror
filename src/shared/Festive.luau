--[[
	Festive — what he wears for the winter event (v176): a sprig of holly in the band of his hat, and a cluster of small brass sleigh
	bells hung from the lantern's handle (server Intruder gives them their sound). Nothing else: he's a gentleman, not a costume.

		Festive.dress(model)   the model is assets/Creature's (Rig.skin, or tools/creature/skin_frames for the reels)

	Every piece is a rigid prop part like the rest (attribute PropPart, a Weld to its group's root), so the client moves it
	with the hat and the lantern without knowing it's there.
]]

local Festive = {}

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles

local LEAF = Color3.fromRGB(34, 74, 46)
local LEAF2 = Color3.fromRGB(48, 92, 56)
local BERRY = Color3.fromRGB(168, 20, 28)
local BRASS = Color3.fromRGB(206, 160, 78)
local SLOT = Color3.fromRGB(18, 14, 10)

local function piece(root: any, name: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material, round: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Anchored = false
	if round then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p:SetAttribute("PropPart", root:GetAttribute("Prop"))
	p.Parent = root.Parent
	local w = Instance.new("Weld")
	w.Part0 = root
	w.Part1 = p
	w.C0 = root.CFrame:ToObjectSpace(p.CFrame)
	w.Parent = p
	return p
end

function Festive.dress(model: Instance): number
	local head: any, lantern: any = nil, nil
	for _, d in model:GetChildren() do
		if d:GetAttribute("Prop") == "Head" then
			head = d
		elseif d:GetAttribute("Prop") == "Lantern" then
			lantern = d
		end
	end
	local hat: any = model:FindFirstChild("Hat")
	local n = 0
	if head and hat then
		-- (the hat's own size is the ruler: 1.94 x 1.06 x 2.12 of the mesh's units, its front towards -Z)
		local k = hat.Size.Y / 1.06149
		-- on the band, front left as you look at him, leaves fanned out round three berries
		local at = hat.CFrame * ANG(0, -0.55, 0) * CF(0, -0.2 * k, -0.66 * k)
		for i, a in { -1.05, 0.05, 1.15 } do
			local leaf = at * ANG(0, 0, a) * CF(0, 0.2 * k, 0) * ANG(0.12, 0.25 * (i - 2), 0)
			piece(head, "HollyLeaf", leaf, V(0.17, 0.4, 0.05) * k, i == 2 and LEAF2 or LEAF, Enum.Material.SmoothPlastic, true)
			for _, s in { -1, 1 } do
				for j = -1, 1 do
					piece(head, "HollyLeaf", leaf * CF(s * 0.075 * k, j * 0.1 * k, 0) * ANG(0, 0, -s * 0.9), V(0.05, 0.1, 0.035) * k, i == 2 and LEAF2 or LEAF, Enum.Material.SmoothPlastic, true)
				end
			end
			n += 7
		end
		for i = 0, 2 do
			local a = i * 2.1 + 0.5
			piece(head, "HollyBerry", at * CF(math.cos(a) * 0.06 * k, math.sin(a) * 0.06 * k, -0.05 * k), V(0.1, 0.1, 0.1) * k, BERRY, Enum.Material.SmoothPlastic, true)
			n += 1
		end
	end
	if lantern then
		-- (the base plate lies on its side: its X axis is up; its width is the ruler)
		local k = lantern.Size.Y / 0.2
		local up = lantern.CFrame * ANG(0, 0, -math.pi / 2)
		for i, o in { { -0.05, 0.415, -0.03 }, { 0.045, 0.4, 0.015 }, { 0, 0.375, -0.045 }, { -0.015, 0.43, 0.04 } } do
			local at = up * CF(o[1] * k, o[2] * k, o[3] * k) * ANG(0.3 * i, i * 1.3, 0.2)
			piece(lantern, "Bell", at, V(0.062, 0.062, 0.062) * k, BRASS, Enum.Material.Metal, true)
			piece(lantern, "BellSlot", at * CF(0, -0.018 * k, 0), V(0.0635, 0.008, 0.012) * k, SLOT, Enum.Material.SmoothPlastic)
			n += 2
		end
	end
	return n
end

return Festive
