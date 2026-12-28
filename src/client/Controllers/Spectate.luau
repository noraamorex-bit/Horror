--[[
	Spectate — out of the night (caught twice, or escaped): the camera follows the friends still
	playing (tap / click to switch). With nobody left, it looks at the house from the street.
	Escaping starts it on its own (you never stand around in a room next door); the result
	card's SPECTATE button (ctx.Spectate.begin) does the same.
	(v183) Dead, not gone: the round goes through your friends and then him (you see where he's heading: tell them), and while
	the server says you can (attribute HauntAt, HauntService) HAUNT HIM makes a noise far from your friends for him to go and look at.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Spectate = {}
local ctx
local player = Players.LocalPlayer

local label: TextLabel
local reviveButton: TextButton? = nil
local hauntButton: TextButton? = nil
local watching: Player? = nil
local watchingHim = false
local active = false

local function living(): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		-- (in the secret ending even the ones tied to their chairs are worth watching)
		if p ~= player and p:GetAttribute("InGame") and (not p:GetAttribute("Captured") or p:GetAttribute("FinaleRole") == "Guest") and not p:GetAttribute("Escaped") then
			table.insert(list, p)
		end
	end
	return list
end

-- him, once he's in the house
local function himHumanoid(): Humanoid?
	local model = workspace:GetAttribute("IntruderState") ~= nil and workspace:FindFirstChild("Curtis", true) or nil
	local root = model and model:FindFirstChild("HumanoidRootPart", true)
	-- (offstage he's parked far away or under the house)
	if not root or not root:IsA("BasePart") or root.Position.Y < -16 or math.abs(root.Position.X) > 90 or math.abs(root.Position.Z) > 90 then
		return nil
	end
	return (model :: Instance):FindFirstChildOfClass("Humanoid")
end

local function followHim(): boolean
	local hum = himHumanoid()
	if not hum then
		return false
	end
	watching, watchingHim = nil, true
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	cam.CameraSubject = hum
	label.Text = "Watching HIM. Tell your friends where he is   ·   " .. (ctx.UI.isTouch() and "tap" or "click") .. " to switch"
	return true
end

local function follow(p: Player?)
	local cam = workspace.CurrentCamera
	watching, watchingHim = p, false
	local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
		label.Text = (player:GetAttribute("Escaped") and "You got out" or "You didn't make it") .. "   ·   watching " .. (p :: Player).DisplayName .. "   ·   " .. (ctx.UI.isTouch() and "tap" or "click") .. " to switch"
	else
		-- nobody left inside: the house from across the street
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(Vector3.new(2, 9, -78), Vector3.new(2, 15, -30))
		label.Text = player:GetAttribute("Escaped") and "You got out" or "You didn't make it"
	end
end

local function nextTarget()
	local list = living()
	if #list == 0 then
		follow(nil)
		return
	end
	local i = watching and table.find(list, watching) or 0
	-- (after the last friend, him)
	if i == #list and followHim() then
		return
	end
	follow(list[(i % #list) + 1])
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- the HAUNT HIM button: there while the server says it's possible, counting down while it isn't ready
local function refreshHaunt()
	local b = hauntButton
	if not b then
		return
	end
	local at = player:GetAttribute("HauntAt")
	b.Visible = active and type(at) == "number"
	if reviveButton then
		reviveButton.Position = UDim2.new(0.5, 0, 1, b.Visible and -152 or -84)
	end
	if not b.Visible then
		return
	end
	local left = math.ceil((at :: number) - serverNow())
	local ready = left <= 0
	b.AutoButtonColor = ready
	b.BackgroundColor3 = ready and Color3.fromRGB(240, 238, 232) or Color3.fromRGB(46, 46, 52)
	b.TextColor3 = ready and Color3.fromRGB(12, 12, 14) or Color3.fromRGB(190, 186, 178)
	b.Text = ready and ("👻  HAUNT HIM" .. (ctx.UI.isTouch() and "" or (ctx.UI.isGamepad() and "  (X)" or "  (E)"))) or ("👻  " .. left .. " s")
end

Spectate._refreshHaunt = refreshHaunt -- (tests)

local pressedAt = -1
local function haunt()
	local at = player:GetAttribute("HauntAt")
	if not active or type(at) ~= "number" or serverNow() < at or os.clock() - pressedAt < 0.6 then
		return
	end
	pressedAt = os.clock()
	if ctx.Effects then
		ctx.Effects.playSound("UISelect", nil, { Caption = false })
	end
	ctx.Remotes.Haunt:FireServer()
end

local manual = false -- watching by choice (escaped, or from a result card)

local function refresh()
	local out = player:GetAttribute("Dead") == true or player:GetAttribute("Escaped") ~= nil or manual
	local dead = out and workspace:GetAttribute("EndingActive") == nil
	if dead == active then
		return
	end
	active = dead
	label.Visible = dead
	refreshHaunt()
	if reviveButton then
		-- dead (not just watching after an escape), the night still going: you can come back
		local r = ctx.Config.Shop.Revive
		local offered = (r and r.Id > 0) or (tonumber(player:GetAttribute("ReviveCredits")) or 0) > 0
		reviveButton.Visible = dead and player:GetAttribute("Dead") == true and offered and ctx.EndingUI ~= nil
		if reviveButton.Visible and ctx.EndingUI then
			reviveButton.Text = ctx.EndingUI.reviveLabel()
		end
	end
	if dead then
		-- third person while watching
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMaxZoomDistance = 16
		player.CameraMinZoomDistance = 8
		task.delay(1.8, nextTarget)
	else
		watching, watchingHim = nil, false
		-- back in your own body: first person again
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end
end

function Spectate.init(c)
	ctx = c
	ctx.Spectate = Spectate
end

-- watch the friends still in the house (from a result card)
function Spectate.begin()
	manual = true
	refresh()
	if active then
		nextTarget()
	end
end

-- the night is over (an ending is playing): stop watching
function Spectate.stop()
	manual = false
	refresh()
end

function Spectate.start()
	local box = ctx.UI.box({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -36),
		Visible = false,
		Parent = ctx.UI.Root,
	}, { 5, 12 })
	label = ctx.UI.fitLabel({
		Text = "",
		TextSize = 16,
		Parent = box,
	}, 640)
	label:GetPropertyChangedSignal("Visible"):Connect(function()
		box.Visible = label.Visible
	end)
	reviveButton = ctx.UI.new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -84),
		Size = UDim2.fromOffset(240, 50),
		Text = "REVIVE",
		Font = ctx.UI.Font.Bold,
		TextSize = 18,
		TextColor3 = Color3.fromRGB(12, 12, 14),
		BackgroundColor3 = Color3.fromRGB(120, 230, 150),
		Visible = false,
		Parent = ctx.UI.Root,
	})
	ctx.UI.corner(reviveButton :: TextButton, 10)
	;(reviveButton :: TextButton).Activated:Connect(function()
		if ctx.EndingUI then
			ctx.EndingUI.revive()
		end
	end)
	hauntButton = ctx.UI.new("TextButton", {
		Name = "Haunt",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -84),
		Size = UDim2.fromOffset(240, 58),
		Text = "👻  HAUNT HIM",
		Font = ctx.UI.Font.Bold,
		TextSize = 20,
		TextColor3 = Color3.fromRGB(12, 12, 14),
		BackgroundColor3 = Color3.fromRGB(240, 238, 232),
		Visible = false,
		Parent = ctx.UI.Root,
	})
	ctx.UI.corner(hauntButton :: TextButton, 10)
	;(hauntButton :: TextButton).Activated:Connect(haunt)
	player:GetAttributeChangedSignal("HauntAt"):Connect(refreshHaunt)
	player:GetAttributeChangedSignal("ReviveCredits"):Connect(function()
		if reviveButton and reviveButton.Visible and ctx.EndingUI then
			reviveButton.Text = ctx.EndingUI.reviveLabel()
		end
	end)
	player:GetAttributeChangedSignal("Dead"):Connect(refresh)
	-- out of the house: straight to watching your friends (after the escape fade)
	player:GetAttributeChangedSignal("Escaped"):Connect(function()
		task.delay(player:GetAttribute("Escaped") and 1.2 or 0, refresh)
	end)
	workspace:GetAttributeChangedSignal("EndingActive"):Connect(function()
		if workspace:GetAttribute("EndingActive") then
			manual = false
		end
		refresh()
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not active or processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			haunt()
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonA then
			nextTarget()
		end
	end)
	-- whoever we're watching gets caught or escapes: move on
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if not active or acc < 0.25 then
			return
		end
		acc = 0
		refreshHaunt()
		if watchingHim then
			-- (gone, or the house is empty: back to whoever's left)
			if not himHumanoid() or #living() == 0 then
				watchingHim = false
				nextTarget()
			end
		elseif watching and (not watching.Parent or (watching:GetAttribute("Captured") and watching:GetAttribute("FinaleRole") ~= "Guest") or watching:GetAttribute("Escaped")) then
			nextTarget()
		elseif not watching and #living() > 0 then
			nextTarget()
		end
	end)
	refresh()
end

return Spectate
