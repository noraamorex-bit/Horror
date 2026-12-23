-- cars_test (v178): the cars are Creator Store models now (World/Props), our own sedan and van underneath as the collider and the fallback.
-- Every one has a model named for it, stands on its road, driveway or garage floor (nothing under it), and the police car drives in with its
-- wheels on the road, its nose down the street, its lamps on the roof of whichever car it is, and stops in front of the house.
local H = require("./env")
local R = H.roblox
local T = 1000
H.clock = function() return T end
H.schedule = true
H.realModels = true
function H.flush(sec) for _ = 1, math.ceil(sec / 0.1) do T += 0.1; H.runDue() end end
local ok, err = pcall(function()
	local stops = {}
	H.services.TweenService = { Create = function(_, inst, _, goal)
		return { Play = function()
			local from = inst.Value
			for i = 0, 4 do
				inst.Value = from + (goal.Value - from) * i / 4
				local s = rawget(inst, "__signals")
				if s and s.Changed then s.Changed:Fire(inst.Value) end
				table.insert(stops, i)
			end
		end, Cancel = function() end, Completed = H.signal() }
	end }
	local ctx: any = {}
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Layout = H.load("Server/World/Layout")
	local Props = H.load("Server/World/Props")
	local Kit = H.load("Server/World/Kit")
	local world = H.Instance.new("Folder")
	-- 1. each kind: its model, its box, the ground under it
	for _, key in { "FamilyCar", "BlueCar", "GreenCar", "PoliceCar" } do
		assert(Props.Models[key] and Props.Models[key].Fit == "depth", key .. " has a model")
	end
	assert(Props.Models.Van, "the van has a model")
	local function under(m, y, what)
		local mn, mx = Props._localBox(m, R.CFrame.new())
		assert(mn.Y > y - 0.03, ("%s reaches %.2f under the ground"):format(what, y - mn.Y))
		assert(mn.Y < y + 0.1, ("%s floats %.2f"):format(what, mn.Y - y))
		return mx - mn
	end
	local car = Kit.sedan(world, R.CFrame.lookAt(R.Vector3.new(0, 0.45, 0), R.Vector3.new(1, 0.45, 0)), R.Color3.new(1, 0, 0), "GreenCar")
	local size = under(car, 0.45, "the sedan")
	assert(size.X > 14 and size.Z < 8.5, "it lies along the way it faces")
	assert(car:GetAttribute("PropKey") == "GreenCar", "its key")
	assert(math.abs(car:GetPivot().LookVector.X - 1) < 1e-3, "its pivot looks down its nose (World/Props turns the model by it)")
	under(Kit.van(world, R.CFrame.new(0, 0.45, 40), R.Color3.new(1, 1, 1)), 0.45, "the van")
	-- 2. the way down the street: clear of the parked van, off the curb, smooth
	local Drive = H.load("Server/World/Drive")
	local van = ctx.Layout.Outside.Van
	for _, park in { ctx.Layout.Outside.PoliceStop, R.Vector3.new(-7, 0, -75.5) } do
		local last = nil
		for x = -220, 240 do
			local cf = Drive.at(x, 0, park.X, park.Z)
			local reach = 3.35 * math.abs(cf.LookVector.X) + 7.9 * math.abs(cf.LookVector.Z) -- (half as wide as it is long, turned)
			assert(cf.Z + reach < -68.3, ("off the curb at x %d (%.1f)"):format(x, cf.Z + reach))
			assert(cf.Z - reach > -86, "on its own side of the road")
			if math.abs(x - van.X) < 17 then
				assert(cf.Z + reach < van.Z - 3.4, "past the van, not through it")
			end
			assert(not last or math.abs(cf.LookVector.Z - last) < 0.04, "it turns smoothly")
			last = cf.LookVector.Z
		end
	end
	-- 3. the police
	local Escape = H.load("Server/Services/EscapeService")
	local remotes = setmetatable({}, { __index = function() return { FireClient = function() end, FireAllClients = function() end, OnServerEvent = H.signal() } end })
	local ended = nil
	for k, v in {
		Remotes = remotes, World = { folder = function() return world end },
		Audio = { loopOn = function() return nil end, playAt = function() end, caption = function() end, play = function() end },
		Ending = { isOver = function() return false end, trigger = function(kind) ended = kind end },
		Util = { sessionPlayers = function() return {} end, activePlayers = function() return {} end },
		Intruder = { getState = function() return "Patrol" end, isHunting = function() return true end },
		Power = { onChanged = function() end, isOn = function() return true end }, Interaction = { prompt = function() end },
	} do ctx[k] = v end
	Escape.init(ctx)
	Escape.policeArrive() -- (called straight, its waits return at once)
	H.flush(1)
	local cop = world:FindFirstChild("PoliceCar")
	assert(cop, "the police car")
	assert(#stops >= 5, "it drives in " .. #stops .. " " .. table.concat(H.errors, "\n"))
	local mn = Props._localBox(cop, R.CFrame.new())
	assert(math.abs(mn.Y - 0.45) < 0.1, ("its wheels are on the road when it stops (%.2f)"):format(mn.Y))
	local at = cop:GetPivot()
	local stop = ctx.Layout.Outside.PoliceStop
	assert((R.Vector3.new(at.X, 0, at.Z) - R.Vector3.new(stop.X, 0, stop.Z)).Magnitude < 0.1, "it stops in front of the house")
	assert(at.LookVector.X > 0.99, "its nose down the street")
	for _, n in { "RedLamp", "BlueLamp" } do
		local l = cop:FindFirstChild(n)
		assert(l and l:GetAttribute("PropKeep"), n)
		assert(math.abs(l.Position.Y - at.Y - 3.1) < 0.05 and (l.Position - at.Position).Magnitude < 3.5, n .. " is on its roof")
	end
	H.flush(20)
	assert(ended, "then the night ends")
end)
print(ok and "CARS OK" or ("CARS FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
