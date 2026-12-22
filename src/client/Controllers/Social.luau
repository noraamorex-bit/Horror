--[[
	Social — the buttons that help the game spread and bring players back: invite friends
	(Roblox's invite prompt), favorite the game (Roblox's favorite prompt) and REMIND ME (Roblox's
	experience-notification opt-in: the game can then tell them when their daily reward is ready).
	All fail quietly where Roblox doesn't allow them (Studio, a player who can't send invites,
	already opted in, etc); REMIND ME only shows when Roblox says it can ask. In the lobby, the
	feedback mailbox opens Roblox's feedback window (v123).
]]

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Social = {}
local ctx
local player = Players.LocalPlayer
local favoritePrompted = false

-- (in the house, the invite carries this night's server code: the lobby sends whoever accepts
-- straight here, into the same house, instead of into a night of their own; in the lobby it says who
-- invited them, v121: StatsService pays you both for it)
function Social.inviteData(): string?
	local code = workspace:GetAttribute("NightCode")
	if ctx.Mode ~= "Lobby" and type(code) == "string" and #code > 0 then
		return "night:" .. code
	end
	if ctx.Mode == "Lobby" then
		return "ref:" .. tostring(player.UserId)
	end
	return nil
end

-- (v121) what a friend who joins pays you (Config.Referral), for the buttons
function Social.bonus(): number
	return (ctx.Config.Referral and ctx.Config.Referral.Coins) or 0
end

function Social.invite()
	task.spawn(function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if ok and can then
			pcall(function()
				local options = Instance.new("ExperienceInviteOptions")
				local launch = Social.inviteData()
				local night = launch ~= nil and string.sub(launch, 1, 6) == "night:"
				options.PromptMessage = (night and "He's in the house. Come hide with me, right now" or "Survive the night at 14 Alder Lane with me")
					.. (Social.bonus() > 0 and ("  (+" .. Social.bonus() .. " coins for every friend who joins)") or "")
				if launch then
					options.LaunchData = launch
				end
				SocialService:PromptGameInvite(player, options)
			end)
		elseif ctx.Notice then
			ctx.Notice.show({ Title = "Invites", Body = "Invites aren't available right now.", Button = "OK" })
		end
	end)
end

function Social.favorite()
	favoritePrompted = true
	pcall(function()
		AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
	end)
end

-- Roblox's own opt-in for notifications from this game
function Social.remind()
	task.spawn(function()
		pcall(function()
			ExperienceNotificationService:PromptOptIn()
		end)
	end)
end

-- (v123) Roblox's own feedback window, from the mailbox on the lobby lawn (LobbyServer): what's sent
-- shows in Creator Hub → Audience → Feedback (Roblox allows one a day per player per game)
function Social.feedback()
	task.spawn(function()
		local ok = pcall(function()
			(SocialService :: any):PromptFeedbackSubmissionAsync()
		end)
		if not ok and ctx.Notice then
			ctx.Notice.show({ Title = "Feedback", Body = "Feedback isn't available right now. Try again later.", Button = "OK" })
		end
	end)
end

-- asks once per session, after a finished night
function Social.maybeAskFavorite()
	if favoritePrompted then
		return
	end
	Social.favorite()
end

