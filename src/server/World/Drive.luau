--[[
	Drive (v178): a car coming down Alder Lane (towards +x): along its lane, past the gray van parked at the curb (they used to drive
	straight through it), pulling over over the last Drive.Pull studs, its nose turning with the road it takes; or pulling out again.
]]

local TweenService = game:GetService("TweenService")

local Drive = {}

Drive.Lane = -80.5 -- the lane's middle (the road is z -96 .. -68; the van stands z -75.3 .. -68.7)
Drive.Pull = 42

-- where the lane-to-curb line is at x: `park` = where it's parked (x, z), arriving at it (or leaving it)
function Drive.z(x: number, parkX: number, parkZ: number): number
	local k = math.clamp((Drive.Pull - math.abs(x - parkX)) / Drive.Pull, 0, 1)
	k = k * k * (3 - 2 * k)
	return Drive.Lane + (parkZ - Drive.Lane) * k
end

function Drive.at(x: number, y: number, parkX: number, parkZ: number): CFrame
	local z = Drive.z(x, parkX, parkZ)
	local dz = Drive.z(x + 0.5, parkX, parkZ) - Drive.z(x - 0.5, parkX, parkZ)
	return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x + 1, y, z + dz))
end

-- drives the model from one x to another; returns the tween (already playing)
function Drive.go(model: Model, fromX: number, toX: number, park: Vector3, t: number, dir: Enum.EasingDirection): Tween
	local y = model:GetPivot().Position.Y
	local value = Instance.new("NumberValue")
	value.Value = fromX
	value.Changed:Connect(function(x)
		if model.Parent then
			model:PivotTo(Drive.at(x, y, park.X, park.Z))
		end
	end)
	local tw = TweenService:Create(value, TweenInfo.new(t, Enum.EasingStyle.Quad, dir), { Value = toX })
	tw.Completed:Connect(function()
		value:Destroy()
	end)
	tw:Play()
	return tw
end

return Drive
