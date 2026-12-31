--[[
	Winter — the 2026 winter event's switch, and its words (v172, until Economy.Winter.Until).
	While it runs the storm outside is snow (client Atmosphere), the ground and the roofs are white (server
	World/Frost), and everything anyone says about the rain says snow instead: Winter.apply(Story) goes through every
	line once at start-up, on the server and on every client; Winter.text(s) is for the few lines that live elsewhere
	(the TV's screens, the road sign). After the event: nothing changes, not a word.
]]

local Economy = require(script.Parent.Economy)

local Winter = {}

function Winter.live(now: number?): boolean
	return Economy.winterLive(now)
end

-- (in this order: the longer phrase first)
local SWAPS = {
	{ "FLASH FLOOD WARNING", "BLIZZARD WARNING" },
	{ "flash flood warning", "blizzard warning" },
	{ "flash-flood warning", "blizzard warning" },
	{ "flood warning", "blizzard warning" },
	{ "Creek Road is flooded", "Creek Road is snowed in" },
	{ "Creek Road closed by flooding", "Creek Road closed by snow" },
	{ "Creek Road's going under", "Creek Road's snowing over" },
	{ "ROAD CLOSED\nFLOODING", "ROAD CLOSED\nSNOW" },
	{ "Heavy rain continues", "Heavy snow continues" },
	{ "slow when it rains", "slow when it snows" },
	{ "with this rain", "with this snow" },
	{ "until the rain swallows him", "until the snow swallows him" },
	{ "Rain's blowing in", "Snow's blowing in" },
	{ "Rain on the kitchen floor. Muddy prints", "Snow on the kitchen floor. Wet prints" },
	{ "light floods the rain", "light floods the snow" },
	{ "through the rain", "through the snow" },
	{ "down the flooded hill, headlights full of rain", "down the icy hill, headlights full of snow" },
	{ "out of the rain", "out of the snow" },
	{ "four soaked, shaking teenagers", "four frozen, shaking teenagers" },
	{ "into the wet grass of the back yard", "into the snow of the back yard" },
	{ "Rain on your face. Grass under your hands.", "Cold air on your face. Snow under your hands." },
	{ "The rain stops a little after five. Gray light, a dripping gutter", "The snow stops a little after five. Gray light, a white street" },
}

function Winter._swap(s: string): string
	for _, w in SWAPS do
		if string.find(s, w[1], 1, true) then
			s = string.gsub(s, (string.gsub(w[1], "%p", "%%%0")), (string.gsub(w[2], "%%", "%%%%")))
		end
	end
	return s
end

function Winter.text(s: string): string
	return Winter.live() and Winter._swap(s) or s
end

-- every string in a table of lines, in place (tables are only visited once)
function Winter._applyTo(t: any, seen: any?)
	local visited = seen or {}
	if visited[t] then
		return
	end
	visited[t] = true
	for k, v in t do
		if type(v) == "string" then
			local s = Winter._swap(v)
			if s ~= v then
				t[k] = s
			end
		elseif type(v) == "table" then
			Winter._applyTo(v, visited)
		end
	end
end

function Winter.apply(story: any): boolean
	if not Winter.live() then
		return false
	end
	Winter._applyTo(story)
	-- (v176) and a few things he only says at Christmas
	local his = story.HisLines
	local sets: { any } = {}
	if his and story.Winter then
		table.insert(sets, story.Winter)
	end
	if his and story.NewYear and Economy.newYearLive() then
		table.insert(sets, story.NewYear)
	end
	for _, set in sets do
		for kind, lines in set.HisLines or {} do
			for _, line in lines do
				if his[kind] and not table.find(his[kind], line) then
					table.insert(his[kind], line)
				end
			end
		end
	end
	return true
end

return Winter
