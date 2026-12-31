--[[
	DialogueService — conversations with a character, shown in a dialogue box.

	Dialogue.run({ Script = Story.Dialogue.X, Chooser = player, Audience = { players } }) -> { choice keys }
	Blocks until the conversation ends. Anyone in the Audience can pick a line (two options per
	turn): the first click moves it on, and that player says it (v106, the owner: "let both players
	chat with the guy and it just moves on when someone clicks something"). If nobody picks in
	time, the first option is taken so the night keeps moving. A line without a choice can be moved on
	early the same way (v181: a tap on the box, DialogueChoice with 0), once it's been up NEXT_AFTER.

	Dialogue.say({ {Speaker = player, Text = "..."}, ... }, audience) -> bool
	Players talking among themselves: the same box, no choices, and it leaves the controls
	alone (Ambient). Returns false without saying anything if a conversation is running.
]]

local Players = game:GetService("Players")

local Dialogue = {}
local ctx

local CHOICE_TIMEOUT = 30
local NEXT_AFTER = 0.6 -- (v181) a line stays up at least this long, however fast anyone taps

local current = nil -- { Chooser, Options, Picked }
local ambient = nil -- { Cancel } while players are talking among themselves
local lastEnded = 0

local function lineTime(text: string): number
	return 1.8 + #text * 0.042
end
Dialogue.lineTime = lineTime

local function send(audience, payload)
	for _, p in audience do
		if p.Parent then
			ctx.Remotes.Dialogue:FireClient(p, payload)
		end
	end
end

function Dialogue.isActive(): boolean
	return current ~= nil or ambient ~= nil
end

-- seconds since the last line of any conversation left the screen (0 while one is running)
function Dialogue.quietFor(): number
	if current or ambient then
		return 0
	end
	return os.clock() - lastEnded
end

function Dialogue.say(lines, audience): boolean
	if current or ambient then
		return false
	end
	local me = { Cancel = false }
	ambient = me
	for _, line in lines do
		if me.Cancel then
			break
		end
		local speaker = line.Speaker
		if typeof(speaker) == "Instance" then
			local roleName = (speaker :: Player):GetAttribute("RoleName")
			send(audience, {
				-- friends go by first name ("Riley Chen" -> "Riley")
				Speaker = type(roleName) == "string" and string.split(roleName, " ")[1] or (speaker :: Player).DisplayName,
				SpeakerId = (speaker :: Player).UserId,
				Text = line.Text,
				Ambient = true,
			})
		else
			-- (a speaker who isn't a player: { Name = "..." })
			send(audience, { Speaker = speaker.Name, Text = line.Text, Ambient = true })
		end
		task.wait(lineTime(line.Text))
	end
	send(audience, nil)
	if ambient == me then
		ambient = nil
	end
	lastEnded = os.clock()
	return true
end

-- a line's time on the screen, cut short by a tap
local function hold(seconds: number)
	local up = 0
	current.Up = 0
	current.Next = false
	while up < seconds and not current.Next and not current.Cancel do
		local step = math.min(0.1, seconds - up)
		up += task.wait(step) or step
		current.Up = up
	end
	current.Up = nil
end

function Dialogue.run(opts)
	local script = opts.Script
	local chooser: Player = opts.Chooser
	local audience = opts.Audience or { chooser }
	local path = {}
	-- let the friends finish their sentence first
	if ambient then
		ambient.Cancel = true
		while ambient do
			task.wait(0.1)
		end
	end
	-- (v188) a night alone has its own wording where "you kids" or "us" would be wrong (Story.Dialogue: Solo)
	local solo = #ctx.Util.sessionPlayers() == 1
	local function said(c): string
		return solo and c.Solo or c.Say
	end
	local node = script.Nodes[script.Start]
	current = { Chooser = chooser, Audience = audience, Options = nil, Picked = nil, By = nil }
	while node do
		local nextNode = nil
		for i, line in node.Lines do
			local text = solo and node.Solo and node.Solo[i] or line
			local narration = node.Speaker == "" or (node.Narrate and node.Narrate[i]) or false
			local last = i == #node.Lines
			local options = nil
			if last and node.Choices then
				options = {}
				for _, c in node.Choices do
					table.insert(options, said(c))
				end
			end
			send(audience, {
				Speaker = narration and "" or node.Speaker,
				Text = text,
				Choices = options,
				ChooserId = chooser.UserId,
				ChooserName = chooser.DisplayName,
				Anyone = options ~= nil or nil, -- (anyone listening can answer)
				Timeout = options and CHOICE_TIMEOUT or nil,
			})
			if opts.OnLine then
				task.spawn(opts.OnLine, node, i)
			end
			if options then
				current.Options = options
				current.Picked = nil
				current.By = nil
				local deadline = os.clock() + CHOICE_TIMEOUT
				local function anyoneThere(): boolean
					for _, p in audience do
						if p.Parent then
							return true
						end
					end
					return false
				end
				while not current.Picked and not current.Cancel and os.clock() < deadline and anyoneThere() do
					task.wait(0.1)
				end
				local pick = current.Picked or 1
				local by: Player = current.By or chooser
				current.Options = nil
				local choice = node.Choices[pick]
				table.insert(path, choice.Next)
				-- the line, said by whoever picked it
				send(audience, {
					Speaker = by.DisplayName,
					IsPlayer = true,
					Text = said(choice),
					ChooserId = by.UserId,
				})
				hold(lineTime(said(choice)) * 0.8)
				nextNode = script.Nodes[choice.Next]
			else
				hold(lineTime(text))
			end
			if current.Cancel then
				break
			end
		end
		if current.Cancel then
			break
		end
		if not node.Choices then
			if node.End then
				break
			end
			nextNode = node.Next and script.Nodes[node.Next] or nil
		end
		node = nextNode
	end
	send(audience, nil)
	current = nil
	lastEnded = os.clock()
	return path
end

-- a rebuild (restart) cuts any conversation short
function Dialogue.reset()
	if current then
		current.Cancel = true
	end
	if ambient then
		ambient.Cancel = true
	end
end

function Dialogue.init(c)
	ctx = c
	ctx.Dialogue = Dialogue
end

function Dialogue.start()
	ctx.Remotes.DialogueChoice.OnServerEvent:Connect(function(player, index)
		if not current then
			return
		end
		-- (anyone listening; the first click wins)
		if current.Chooser ~= player and not table.find(current.Audience or {}, player) then
			return
		end
		if index == 0 then
			if current.Up and current.Up >= NEXT_AFTER then
				current.Next = true
			end
			return
		end
		if not current.Options or current.Picked then
			return
		end
		if type(index) == "number" and current.Options[index] then
			current.Picked = index
			current.By = player
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if current and current.Chooser == p then
			current.Picked = 1
		end
	end)
end

return Dialogue
