--[[
	Lens (v185) — the picture smears a little when you whip round, as a film camera's does: turning to look behind you with
	him in the room feels fast. Very light, gone the moment you stop. Computers and consoles only (on a phone every drag of
	the thumb is a fast turn), never on a slow device, and off with the camera-shake setting for whoever it bothers.
]]

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Lens = {}
local ctx

local FROM = 170 -- degrees a second: an ordinary look round stays sharp
local PER = 1 / 75
local MAX = 7

--[[ How blurred, at `speed` degrees a second. ]]
function Lens.amount(speed: number): number
	return math.clamp((speed - FROM) * PER, 0, MAX)
end

function Lens.init(c)
	ctx = c
end

function Lens.start()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local blur = Instance.new("BlurEffect")
	blur.Name = "Motion"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
	local last: Vector3? = nil
	local size = 0
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or dt <= 0 then
			return
		end
		local look = cam.CFrame.LookVector
		local want = 0
		if last and cam.CameraType ~= Enum.CameraType.Scriptable and not player:GetAttribute("LowPerf") and ctx.Settings.shakeOn() then
			local turned = math.deg(math.acos(math.clamp(look:Dot(last), -1, 1)))
			-- (a cut to another place isn't a turn)
			if turned < 70 then
				want = Lens.amount(turned / math.max(dt, 1 / 240))
			end
		end
		last = look
		size += (want - size) * math.min(1, dt * (want > size and 22 or 12))
		if size < 0.15 then
			size = 0
		end
		blur.Size = size
		blur.Enabled = size > 0
	end)
end

return Lens
