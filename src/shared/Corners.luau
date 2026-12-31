--[[
	Corners (v188) — where he can look at you round a corner from (the owner: "we see him rarely peeking at us from a turn and when we
	look at him he slowly goes away. And we can't see him after that").

		Corners.list(Layout) -> { Corner }          every one the house has, worked out from its floor plan: both sides of both jambs
		                                            of every inside doorway and arch, and the ends of the walls in the front hall
		Corners.near(list, at, floorY) -> { Corner } the ones worth trying from there (what the server sends)
		Corners.pick(list, eye, look, floorY, params, opts?) -> Corner?, duck
			the best one from where you stand (client), with his places worked out for your angle: in front of you but not where you're
			looking, wholly out of your sight at Hidden, his face just showing at Out, nothing in the way of either
			opts: { Min, Max: how far off (studs), Turn: how far off to the side (degrees), Ok: (corner) -> boolean }

	He stands at Hidden, a side step brings part of him round to Out, and from Hidden he can go on along the wall to Away.
]]

local Corners = {}

local V = Vector3.new

Corners.Min = 10
Corners.Max = 34
Corners.Turn = 60
Corners.Behind = 1.9 -- from the wall to the middle of him
Corners.Beside = { 1.3, 2, 2.8, 3.6, 4.4 } -- from the jamb to the middle of him, hidden: as far along as your angle needs
Corners.Inside = { 1.5, 2.1, 2.8, 3.6 } -- inside a doorway you're looking past: from the wall to the middle of him, hidden
Corners.Walk = 2.4 -- and how far he goes on along the wall afterwards
Corners.Head = 8.5 -- his face above the floor

export type Corner = {
	Id: string,
	FloorY: number,
	Jamb: Vector3, -- the edge of the wall, on its middle line
	Along: Vector3, -- from the opening into the wall
	Behind: Vector3, -- his side of it
	Hidden: Vector3, -- (Corners.pick fits these three to where you stand)
	Out: Vector3,
	Away: Vector3,
}

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

local function make(id: string, jamb: Vector3, along: Vector3, behind: Vector3): Corner
	local hidden = jamb + along * Corners.Beside[1] + behind * Corners.Behind
	return { Id = id, FloorY = jamb.Y, Jamb = jamb, Along = along, Behind = behind, Hidden = hidden, Out = hidden - along * 1.75, Away = hidden + along * Corners.Walk }
end

-- the wall ends that aren't openings: the basement stairs' box stands in the middle of the front hall (Layout.InteriorWalls)
local ENDS = {
	{ "HallBox", "Ground", V(6, 0, -0.4), V(1, 0, 0), V(0, 0, -1) },
	{ "HallBoxBack", "Ground", V(6, 0, 22), V(1, 0, 0), V(0, 0, 1) },
}

function Corners.list(Layout: any): { Corner }
	local out = {}
	local function wall(spec: any, skipOutside: boolean?)
		local y = Layout.Y[spec.floor]
		local alongX = spec.z1 == spec.z2
		for _, op in spec.openings or {} do
			if (op.kind ~= "door" and op.kind ~= "arch") or op.exterior then
				continue
			end
			for _, e in { -1, 1 } do
				for _, side in { -1, 1 } do
					local at = op.at + e * op.w / 2
					local jamb = alongX and V(at, y, spec.z1) or V(spec.x1, y, at)
					local along = alongX and V(e, 0, 0) or V(0, 0, e)
					local behind = alongX and V(0, 0, side) or V(side, 0, 0)
					table.insert(out, make((op.id or ("Arch" .. tostring(op.at))) .. (e < 0 and "a" or "b") .. (side < 0 and "1" or "2"), jamb, along, behind))
				end
			end
		end
	end
	for _, spec in Layout.InteriorWalls do
		wall(spec)
	end
	for _, spec in Layout.ExteriorWalls do
		wall(spec) -- (the door to the garage)
	end
	for _, e in ENDS do
		local jamb = e[3] :: Vector3
		table.insert(out, make(e[1], V(jamb.X, Layout.Y[e[2]], jamb.Z), e[4], e[5]))
	end
	return out
end

function Corners.near(list: { Corner }, at: Vector3, floorY: number): { Corner }
	local out = {}
	for _, c in list do
		local d = flat(c.Hidden - at).Magnitude
		if math.abs(c.FloorY - floorY) < 2 and d > Corners.Min - 2 and d < Corners.Max + 4 then
			table.insert(out, c)
		end
	end
	return out
end

function Corners.pick(list: { Corner }, eye: Vector3, look: Vector3, floorY: number, params: RaycastParams, opts: any?): (Corner?, number)
	local o = opts or {}
	local minD, maxD, turn = o.Min or Corners.Min, o.Max or Corners.Max, math.cos(math.rad(o.Turn or Corners.Turn))
	local f = flat(look)
	if f.Magnitude < 0.05 then
		return nil, 0
	end
	f = f.Unit
	local overlap = OverlapParams.new()
	overlap.FilterType = params.FilterType
	overlap.FilterDescendantsInstances = params.FilterDescendantsInstances
	overlap.RespectCanCollide = true
	local function stands(feet: Vector3): boolean
		local down = workspace:Raycast(feet + V(0, 3, 0), V(0, -4, 0), params)
		if not down or math.abs(down.Position.Y - floorY) > 0.6 then
			return false
		end
		return #workspace:GetPartBoundsInBox(CFrame.new(feet + V(0, 4.6, 0)), V(1.5, 6.6, 1.5), overlap) == 0
	end
	local function blocked(p: Vector3): boolean
		return workspace:Raycast(eye, p - eye, params) ~= nil
	end
	-- (a little to the side of what you're looking at, not too near, not lost in the distance)
	local tries = {}
	for _, c in list do
		local to = flat(c.Out - eye)
		local d = to.Magnitude
		if math.abs(c.FloorY - floorY) > 2 or d < minD or d > maxD or f:Dot(to.Unit) < turn then
			continue
		end
		local ang = math.deg(math.acos(math.clamp(f:Dot(to.Unit), -1, 1)))
		table.insert(tries, { C = c, S = -math.abs(d - 18) * 0.6 - math.abs(ang - 22) * 0.12 })
	end
	table.sort(tries, function(x, y)
		return x.S > y.S
	end)
	for _, t in tries do
		local c: Corner = t.C
		local to = flat(c.Hidden - eye)
		-- (his side of the wall has to be the far one, or he'd be standing in the room with you)
		if to:Dot(c.Behind) < 1 or (o.Ok and not o.Ok(c)) then
			continue
		end
		local right = V(-to.Z, 0, to.X).Unit
		local function unseen(at: Vector3): boolean
			for _, y in { 5, 8.4, 2 } do
				for _, s in { 0.95, -0.95, 0 } do
					if not blocked(at + right * s + V(0, y, 0)) then
						return false
					end
				end
			end
			return true
		end
		-- (both his eyes, and no more of him than that)
		local function shows(at: Vector3): number?
			for _, d in { 0, 0.9, 1.8 } do
				local face = at + V(0, Corners.Head - d, 0)
				if not blocked(face + right * 0.35) and not blocked(face - right * 0.35) and not blocked(face - V(0, 0.8, 0)) then
					return d
				end
			end
			return nil
		end
		-- two ways: along the wall from behind the jamb (you're facing the opening), or straight out of the doorway (you're
		-- looking along the wall it's in: down a hall)
		local hidden, out, duck, back = nil, nil, 0, c.Along
		local function try(base: Vector3, dir: Vector3, from: { number }, to0: number)
			local k0 = nil
			for _, k in from do
				if unseen(base + dir * k) then
					k0 = k
					break
				end
			end
			if not k0 or not stands(base + dir * k0) then
				return
			end
			for k = k0 - 0.6, to0, -0.3 do
				local d = shows(base + dir * k)
				if d then
					if stands(base + dir * k) then
						hidden, out, duck, back = base + dir * k0, base + dir * k, d, dir
					end
					return
				end
			end
		end
		local slant = math.abs(to.Unit:Dot(c.Behind))
		if slant > 0.55 then
			try(c.Jamb + c.Behind * Corners.Behind, c.Along, Corners.Beside, -1.5)
		elseif to:Dot(c.Along) < 0 then
			try(c.Jamb - c.Along * 1.25, c.Behind, Corners.Inside, -0.4)
		end
		if not hidden or not out then
			continue
		end
		local away = hidden
		for k = 1, 4 do
			local p = hidden + back * Corners.Walk * k / 4
			if not stands(p) or not unseen(p) then
				break
			end
			away = p
		end
		local best = table.clone(c)
		best.Hidden, best.Out, best.Away = hidden, out, away
		return best, duck
	end
	return nil, 0
end

return Corners
