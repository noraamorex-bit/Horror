--!strict
--[[
	World/NightSky — the sky over the street and the air between (v186, the owner's screenshot: "The sky is just fully dark").

	Roblox's Atmosphere paints its Haze over the whole sky, and at night that haze is black: a haze of 2.6 hid the moon and the
	clouds entirely. So the haze stays at 0 (sky_test keeps it there); the distance still fades by Density, which only
	touches the world, not the sky. The skies are bright enough to survive the game's cold grade.
	While it's winter: moonlit clouds over snowy hills. After it: pale clouds over a low blue fog the street fades into.
]]
local Lighting = game:GetService("Lighting")

local NightSky = {}

-- (Creator Store skyboxes, checked: every face there, every edge joining up)
NightSky.Skies = {
	Snow = { -- 8130035005 "Winter Sky"
		SkyboxLf = "rbxassetid://8130019002",
		SkyboxFt = "rbxassetid://8130030368",
		SkyboxRt = "rbxassetid://8130026102",
		SkyboxBk = "rbxassetid://8130023900",
		SkyboxUp = "rbxassetid://8130015428",
		SkyboxDn = "rbxassetid://8130017819",
	},
	Clouds = { -- 94882066 "Winter night skybox" (just clouds; no snow in it)
		SkyboxLf = "rbxassetid://35253244",
		SkyboxFt = "rbxassetid://35253229",
		SkyboxRt = "rbxassetid://35253257",
		SkyboxBk = "rbxassetid://35253215",
		SkyboxUp = "rbxassetid://35253265",
		SkyboxDn = "rbxassetid://35253221",
	},
}

NightSky.Air = {
	-- the far houses soften, but you can see down the street
	House = { Density = 0.4, Offset = 0.2, Haze = 0, Glare = 0, Color = Color3.fromRGB(104, 118, 142), Decay = Color3.fromRGB(62, 72, 92) },
	-- thicker: past the street everything fades out, so the town never ends
	Lobby = { Density = 0.5, Offset = 0.12, Haze = 0, Glare = 0, Color = Color3.fromRGB(112, 124, 146), Decay = Color3.fromRGB(70, 80, 100) },
}

function NightSky.air(which: string)
	local atmosphere: any = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	for k, v in (NightSky.Air :: any)[which] do
		atmosphere[k] = v
	end
	atmosphere.Parent = Lighting
end

function NightSky.sky(winter: boolean)
	local sky: any = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	for k, v in (winter and NightSky.Skies.Snow or NightSky.Skies.Clouds) :: any do
		sky[k] = v
	end
	-- (the snowy sky has its moon in the picture; the other one gets Roblox's own)
	sky.StarCount = 0
	sky.CelestialBodiesShown = not winter
	sky.Parent = Lighting
end

return NightSky
