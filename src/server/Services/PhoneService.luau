--[[
	PhoneService — everyone's cell phone.

	• Texts arrive over Wi-Fi (Story.Texts), and stop when the power (router) dies.
	• Cell calls to 911: only possible from Act III onward, only with signal, and the
	  call takes CellCallDuration seconds of holding while standing in signal. Talking is noisy.
]]

local Phone = {}
local ctx

local inbox = {} -- player -> list of {From, Body, Time, Thread, Mine}
local pending = {} -- player -> { Thread, Options, OnPick } a reply the player can send
local calling = {} -- player -> progress seconds
local delivered = {} -- key -> true
local lastText = 0
local lineShown = {} -- player -> how many dispatcher lines they've seen this call

function Phone.init(c)
	ctx = c
end

function Phone.reset()
	for p in inbox do
		ctx.Remotes.Texts:FireClient(p, { Messages = {} })
	end
	inbox = {}
	pending = {}
	calling = {}
	delivered = {}
	lastText = 0
	lineShown = {}
end

local function push(player: Player)
	local r = pending[player]
	ctx.Remotes.Texts:FireClient(player, {
		Messages = inbox[player] or {},
		Reply = r and { Thread = r.Thread, Options = r.Options } or nil,
	})
end

function Phone.deliver(player: Player, from: string, body: string)
	inbox[player] = inbox[player] or {}
	table.insert(inbox[player], { From = from, Body = body, Thread = from, Time = ctx.Director and ctx.Director.clockString() or "" })
	push(player)
	lastText = os.clock() -- (v188: every text, not only the scheduled ones: Director.isQuiet)
	ctx.Remotes.Notify:FireClient(player, from .. ": " .. body:split("\n")[1], "text")
	ctx.Audio.playFor(player, "PhoneVibrate")
end

-- Let the player text back in a thread: they pick one of `options` on their phone; it's sent
-- as their message and onPick(index) runs. Unanswered after `timeout` seconds: the first one.
function Phone.ask(player: Player, thread: string, options: { string }, onPick: ((number) -> ())?, timeout: number?)
	local mine = { Thread = thread, Options = options, OnPick = onPick }
	pending[player] = mine
	push(player)
	-- a beat after whatever came just before
	task.delay(3, function()
		if pending[player] == mine then
			ctx.Remotes.Notify:FireClient(player, "Open your phone to reply to " .. thread, "info")
		end
	end)
	task.delay(timeout or 75, function()
		if pending[player] == mine then
			Phone.answer(player, 1)
		end
	end)
end

function Phone.answer(player: Player, index: number)
	local r = pending[player]
	if not r or type(index) ~= "number" or not r.Options[index] then
		return
	end
	pending[player] = nil
	inbox[player] = inbox[player] or {}
	table.insert(inbox[player], { From = "You", Body = r.Options[index], Thread = r.Thread, Mine = true, Time = ctx.Director and ctx.Director.clockString() or "" })
	push(player)
	if r.OnPick then
		task.spawn(r.OnPick, index)
	end
end

-- when the last scheduled text came in (the Director keeps scares a few seconds clear of it)
function Phone.lastTextAt(): number
	return lastText
end

-- Called by the Director every second with the current act and act time. A text that is due
-- waits for a quiet moment (quiet = nothing being thought or said, no scare just now), one text at
-- a time.
function Phone.update(act: string, actTime: number, quiet: boolean?)
	local texts = ctx.Story.Texts[act]
	if not texts or quiet == false or os.clock() - lastText < 8 then
		return
	end
	for i, t in texts do
		local key = act .. i
		if not delivered[key] and actTime >= t.At * ctx.Config.TimeScale then
			delivered[key] = true
			local sent = false
			if ctx.Power.isOn() then -- Wi-Fi needs power
				for _, p in ctx.Util.sessionPlayers() do
					if not t.Role or p:GetAttribute("Role") == t.Role then
						Phone.deliver(p, t.From, t.Body)
						sent = true
					end
				end
			end
			if sent then
				lastText = os.clock()
				return
			end
		end
	end
end

local function canCall911(): boolean
	local act = ctx.Director and ctx.Director.getAct()
	return (act == "SomeoneElse" or act == "Guest") and not workspace:GetAttribute("Endless")
end

