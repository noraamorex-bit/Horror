--[[
	PowerService — the house's electricity.

	Main breaker (garage) + per-room switches. Anything electric registers here and
	reacts to power changes: lights, TV, microwave, fridge hum, garage opener, Wi-Fi.
]]

local Power = {}
local ctx

local mainOn = true
local switches = {} -- room -> bool
local lights = {} -- { {Room, Bulb, Light, Brightness} }
local plates = {} -- light switch plates (Power.registerSwitch)
local listeners = {}
local staticLit = {} -- room -> true (battery lanterns, fire, etc.)
local flickering = false

local OFF_COLOR = Color3.fromRGB(90, 88, 84)

-- (v133) a room's lights forced on or off for a moment (the room scare), whatever its switch says
local overrides: { [string]: boolean } = {}

function Power.init(c)
	ctx = c
end

function Power.reset()
	mainOn = true
	switches = {}
	plates = {}
	lights = {}
	staticLit = {}
	overrides = {}
	flickering = false
	workspace:SetAttribute("Power", true)
	-- drop listeners that belonged to the old world
	local kept = {}
	for _, l in listeners do
		if not l.Owner then
			table.insert(kept, l)
		end
	end
	listeners = kept
end

-- (v185) a cloth shade with the bulb on glows from inside, as cloth does (its own light only ever lit the room: from
-- outside the shade looked dead)
local SHADE_NAMES = { LampShade = true, SconceShade = true }
local function glow(entry, on: boolean)
	for _, s in entry.Shades do
		s.Part.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		s.Part.Color = on and s.Lit or s.Off
	end
end

local function shadesOf(bulb: BasePart, warm: Color3)
	local list = {}
	local m = bulb.Parent
	if m and m:IsA("Model") then
		for _, c in m:GetChildren() do
			if c:IsA("BasePart") and SHADE_NAMES[c.Name] and c.Material ~= Enum.Material.Metal then
				local o = c.Color
				-- (dim: a glow you can look at, under the bloom)
				table.insert(list, { Part = c, Off = o, Lit = Color3.new(o.R * warm.R * 0.62, o.G * warm.G * 0.56, o.B * warm.B * 0.46) })
			end
		end
	end
	return list
end

local function applyLight(entry)
	local forced = overrides[entry.Room]
	local on = mainOn and (if forced ~= nil then forced else switches[entry.Room] == true)
	if entry.Light then
		entry.Light.Enabled = on
	end
	entry.Bulb.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
	entry.Bulb.Color = on and entry.OnColor or OFF_COLOR
	glow(entry, on)
end

local function refreshRoom(room)
	for _, entry in lights do
		if entry.Room == room then
			applyLight(entry)
		end
	end
end

local function refreshAll()
	for _, entry in lights do
		applyLight(entry)
	end
end

-- light may be nil for a bulb that only glows (fairy lights between the ones that shine)
function Power.registerLight(room: string, bulb: BasePart, light: Light?)
	-- each bulb keeps its own warm colour while it's on
	local entry = { Room = room, Bulb = bulb, Light = light, OnColor = bulb.Color, Shades = shadesOf(bulb, bulb.Color) }
	table.insert(lights, entry)
	applyLight(entry)
end

-- (Roblox shows one prompt per key: the second switch of a double plate, and the garage's next to
-- the door opener, take the secondary key so both show)
function Power.registerSwitch(room: string, plate: BasePart)
	local secondary = room == "Garage"
	for _, other in plates do
		if other.Parent and (other.Position - plate.Position).Magnitude < 2.5 then
			secondary = true
		end
	end
	table.insert(plates, plate)
	local prompt
	prompt = ctx.Interaction.prompt(plate, {
		Action = "Light switch",
		Object = ctx.Rooms.ByName[room] and ctx.Rooms.ByName[room].Display or room,
		Distance = 6,
		Key = secondary and Enum.KeyCode.R or nil,
	}, function(player)
		Power.setSwitch(room, not switches[room], player)
	end)
	return prompt
end

function Power.setSwitch(room: string, on: boolean, player: Player?)
	switches[room] = on
	refreshRoom(room)
	local r = ctx.Rooms.ByName[room]
	if r then
		ctx.Audio.playAt("LightSwitch", r.Center + Vector3.new(0, 5, 0), { Caption = false })
	end
	if player and not mainOn then
		ctx.Audio.caption("The switch clicks. Nothing happens.", nil, nil, { player })
	end
end

function Power.isOn(): boolean
	return mainOn
end

function Power.isRoomSwitchOn(room: string): boolean
	return switches[room] == true
end

function Power.setMain(on: boolean, reason: string?)
	if mainOn == on then
		return
	end
	mainOn = on
	refreshAll()
	workspace:SetAttribute("Power", on)
	for _, l in listeners do
		if not l.Owner or l.Owner.Parent then
			task.spawn(l.Fn, on, reason)
		end
	end
end

-- owner: optional world Instance; the listener is dropped when the world is rebuilt
function Power.onChanged(fn, owner: Instance?)
	table.insert(listeners, { Fn = fn, Owner = owner })
end

function Power.setStaticLit(room: string, lit: boolean)
	staticLit[room] = lit or nil
end

-- Is this position lit by the house lighting (not counting flashlights)?
function Power.isLit(pos: Vector3): boolean
	local room = ctx.Rooms.find(pos)
	if not room then
		return false
	end
	if staticLit[room.Name] then
		return true
	end
	if overrides[room.Name] ~= nil then
		return mainOn and overrides[room.Name]
	end
	return mainOn and switches[room.Name] == true and not flickering
end

-- (v133) the room scare: one room's lights through a sequence of { on, seconds } steps, on or off whatever its
-- switch says (a dark room's lights stutter on by themselves); then the switch is left at `finish`. Yields.
-- Nothing (false) while the main breaker is off.
function Power.flickerRoom(room: string, steps: { { any } }, finish: boolean?): boolean
	if not mainOn then
		return false
	end
	for _, step in steps do
		if not mainOn then
			break
		end
		overrides[room] = step[1] == true
		refreshRoom(room)
		task.wait(step[2])
	end
	overrides[room] = nil
	if finish ~= nil then
		switches[room] = finish
	end
	refreshRoom(room)
	return true
end

-- Storm flicker: lights stutter, then return. Does not change the main breaker.
function Power.flicker(duration: number)
	if not mainOn or flickering then
		return
	end
	flickering = true
	local t0 = os.clock()
	local rng = Random.new()
	while os.clock() - t0 < duration and mainOn do
		local off = rng:NextNumber() < 0.55
		for _, entry in lights do
			if switches[entry.Room] then
				if entry.Light then
					entry.Light.Enabled = not off
				end
				entry.Bulb.Material = off and Enum.Material.SmoothPlastic or Enum.Material.Neon
				glow(entry, not off)
			end
		end
		task.wait(rng:NextNumber(0.05, 0.25))
	end
	flickering = false
	refreshAll()
end

function Power.start()
	workspace:SetAttribute("Power", mainOn)
end

return Power