-- a pill button; `kind` = "invite" | "favorite" | "remind" | "feedback" | "community"
function Social.button(parent: Instance, kind: string, props): TextButton
	local UI = ctx.UI
	local isInvite = kind == "invite"
	local isRemind = kind == "remind"
	local isFeedback = kind == "feedback"
	-- minimal: dark glass, thin outline, white text (v143: sized to its text, so four fit on a row)
	local b = UI.new("TextButton", {
		Name = isFeedback and "FeedbackButton" or nil,
		Size = UDim2.fromOffset(0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = isInvite and (Social.bonus() > 0 and ("Invite  ·  +" .. Social.bonus() .. " coins") or "Invite friends")
			or (kind == "community" and ("👥 Join us  ·  +" .. ctx.Config.Community.Coins .. " coins")) or (isRemind and "🔔 Remind me" or (isFeedback and "📝 Feedback" or "Favorite")),
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(235, 232, 226),
		BackgroundColor3 = Color3.fromRGB(12, 12, 14),
		BackgroundTransparency = 0.4,
		AutoButtonColor = true,
		Parent = parent,
	})
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	UI.corner(b, 6)
	UI.stroke(b, Color3.new(1, 1, 1), 1, 0.8)
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = b })
	b.Activated:Connect(function()
		if isFeedback then
			-- (v143, the owner: "add a feedback thing in the result card": Roblox's own feedback window, as at the lobby's
			-- mailbox; what's sent shows in Creator Hub → Audience → Feedback)
			Social.feedback()
			if ctx.Remotes and ctx.Remotes.CardFeedback then
				ctx.Remotes.CardFeedback:FireServer()
			end
			b.Text = "📝 Thanks!"
			b.AutoButtonColor = false
		elseif kind == "community" then
			if ctx.Community.outside() then
				ctx.Community.prompt()
			end
		elseif isInvite then
			Social.invite()
		elseif isRemind then
			Social.remind()
			b.Visible = false
		else
			Social.favorite()
		end
	end)
	if kind == "community" then
		player:GetAttributeChangedSignal("InCommunity"):Connect(function()
			if player:GetAttribute("InCommunity") == true and b.Parent then
				b.Text = "👥 You're in!"
				b.AutoButtonColor = false
			end
		end)
	end
	if isRemind then
		-- (only when Roblox will actually show the prompt: not opted in yet, allowed for this account)
		b.Visible = false
		task.spawn(function()
			local ok, can = pcall(function()
				return ExperienceNotificationService:CanPromptOptInAsync()
			end)
			if ok and can == true and b.Parent then
				b.Visible = true
			end
		end)
	end
	return b
end

function Social.init(c)
	ctx = c
	ctx.Social = Social
end

-- (v124) a Roblox friend's house you can still join: a small card at the top, JOIN ▶ (LobbyServer
-- offers it from MatchService; the attribute is the friend's name)
local friendCard: Frame? = nil
local function friendHouse()
	local name = player:GetAttribute("FriendHouse")
	if type(name) ~= "string" then
		if friendCard then
			friendCard.Visible = false
		end
		return
	end
	local UI = ctx.UI
	if not friendCard then
		local inset = game:GetService("GuiService"):GetGuiInset()
		local card = UI.new("Frame", {
			Name = "FriendHouse",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, inset.Y + 10),
			Size = UDim2.fromOffset(340, 44),
			BackgroundColor3 = Color3.fromRGB(12, 12, 14),
			BackgroundTransparency = 0.15,
			ZIndex = 40,
			Parent = UI.Root,
		})
		UI.corner(card, 10)
		UI.stroke(card, Color3.new(1, 1, 1), 1, 0.75)
		UI.label({ Name = "Text", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -124, 1, 0), Text = "", Font = UI.Font.Bold, TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 41, Parent = card })
		local join = UI.new("TextButton", {
			Name = "Join",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(100, 30),
			Text = "JOIN  ▶",
			Font = UI.Font.Bold,
			TextSize = 15,
			TextColor3 = Color3.fromRGB(20, 20, 20),
			BackgroundColor3 = Color3.fromRGB(240, 238, 232),
			ZIndex = 41,
			Parent = card,
		})
		UI.corner(join, 6)
		join.Activated:Connect(function()
			card.Visible = false
			ctx.Remotes.JoinFriend:FireServer()
		end)
		friendCard = card
	end
	local card = friendCard :: Frame
	(card:FindFirstChild("Text") :: TextLabel).Text = "👥 " .. name .. " is in a house"
	card.Visible = true
end
Social._friendHouse = friendHouse -- (tests)

function Social.start()
	if ctx.Mode == "Lobby" then
		ProximityPromptService.PromptTriggered:Connect(function(prompt)
			if prompt.Name == "FeedbackPrompt" then
				Social.feedback()
			end
		end)
		player:GetAttributeChangedSignal("FriendHouse"):Connect(friendHouse)
		friendHouse()
	end
end

-- (v121) the lobby: a small INVITE icon in the dock (a friend who joins pays you both). Called by
-- LobbyHub, once the dock is up.
function Social.dockIcon()
	if ctx.Mode == "Lobby" and ctx.Dock then
		-- (no pulsing "!": the shop and rewards have those; the coins are on the invite prompt itself)
		local b = ctx.Dock.add({ Order = ctx.Dock.Order.Invite, Glyph = "👥", Label = "INVITE", Color = Color3.fromRGB(120, 230, 150), OnClick = Social.invite })
		b.Name = "InviteDock"
	end
end

return Social