-- start a 911 call on your cell (it connects only where there's a bar of signal)
function Phone.startCall(player: Player): boolean
	if not player:GetAttribute("InGame") or player:GetAttribute("Captured") then
		return false
	end
	if not canCall911() then
		ctx.Audio.caption(ctx.Story.Calls.NotYet[1], nil, nil, { player })
		return false
	end
	if ctx.Escape.helpCalled() then
		ctx.Audio.caption("Help is already on the way.", nil, nil, { player })
		return false
	end
	if (player:GetAttribute("Signal") or 0) <= 0 then
		ctx.Audio.caption("No Service. The call won't connect.", nil, nil, { player })
		return false
	end
	calling[player] = calling[player] or 0
	player:SetAttribute("Calling", true)
	return true
end

-- The one bar of signal, at the upstairs bathroom window: a "Call 911" prompt right there, so
-- nobody has to know the phone has a call button. It shows only while a call can be made.
local signalPrompt: ProximityPrompt? = nil
function Phone.setupSignalSpot(part: BasePart)
	local prompt = ctx.Interaction.prompt(part, {
		Name = "Call911",
		Action = "Call 911",
		Object = "One bar of signal",
		Hold = 0.3,
		Distance = 3.5, -- (close enough that you're standing in the signal when you press it)
	}, function(player)
		Phone.startCall(player) -- (v157: no extra line: the call bar and the dispatcher's first words say it)
	end)
	prompt.Enabled = false
	signalPrompt = prompt
end

-- where the bar of signal is (act III's first thoughts: who's standing right there)
function Phone.signalSpot(): Vector3?
	local prompt = signalPrompt
	local part = prompt and prompt.Parent
	if part and part:IsA("BasePart") then
		return part.Position
	end
	return nil
end

function Phone.start()
	ctx.Remotes.Phone.OnServerEvent:Connect(function(player, action)
		if not player:GetAttribute("InGame") or player:GetAttribute("Captured") then
			return
		end
		if action == "CallStart" then
			Phone.startCall(player)
		elseif action == "CallStop" then
			player:SetAttribute("Calling", nil)
		elseif action == "Out" or action == "Away" then
			-- (v147: the phone in your hand, for everyone to see: client Actions)
			player:SetAttribute("PhoneOut", action == "Out" or nil)
		end
	end)
	ctx.Remotes.PhoneReply.OnServerEvent:Connect(function(player, index)
		Phone.answer(player, index)
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(p)
		calling[p] = nil
		lineShown[p] = nil
		inbox[p] = nil
		pending[p] = nil
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(0.25)
			local prompt = signalPrompt
			if prompt and prompt.Parent then
				prompt.Enabled = canCall911() and not ctx.Escape.helpCalled()
			end
			for player, progress in calling do
				if not player.Parent or not player:GetAttribute("Calling") then
					continue
				end
				if player:GetAttribute("Captured") or (player:GetAttribute("Signal") or 0) <= 0 then
					player:SetAttribute("Calling", nil)
					ctx.Audio.caption("Call dropped - you lost the signal.", nil, nil, { player })
					continue
				end
				progress += dt
				calling[player] = progress
				-- (Normal: a short whispered call he can miss. The logs: most groups never got a call
				-- through: 15 s standing at the window, talking loud enough for him to charge every 2 s)
				local hard = workspace:GetAttribute("Difficulty") == "Hard"
				local H = ctx.Config.Help
				local total = hard and H.CellCallDuration or (H.CellCallDurationNormal or H.CellCallDuration)
				player:SetAttribute("CallProgress", progress / total)
				-- talking is noisy (whispering, less so)
				local root = ctx.Util.getRoot(player)
				local every = hard and 2 or 3
				if root and math.floor(progress * 4) % (every * 4) == 0 then
					ctx.Noise.emit(root.Position, hard and ctx.Config.Noise.PhoneCall or (ctx.Config.Noise.PhoneWhisper or ctx.Config.Noise.PhoneCall), "Voice", player)
				end
				-- (v157) the call that's going to drop (AtticRun): her first line, then cut off partway through the second, at 45%
				local drops = ctx.AtticRun and ctx.AtticRun.willDrop and ctx.AtticRun.willDrop(player)
				if drops and progress >= total * 0.45 then
					calling[player] = nil
					lineShown[player] = nil
					player:SetAttribute("Calling", nil)
					player:SetAttribute("CallProgress", nil)
					ctx.Audio.caption(ctx.Story.Calls.DropCut, nil, nil, { player })
					task.delay(1.2, function()
						if ctx.AtticRun.willDrop(player) then
							ctx.AtticRun.onCallThrough(player)
						end
					end)
					continue
				end
				-- dispatcher lines as captions (v157: from the attic, the dispatcher calling back where she lost you)
				local lines = (ctx.AtticRun and ctx.AtticRun.redial and ctx.AtticRun.redial()) and ctx.Story.Calls.Redial or ctx.Story.Calls.Dispatch
				local idx = math.clamp(math.floor(progress / total * #lines) + 1, 1, drops and 1 or #lines)
				lineShown[player] = lineShown[player] or 0
				if idx > lineShown[player] then
					lineShown[player] = idx
					ctx.Audio.caption(lines[idx], nil, nil, { player })
				end
				if progress >= total then
					calling[player] = nil
					lineShown[player] = nil
					player:SetAttribute("Calling", nil)
					player:SetAttribute("CallProgress", nil)
					-- (v154: the first call from the window drops: AtticRun)
					if not (ctx.AtticRun and ctx.AtticRun.onCallThrough(player)) then
						ctx.Escape.callForHelp("Cell", player)
					end
				end
			end
		end
	end)
end

return Phone
