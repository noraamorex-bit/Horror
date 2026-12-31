--!strict
--[[
	World/NightSky — the sky over the street and the air between (v186, the owner's screenshot: "The sky is just fully dark").

	(v187, still black with the haze gone:) Roblox multiplies the sky's picture by the time of day, and near midnight that's almost
	nothing: boosted 18x, the owner's screenshot had our clouds in it. So **the engine's clock stands at noon**, where the picture
	shows as it was painted (a night), and the light is what makes it night: a sun turned down to moonlight, standing where the moon
	stood at midnight. Never put ClockTime back to night. (The clock on the HUD is the game's own.)
	The distance fades with plain fog (FogStart / FogEnd / FogColor), the colour of the picture's horizon: it leaves the sky alone,
	where an Atmosphere hazes it. No Atmosphere at all (sky_test).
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

-- the horizon in each picture, which the far end of the street fades into
NightSky.Horizon = { Snow = Color3.fromRGB(42, 50, 62), Clouds = Color3.fromRGB(56, 78, 117) }

NightSky.Clock = 12.2 -- (see above)

NightSky.Air = {
	-- the far houses soften, but you can see down the street
	House = { FogStart = 40, FogEnd = 420, Brightness = 0.18 },
	-- thicker: past the street everything fades out, so the town never ends
	Lobby = { FogStart = 30, FogEnd = 290, Brightness = 0.22 },
}

function NightSky.air(which: string, winter: boolean)
	local old = Lighting:FindFirstChildOfClass("Atmosphere") -- (while there is one, Roblox ignores the fog)
	if old then
		old:Destroy()
	end
	for k, v in (NightSky.Air :: any)[which] do
		(Lighting :: any)[k] = v
	end
	Lighting.FogColor = winter and NightSky.Horizon.Snow or NightSky.Horizon.Clouds
	Lighting.ClockTime = NightSky.Clock
end

function NightSky.sky(winter: boolean)
	local sky: any = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	for k, v in (winter and NightSky.Skies.Snow or NightSky.Skies.Clouds) :: any do
		sky[k] = v
	end
	-- (the snowy sky has its moon in the picture; in the other one the sun wears Roblox's moon)
	sky.StarCount = 0
	sky.SunTextureId = "rbxasset://sky/moon.jpg"
	sky.SunAngularSize = 9
	sky.CelestialBodiesShown = not winter
	sky.Parent = Lighting
end

return NightSky
