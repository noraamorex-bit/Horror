-- (v186) the night sky can be seen: no Haze anywhere (at night it paints the sky black), all six faces of both skies, the lobby's
-- air thicker than the house's, and nothing else in the game that puts the haze back
local H = require("./env")
local fs = require("@lune/fs")
local roblox = H.roblox
H.services.Lighting = H.wrap(roblox.Instance.new("Lighting"))
local L = H.services.Lighting
local Night = H.load("Server/World/NightSky")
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
end
for _, which in { "House", "Lobby" } do
	Night.air(which)
	local a = L:FindFirstChildOfClass("Atmosphere")
	assert(a.Haze == 0, which .. ": no haze over the sky")
	assert(a.Density >= 0.35 and a.Density <= 0.55, which .. ": the distance still fades")
end
assert(Night.Air.Lobby.Density > Night.Air.House.Density, "the lobby is foggier")
local n = 0
for _, c in L:GetChildren() do
	if c.ClassName == "Sky" or c.ClassName == "Atmosphere" then n += 1 end
end
assert(n == 2, "one sky, one atmosphere")
local function scan(dir: string)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			scan(p)
		elseif name:match("%.luau$") and name ~= "NightSky.luau" and name ~= "Prank.luau" then -- (the scare hides the sky for its second and a half, then puts back what was there)
			assert(not fs.readFile(p):find("%.Haze%s*="), p .. " sets the haze")
		end
	end
end
scan("../../src")
print("SKY OK")
