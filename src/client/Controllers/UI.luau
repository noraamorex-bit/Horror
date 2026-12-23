--[[
	UI — shared helpers and the root ScreenGui. Everything scales with the screen,
	so the same layout works from a phone in landscape up to a 4K monitor.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = {}

UI.Font = {
	Title = Enum.Font.SpecialElite,
	-- everything you read mid-game is heavy and compact: bold body, black for emphasis
	Body = Enum.Font.GothamBold,
	Bold = Enum.Font.GothamBlack,
	Mono = Enum.Font.Code,
}

UI.Color = {
	Text = Color3.fromRGB(232, 228, 218),
	Dim = Color3.fromRGB(150, 146, 138),
	Panel = Color3.fromRGB(14, 14, 16),
	Paper = Color3.fromRGB(236, 230, 212),
	Ink = Color3.fromRGB(40, 36, 30),
	-- minimal and colourless: "accent" is just brighter white
	Accent = Color3.fromRGB(245, 245, 245),
	Good = Color3.fromRGB(215, 215, 215),
	Danger = Color3.fromRGB(255, 255, 255),
	Info = Color3.fromRGB(200, 200, 200),
	-- (v138 lobby) the one colour: a dried-blood red, used sparingly (accent bars, LEAVE, badges)
	Blood = Color3.fromRGB(196, 34, 34),
	-- dark glass behind lobby panels and buttons
	Glass = Color3.fromRGB(10, 10, 12),
}

function UI.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		(inst :: GuiObject).BorderSizePixel = 0
	end
	if props then
		local parent = props.Parent
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
		if children then
			for _, c in children do
				c.Parent = inst
			end
		end
		if parent then
			inst.Parent = parent
		end
	end
	return inst
end

function UI.corner(parent: Instance, radius: number?)
	return UI.new("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

function UI.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?)
	return UI.new("UIStroke", {
		Color = color or Color3.new(1, 1, 1),
		Thickness = thickness or 1,
		Transparency = transparency or 0.8,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function UI.padding(parent: Instance, px: number)
	return UI.new("UIPadding", {
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
		Parent = parent,
	})
end

-- A dark rounded box that hugs its contents (AutomaticSize XY): the standard backing for any
-- text shown over the game, so it reads on any background. `pad` = { vertical, horizontal }.
function UI.box(props: { [string]: any }, pad: { number }?): Frame
	local defaults = {
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = UI.Color.Panel,
		BackgroundTransparency = 0.28,
	}
	for k, v in props do
		defaults[k] = v
	end
	local f = UI.new("Frame", defaults)
	UI.corner(f, 8)
	UI.stroke(f, Color3.new(1, 1, 1), 1, 0.88)
	local pv, ph = (pad and pad[1]) or 6, (pad and pad[2]) or 12
	UI.new("UIPadding", {
		PaddingTop = UDim.new(0, pv),
		PaddingBottom = UDim.new(0, pv),
		PaddingLeft = UDim.new(0, ph),
		PaddingRight = UDim.new(0, ph),
		Parent = f,
	})
	return f
end

-- a label that grows to fit its text, wrapping at `maxWidth`
-- a label as wide as its text, up to maxWidth, then wrapping onto more lines.
-- (v153, the owner's screenshot: "Heavy. Okay, to the" and nothing more. AutomaticSize XY under a max-width
-- constraint wraps the text but keeps one line's height, so the rest was cut off. The width is measured and
-- set instead; only the height is automatic.)
local TextService = game:GetService("TextService")
function UI.fitLabel(props: { [string]: any }, maxWidth: number): TextLabel
	props.Size = props.Size or UDim2.new()
	props.AutomaticSize = Enum.AutomaticSize.XY
	props.TextWrapped = true
	local l = UI.label(props)
	local function fit()
		local ok, size = pcall(function()
			local plain = l.RichText and (string.gsub(l.Text, "<[^>]+>", "")) or l.Text
			return TextService:GetTextSize(plain, l.TextSize, l.Font, Vector2.new(maxWidth, math.huge))
		end)
		if ok and typeof(size) == "Vector2" and size.X > 0 then
			l.AutomaticSize = Enum.AutomaticSize.Y
			l.Size = UDim2.new(0, math.min(maxWidth, math.ceil(size.X) + 4), 0, 0)
		else
			l.AutomaticSize = Enum.AutomaticSize.XY
		end
	end
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(maxWidth, math.huge), Parent = l })
	pcall(function()
		l:GetPropertyChangedSignal("Text"):Connect(fit)
		l:GetPropertyChangedSignal("TextSize"):Connect(fit)
	end)
	fit()
	return l
end

function UI.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = UI.Font.Body,
		TextColor3 = UI.Color.Text,
		TextSize = 16,
		TextWrapped = true,
		RichText = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	return UI.new("TextLabel", defaults)
end

function UI.tween(inst: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local tw = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- hover in / out on a mouse (nothing on touch; and nothing where the events don't exist)
function UI.hover(b: GuiObject, enter: () -> (), leave: () -> ())
	pcall(function()
		b.MouseEnter:Connect(enter)
		b.MouseLeave:Connect(leave)
	end)
end

-- A button that frees the mouse while visible (first-person locks the cursor otherwise)
function UI.modal(parent: Instance)
	return UI.new("TextButton", {
		Name = "Modal",
		Modal = true,
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(1, 1),
		Parent = parent,
	})
end

-- Touch is the primary input right now (phones/tablets; also true after tapping on a touch laptop)
local touchNow = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local touchListeners = {}

function UI.isTouch(): boolean
	return touchNow
end

function UI.onTouchChanged(fn: (boolean) -> ())
	table.insert(touchListeners, fn)
end

local function setTouch(v: boolean)
	if v ~= touchNow then
		touchNow = v
		for _, fn in touchListeners do
			task.spawn(fn, v)
		end
	end
end

UserInputService.LastInputTypeChanged:Connect(function(t)
	if t == Enum.UserInputType.Touch then
		setTouch(true)
	elseif t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.MouseButton1 or t.Name:find("Gamepad") then
		setTouch(false)
	end
end)

function UI.isGamepad(): boolean
	return UserInputService:GetLastInputType().Name:find("Gamepad") ~= nil
end

-- (v177, the owner's screenshot: the dark edges of the screen stopped short of a notch phone's sides, two hard vertical lines)
-- a full-screen effect covers the whole display, not only the part clear of the notch
function UI.fullscreen(gui: any)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	return gui
end

-- ...and a black in one of our own guis (they keep clear of the notch) reaches past their edges
function UI.bleed(f: any)
	local s, p, a = f.Size, f.Position, f.AnchorPoint
	f.Size = UDim2.new(1.3, 0, s.Y.Scale >= 1 and 1.3 or s.Y.Scale, s.Y.Offset)
	f.AnchorPoint = Vector2.new(0.5, s.Y.Scale >= 1 and 0.5 or a.Y)
	f.Position = UDim2.new(0.5, 0, s.Y.Scale >= 1 and 0.5 or p.Y.Scale, p.Y.Offset)
	return f
end

function UI.init(ctx)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	UI.PlayerGui = playerGui
	UI.Root = UI.new("ScreenGui", {
		Name = "HomeAlone",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5,
		Parent = playerGui,
	})
	-- overlays that must sit above everything (fades, ending)
	UI.Top = UI.new("ScreenGui", {
		Name = "HomeAloneTop",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 20,
		Parent = playerGui,
	})
	pcall(function()
		(UI.Root :: any).ClipToDeviceSafeArea = false;
		(UI.Top :: any).ClipToDeviceSafeArea = false
	end)
	-- (under everything: the edges that darken with fear, the red of the secret ending)
	UI.Edges = UI.fullscreen(UI.new("ScreenGui", {
		Name = "HomeAloneEdges",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 4,
		Parent = playerGui,
	}))
	local scale = UI.new("UIScale", { Parent = UI.Root })
	local topScale = UI.new("UIScale", { Parent = UI.Top })
	local function rescale()
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		-- (v104, a player: "unnecessary mobile UI for pc players". The HUD is laid out for a phone;
		-- on a 1080p monitor it was blown up 1.3x: chunky buttons and huge text. With a mouse and
		-- keyboard it stays at about its real size.)
		-- (a phone, or a console on a TV across the room: the big layout)
		local s = if touchNow or UI.isGamepad() then math.clamp(math.min(v.X / 1100, v.Y / 620), 0.62, 1.3)
			else math.clamp(math.min(v.X / 1320, v.Y / 742), 0.72, 1.05)
		scale.Scale = s
		topScale.Scale = s
		UI.Scale = s
	end
	UI.Scale = 1
	rescale()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(rescale)
	-- (picking up a pad, or touching the screen: the other layout)
	UserInputService.LastInputTypeChanged:Connect(function()
		task.defer(rescale)
	end)
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	-- every button in every screen clicks when pressed
	local function hook(inst: Instance)
		if inst:IsA("GuiButton") and not inst:GetAttribute("Silent") then
			inst.Activated:Connect(function()
				if ctx.Effects then
					ctx.Effects.playSound("UIClick", nil, { Caption = false })
				end
			end)
		end
	end
	for _, d in playerGui:GetDescendants() do
		hook(d)
	end
	playerGui.DescendantAdded:Connect(hook)
	ctx.UI = UI
end

return UI
