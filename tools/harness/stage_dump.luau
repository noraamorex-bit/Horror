-- lune run stage_dump.luau <out.json> [plain]   (from tools/harness; plain: without the winter event)
-- LOBBY=1: the lobby instead of the house (LobbyServer's own build)
-- BOX=1: with the present nobody bought, and the cookies' crumbs (reels: hide what a shot shouldn't show; the lid's parts are "LidPart")
-- The built house for tools/assets/stage.mjs: every visible part (as the reel renderer's dump,
-- plus "ph" = the Props key of the furniture it belongs to) and every placeholder Props would swap:
-- its key, its upright frame and its box in that frame (the same maths as World/Props fit()).
local H = require("./env")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local out = process.args[1] or "stage.json"
local ok, err = pcall(function()
	local ctx: any = {}
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Rooms = H.load("RS/Shared/Rooms")
	ctx.Sounds = H.load("RS/Shared/Sounds")
	ctx.Story = H.load("RS/Shared/Story")
	ctx.Util = H.load("RS/Shared/Util")
	ctx.Builder = H.load("Server/World/Builder")
	ctx.Layout = H.load("Server/World/Layout")
	ctx.Remotes = setmetatable({}, { __index = function() return { FireClient = function() end, FireAllClients = function() end, OnServerEvent = H.signal() } end })
	for _, name in { "Audio=AudioService", "Noise=NoiseService", "Interaction=InteractionService", "Inventory=InventoryService", "Power=PowerService", "Doors=DoorService", "Hiding=HidingService", "Escape=EscapeService", "Capture=CaptureService", "PlayerState=PlayerStateService", "Phone=PhoneService" } do
		local key, file = name:match("(%w+)=(%w+)")
		ctx[key] = H.load("Server/Services/" .. file)
	end
	ctx.Objectives = H.load("Server/Services/ObjectiveService")
	ctx.Director = { getAct = function() return "Evening" end, logTruth = function() end, onDiscovery = function() end, think = function() end, onItem = function() end, onHide = function() end }
	ctx.World = H.load("Server/World/World")
	ctx.Halloween = H.load("Server/Services/HalloweenService") -- (its candies and lanterns while the event runs)
	if process.args[2] ~= "plain" then
		ctx.Winter = H.load("Server/Services/WinterService") -- (snow, the tree, the presents, while that event runs)
		ctx.Winter.init(ctx)
	end
	for _, k in { "Audio", "Noise", "Interaction", "Inventory", "Power", "Doors", "Hiding", "Escape", "Capture", "PlayerState", "Phone", "Halloween", "World", "Objectives" } do
		ctx[k].init(ctx)
	end
	ctx.World.build()
	if process.env.BOX then
		ctx.Winter.putBox()
		for _, d in H.unwrap(ctx.World.folder()):GetDescendants() do
			if d.Name == "Crumb" then
				d.Transparency = 0
			elseif d:IsA("BasePart") and d:GetAttribute("Lid") then
				d.Name = "LidPart"
			end
		end
	end
	if process.env.POLICE then -- the police car, stopped out front (its lamps as placed on the model)
		local Kit = H.load("Server/World/Kit")
		local at = H.roblox.CFrame.lookAt(H.roblox.Vector3.new(0, 0.45, -70), H.roblox.Vector3.new(1, 0.45, -70))
		local cop = Kit.sedan(ctx.World.folder(), at, H.roblox.Color3.fromRGB(22, 22, 26), "PoliceCar")
		for i, col in { H.roblox.Color3.fromRGB(255, 30, 30), H.roblox.Color3.fromRGB(40, 80, 255) } do
			Kit.box(ctx.World.folder(), "CopLamp", at * H.roblox.CFrame.new(i == 1 and -0.82 or 0.82, 4.45, 1.16), H.roblox.Vector3.new(1.62, 0.46, 0.66), col, Kit.M.Neon)
		end
		local pizza = Kit.sedan(ctx.World.folder(), H.roblox.CFrame.lookAt(H.roblox.Vector3.new(24, 0.45, -75.5), H.roblox.Vector3.new(25, 0.45, -75.5)), H.roblox.Color3.new(1, 1, 1), "BlueCar")
		Kit.box(ctx.World.folder(), "RoofSign", pizza.WorldPivot * H.roblox.CFrame.new(0, 4.45, 1.2) * H.roblox.CFrame.Angles(0, math.pi / 2, 0), H.roblox.Vector3.new(3.2, 1.0, 0.4), H.roblox.Color3.fromRGB(190, 36, 32), Kit.M.Neon)
	end
	local Props = H.load("Server/World/Props")
	local root = H.unwrap(ctx.World.folder())
	if process.env.LOBBY then
		local S = H.services
		S.TeleportService = { ReserveServer = function() return "x" end, TeleportAsync = function() end, TeleportInitFailed = H.signal() }
		S.RunService.IsStudio = function() return false end
		S.Lighting = H.wrap(H.roblox.Instance.new("Lighting"))
		ctx.Mode = { gamePlaceId = function() return 123 end }
		local Shop = H.load("Server/Services/ShopService")
		Shop.init(ctx)
		H.load("Server/Lobby/LobbyServer").run(ctx)
		root = H.unwrap(H.workspaceRoot):FindFirstChild("Lobby")
	end
	-- (v185) every surface material as if it had loaded (GRAIN=0: as if none had)
	if process.env.GRAIN ~= "0" then
		local Grain = H.load("Server/World/Grain")
		local have = {}
		for k in Grain.List do have[k] = true end
		print("grain:", Grain.apply(H.wrap(root), have), "surfaces")
	end
	local R = H.roblox
	local function keyOf(m)
		local k = m:GetAttribute("PropKey")
		return type(k) == "string" and k or m.Name
	end
	-- placeholders
	local holders = {}
	local phOf = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and Props.Models[keyOf(d)] then
			local okP, piv = pcall(function() return d.WorldPivot end)
			if not okP then piv = R.CFrame.new() end
			local look = piv.LookVector
			local frame = R.CFrame.new(piv.Position) * R.CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
			local mn, mx
			for _, p in d:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.99 then
					local half = p.Size / 2
					for _, sx in { -1, 1 } do
						for _, sy in { -1, 1 } do
							for _, sz in { -1, 1 } do
								local w = frame:PointToObjectSpace(p.CFrame:PointToWorldSpace(R.Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)))
								mn = mn and R.Vector3.new(math.min(mn.X, w.X), math.min(mn.Y, w.Y), math.min(mn.Z, w.Z)) or w
								mx = mx and R.Vector3.new(math.max(mx.X, w.X), math.max(mx.Y, w.Y), math.max(mx.Z, w.Z)) or w
							end
						end
					end
				end
			end
			if mn then
				d:SetAttribute("HolderId", #holders + 1)
				local e = Props.Models[keyOf(d)]
				table.insert(holders, { hid = #holders + 1, key = keyOf(d), name = d.Name, entry = type(e) == "number" and { Id = e } or e, frame = { frame:GetComponents() }, min = { mn.X, mn.Y, mn.Z }, max = { mx.X, mx.Y, mx.Z } })
			end
		end
	end
	-- parts (the reel renderer's format)
	local parts, lights = {}, {}
	local oids, nOid = {}, 0
	local function oidOf(inst)
		local top = nil
		local a = inst.Parent
		while a and a ~= root do
			if a:IsA("Model") then top = a end
			a = a.Parent
		end
		if not top then return nil end
		-- (wrappers aren't stable table keys in the harness: tag the model itself)
		local id = top:GetAttribute("AuditOid")
		if not id then
			nOid += 1
			id = nOid
			top:SetAttribute("AuditOid", id)
		end
		return id
	end
	local function hidOf(inst)
		local a = inst.Parent
		while a and a ~= root do
			local h = a:GetAttribute("HolderId")
			if h then return h end
			a = a.Parent
		end
		return nil
	end
	local qparts = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency >= 0.98 and d.CanQuery then
			table.insert(qparts, { n = d.Name, s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { d.CFrame:GetComponents() }, hid = hidOf(d) })
		end
	end
	local function inGui(inst)
		local a = inst.Parent
		while a and a ~= root do
			if a:IsA("SurfaceGui") or a:IsA("ViewportFrame") or a:IsA("ScreenGui") or a:IsA("BillboardGui") then
				return true
			end
			a = a.Parent
		end
		return false
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.98 and not inGui(d) then
			local shape = "Block"
			if d.ClassName == "WedgePart" then shape = "Wedge" elseif d.ClassName == "Part" then shape = d.Shape.Name end
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			table.insert(parts, {
				n = d.Name, sh = shape, s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { d.CFrame:GetComponents() },
				col = { math.floor(d.Color.R * 255), math.floor(d.Color.G * 255), math.floor(d.Color.B * 255) },
				mat = d.Material.Name, tr = d.Transparency,
				gr = d:GetAttribute("Grain"), -- (v185: a real surface, World/Grain: its maps are in tools/assets/grain.json)
				art = d:GetAttribute("ArtDecal"), -- (a painting or poster: the decal World/Props puts on its front)
				af = d:GetAttribute("ArtFace"), -- (the face it's on, if not Front)
				m = mesh and { t = mesh.MeshType.Name, s = { mesh.Scale.X, mesh.Scale.Y, mesh.Scale.Z }, o = { mesh.Offset.X, mesh.Offset.Y, mesh.Offset.Z } } or nil,
				oid = oidOf(d),
				q = d.CanQuery or nil,
				tx = (function()
					local list = nil
					for _, t in d:GetChildren() do
						if t:IsA("Texture") then
							list = list or {}
							table.insert(list, { id = t.Texture, f = t.Face.Name, u = t.StudsPerTileU, v = t.StudsPerTileV, col = { t.Color3.R, t.Color3.G, t.Color3.B }, tr = t.Transparency })
						end
					end
					return list
				end)(),
				hid = hidOf(d),
				path = (function()
					local names, a = {}, d.Parent
					while a and a ~= root do
						table.insert(names, 1, a.Name)
						a = a.Parent
					end
					return table.concat(names, "/")
				end)(),
				ph = (function()
					local a = d.Parent
					while a and a ~= root do
						if a:IsA("Model") and Props.Models[keyOf(a)] then
							return keyOf(a)
						end
						a = a.Parent
					end
					return nil
				end)(),
			})
		elseif (d:IsA("PointLight") or d:IsA("SpotLight")) and d.Enabled and d.Parent and d.Parent:IsA("BasePart") then
			local p = d.Parent.CFrame.Position
			table.insert(lights, { p = { p.X, p.Y, p.Z }, col = { d.Color.R, d.Color.G, d.Color.B }, r = d.Range, b = d.Brightness })
		end
	end
	-- (v185) the soft shades under the furniture
	local shades = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "ContactShade" then
			table.insert(shades, { p = { d.CFrame.X, d.CFrame.Y + 0.01, d.CFrame.Z }, s = { d.Size.X, d.Size.Z }, tr = d:FindFirstChild("Shade").Transparency })
		end
	end
	-- every model's pivot (Kit/Dress models: the front is local -Z), for tools/house_audit.py
	local objs = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Model") then
			local okP, piv = pcall(function() return d.WorldPivot end)
			if okP and piv then
				local names, a = {}, d
				while a and a ~= root do
					table.insert(names, 1, a.Name)
					a = a.Parent
				end
				table.insert(objs, { path = table.concat(names, "/"), c = { piv:GetComponents() }, key = keyOf(d), oid = d:GetAttribute("AuditOid") })
			end
		end
	end
	-- (v176) writing: one TextLabel filling a face (World/Frost's words(): stocking names, letters, tags)
	local texts = {}
	for _, d in root:GetDescendants() do
		if d:IsA("SurfaceGui") and d.Name == "Words" and d.Parent and d.Parent:IsA("BasePart") then
			local t = d:FindFirstChildWhichIsA("TextLabel")
			if t then
				table.insert(texts, { n = "Words" .. d.Parent.Name, t = t.Text, font = t.Font.Name, f = d.Face.Name, col = { math.floor(t.TextColor3.R * 255), math.floor(t.TextColor3.G * 255), math.floor(t.TextColor3.B * 255) },
					s = { d.Parent.Size.X, d.Parent.Size.Y, d.Parent.Size.Z }, c = { d.Parent.CFrame:GetComponents() } })
			end
		end
	end
	fs.writeFile(out, serde.encode("json", { parts = parts, lights = lights, holders = holders, objs = objs, qparts = qparts, texts = texts, shades = shades }))
	print("shades:", #shades)
	print("stage:", #parts, "parts,", #holders, "placeholders ->", out)
	for _, h in holders do print("  ", h.key, h.entry.Id, ("%.1f x %.1f x %.1f"):format(h.max[1] - h.min[1], h.max[2] - h.min[2], h.max[3] - h.min[3])) end
end)
print(ok and "STAGE OK" or ("STAGE FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
