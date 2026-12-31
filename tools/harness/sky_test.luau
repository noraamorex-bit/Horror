-- (v187) the night sky can be seen: the engine's clock stands at noon (Roblox blacks the sky's picture out at night) with the light
-- turned down to moonlight, no Atmosphere (it hazes the sky and switches the fog off), all six faces of both skies, the lobby
-- foggier than the house, and nothing else in the game that puts the clock back to night
local H = require("./env")
local fs = require("@lune/fs")
local roblox = H.roblox
H.services.Lighting = H.wrap(roblox.Instance.new("Lighting"))
local L = H.services.Lighting
local Night = H.load("Server/World/NightSky")
roblox.Instance.new("Atmosphere").Parent = H.unwrap and H.unwrap(L) or L
for _, winter in { true, false } do
	Night.sky(winter)
	local sky = L:FindFirstChildOfClass("Sky")
	local seen = {}
	for _, f in { "SkyboxLf", "SkyboxFt", "SkyboxRt", "SkyboxBk", "SkyboxUp", "SkyboxDn" } do
		local id = tostring(sky[f]):match("%d%d%d%d+")
		assert(id and not seen[id], f .. " has its own picture")
		seen[id] = true
	end
	assert(sky.CelestialBodiesShown == not winter, "one moon")
	assert(sky.SunTextureId:find("moon"), "no sun in the night")
	for _, which in { "House", "Lobby" } do
		Night.air(which, winter)
		assert(L.ClockTime > 9 and L.ClockTime < 15, which .. ": the clock stands at noon")
		assert(L.Brightness > 0 and L.Brightness <= 0.35, which .. ": moonlight, not sunlight")
		assert(L.FogStart < L.FogEnd and L.FogEnd >= 250 and L.FogEnd <= 500, which .. ": the distance fades")
		assert(L.FogColor.B < 0.5, which .. ": into the night")
		assert(not L:FindFirstChildOfClass("Atmosphere"), which .. ": no Atmosphere")
	end
end
assert(Night.Air.Lobby.FogEnd < Night.Air.House.FogEnd, "the lobby is foggier")
local n = 0
for _, c in L:GetChildren() do
	if c.ClassName == "Sky" then n += 1 end
end
assert(n == 1, "one sky")
-- (the scare goes black for its second and a half and the dawn ending has its own clock; both put back what was there)
local MAY = { ["NightSky.luau"] = true, ["Prank.luau"] = true, ["Ending.luau"] = true }
local function scan(dir: string)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			scan(p)
		elseif name:match("%.luau$") and not MAY[name] then
			local src = fs.readFile(p)
			for _, bad in { "ClockTime%s*=", "TimeOfDay%s*=", "SetMinutesAfterMidnight", "Instance%.new%(\"Atmosphere\"", "Lighting%.Brightness = [%d]" } do
				assert(not src:find(bad), p .. " sets the sky's clock or air: " .. bad)
			end
		end
	end
end
scan("../../src")
print("SKY OK")
