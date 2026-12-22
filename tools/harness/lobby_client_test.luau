local H = require("./env")
local roblox = H.roblox
local touch = require("@lune/process").args[1] == "touch"
local ok, err = pcall(function()
	local S = H.services
	local player = H.wrap(roblox.Instance.new("Player"))
	player.Name = "Tester"
	local pg = H.wrap(roblox.Instance.new("PlayerGui"))
	pg.Parent = player
	S.Players.LocalPlayer = player
	S.Players.GetPlayers = function() return { player } end
	S.UserInputService = {
		TouchEnabled = touch, KeyboardEnabled = not touch, MouseBehavior = nil,
		LastInputTypeChanged = H.signal(), InputBegan = H.signal(), InputEnded = H.signal(), InputChanged = H.signal(),
		GetLastInputType = function() return touch and roblox.Enum.UserInputType.Touch or roblox.Enum.UserInputType.Keyboard end,
		GetMouseDelta = function() return roblox.Vector2.new() end,
	}
	S.GuiService = { GetGuiInset = function() return roblox.Vector2.new(0, 36), roblox.Vector2.new() end }
	S.ProximityPromptService = { PromptShown = H.signal(), PromptTriggered = H.signal(), Enabled = true }
	S.MarketplaceService = S.MarketplaceService or { PromptGamePassPurchaseFinished = H.signal(), PromptProductPurchaseFinished = H.signal(), PromptGamePassPurchase = function() end, PromptProductPurchase = function() end }
	S.SoundService = H.wrap(roblox.Instance.new("SoundService"))
	S.Lighting = H.wrap(roblox.Instance.new("Lighting"))
	S.StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end }
	S.RunService.IsServer = function() return false end
	-- (v123) Roblox's feedback window, opened from the lobby's mailbox
	S.GroupService = {} -- (v175: the community's join window, below)
	local feedbackAsked = 0
	S.SocialService = setmetatable({ PromptFeedbackSubmissionAsync = function() feedbackAsked += 1 end }, { __index = function() return function() return nil end end })

	local ctx: any = { Player = player, Mode = "Lobby" }
	ctx.Config = H.load("RS/Shared/Config")
	ctx.Rooms = H.load("RS/Shared/Rooms")
	ctx.Sounds = H.load("RS/Shared/Sounds")
	ctx.Story = H.load("RS/Shared/Story")
	ctx.Util = H.load("RS/Shared/Util")
	local sent = {}
	ctx.Remotes = setmetatable({}, { __index = function(t, k)
		local r = { OnClientEvent = H.signal(), FireServer = function(_, ...) table.insert(sent, k) end }
		rawset(t, k, r)
		return r
	end })
	-- (the client's lobby list, init.client.luau; the owner's panel too)
	local ORDER = { "UI", "Input", "Notice", "Social", "Community", "Effects", "Settings", "Atmosphere", "Dock", "Shop", "Starter", "Store", "Locker", "Rewards", "Codes", "Prank", "WeaponRoll", "Troll", "LobbyHub", "Admin" }
	player:SetAttribute("IsAdmin", true)
	player:SetAttribute("Coins", 1234)
	player:SetAttribute("Candy", 7)
	S.TeleportService = { SetTeleportGui = function() end }
	-- (v98: the Starter Pack row, once the product exists and while it's on offer)
	local starterId = ctx.Config.Shop.Starter.Id
	ctx.Config.Shop.Starter.Id = 4242
	player:SetAttribute("StarterOffer", true)
	local serde = require("@lune/serde")
	H.services.HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, v) return serde.decode("json", v) end }
	local mods = {}
	for _, n in ORDER do mods[n] = H.load("Client/Controllers/" .. n) end
	for _, n in ORDER do if mods[n].init then mods[n].init(ctx) end end
	for _, n in ORDER do
		if mods[n].start then
			local ok2, e2 = pcall(mods[n].start)
			if not ok2 then error(n .. ".start: " .. tostring(e2)) end
		end
	end
	print("lobby controllers started")
	ctx.Remotes.Queue.OnClientEvent:Fire({ Size = 2, Count = 1, Status = "Waiting" })
	ctx.Remotes.Queue.OnClientEvent:Fire({ Size = 2, Count = 2, Status = "Starting", Countdown = 4 })
	ctx.Remotes.Queue.OnClientEvent:Fire(nil)
	print("remotes sent:", table.concat(sent, ","))
	-- the owner's panel in the lobby: COINS (and v149 TROLL), and its buttons ask the server
	local panel = H.unwrap(pg):FindFirstChild("AdminPanel", true)
	assert(panel, "admin panel built in the lobby")
	local pill = H.unwrap(pg):FindFirstChild("AdminPill", true)
	assert(pill, "admin pill")
	-- (v149) and TROLL for the owner: the ones without him
	local tabs = {}
	for _, d in panel:GetDescendants() do
		if d:IsA("TextButton") and (d.Text == "COINS" or d.Text == "TROLL" or d.Text == "NIGHT" or d.Text == "SHOP") then tabs[d.Text] = true end
	end
	assert(tabs.COINS and tabs.TROLL and not tabs.NIGHT and not tabs.SHOP, "the lobby panel: COINS and TROLL")
	-- (v140) Halloween ended on 2 Nov: its line under PLAY is gone
	assert(not H.unwrap(pg):FindFirstChild("HalloweenLine", true), "no Halloween line")
	local row = H.unwrap(pg):FindFirstChild("StarterRow", true)
	assert(row and row.Visible, "the Starter Pack at the top of the shop")
	-- (v120) and in the dock, and its window by itself when someone who's played steps into a circle
	-- (v121) an INVITE icon in the dock too (a friend who joins pays you both)
	-- (v140, the owner: "Cut invite") no INVITE icon; one PLAY, then icons only
	assert(not H.unwrap(pg):FindFirstChild("InviteDock", true), "no INVITE icon in the dock")
	assert(H.unwrap(pg):FindFirstChild("Play", true) and not H.unwrap(pg):FindFirstChild("FindPlayers", true)
		and not H.unwrap(pg):FindFirstChild("HowToPlay", true) and not H.unwrap(pg):FindFirstChild("GameTitle", true), "PLAY, no title, no FIND PLAYERS, no How to play")
	for _, d in H.unwrap(pg):GetDescendants() do
		if d:IsA("TextButton") and d:GetAttribute("Label") then
			-- (v143, the owner: "UI should have names under them")
			local nm = d:FindFirstChild("Name")
			assert(nm and nm.Text == string.upper(d:GetAttribute("Label")), "each dock icon has its name under it: " .. tostring(d:GetAttribute("Label")))
		end
	end
	assert(ctx.Social.inviteData() == "ref:" .. tostring(player.UserId), "a lobby invite says who sent it")
	local dockIcon = H.unwrap(pg):FindFirstChild("StarterDock", true)
	assert(dockIcon and dockIcon.Visible, "a STARTER icon in the dock")
	ctx.Starter._reset()
	local before = 0
	for _, k in sent do if k == "StarterAuto" then before += 1 end end
	player:SetAttribute("StatNights", 0)
	ctx.Remotes.Queue.OnClientEvent:Fire({ Size = 2, Count = 1, Status = "Waiting" })
	local after = 0
	for _, k in sent do if k == "StarterAuto" then after += 1 end end
	assert(after == before, "a first-timer isn't asked (the first night comes first)")
	player:SetAttribute("StatNights", 2)
	ctx.Remotes.Queue.OnClientEvent:Fire({ Size = 2, Count = 1, Status = "Waiting" })
	after = 0
	for _, k in sent do if k == "StarterAuto" then after += 1 end end
	assert(after == before, "(v124) no window by itself in the lobby any more (0 of 197 sold)")
	player:SetAttribute("StarterOffer", nil)
	ctx.Starter._refresh()
	assert(not dockIcon.Visible, "bought: the icon goes")
	player:SetAttribute("StarterOffer", true)
	player:SetAttribute("StatNights", nil)
	ctx.Config.Shop.Starter.Id = starterId
	-- (v118) a returning player: the welcome-back card with what tonight is worth, and one tap to play
	player:SetAttribute("StatNights", 3)
	player:SetAttribute("StatEscapes", 1)
	player:SetAttribute("ChainUntil", os.time() + 400)
	player:SetAttribute("ChainNext", 25)
	player:SetAttribute("Eco", '{"Daily":{"CanClaim":true},"Quests":[{"Text":"Survive a night","Progress":0,"Goal":1,"Coins":60,"Done":false},{"Text":"Hide 5 times","Progress":5,"Goal":5,"Coins":40,"Done":true}]}')
	local lines = mods.LobbyHub._backLines(player)
	local all = table.concat(lines, "\n")
	assert(string.find(all, "+25%", 1, true) and string.find(all, "DAILY REWARD", 1, true) and string.find(all, "Survive a night", 1, true)
		and not string.find(all, "Hide 5 times", 1, true) and string.find(all, "ENDLESS", 1, true) and #lines <= 5, "the card's lines: " .. all)
	-- (v172) your ENDLESS record; NIGHTMARE when there's room for it
	player:SetAttribute("StatEndless", 254)
	local eco0 = player:GetAttribute("Eco")
	player:SetAttribute("Eco", "{}")
	local few = table.concat(mods.LobbyHub._backLines(player), "\n")
	assert(string.find(few, "4:14", 1, true) and string.find(few, "NIGHTMARE", 1, true), "the record, and NIGHTMARE: " .. few)
	player:SetAttribute("Eco", eco0)
	local card = mods.LobbyHub.welcomeBack()
	assert(card and card.Parent and card:FindFirstChild("Play"), "the card, with PLAY")
	local before = #sent
	H.wrap(H.unwrap(card):FindFirstChild("Play")).Activated:Fire()
	assert(sent[#sent] == "QuickPlay" and not card.Parent, "PLAY: into a circle, card gone")
	print("welcome back ok")
	-- (v175, the owner: "Make a join the community pop up in game") Roblox's own window by itself as the night starts, only
	-- for someone who isn't in it and is due an ask, after any card that's up, never on a night that starts in the dark
	do
		local C = ctx.Community
		local windows, answer = 0, "None"
		S.GroupService.PromptJoinAsync = function(_, id)
			windows += 1
			assert(id == ctx.Config.Community.Id and id > 0, "the owner's community")
			return roblox.Enum.GroupMembershipStatus and roblox.Enum.GroupMembershipStatus[answer] or { Name = answer }
		end
		local function count(k) local n = 0; for _, x in sent do if x == k then n += 1 end end; return n end
		local W = H.unwrap(H.workspaceRoot)
		W:SetAttribute("Act", "Evening")
		local n0 = count("Community")
		player:SetAttribute("InCommunity", true)
		player:SetAttribute("CommunityAsk", true)
		assert(not C.nightStart() and not C.outside(), "a member isn't asked")
		player:SetAttribute("InCommunity", false)
		player:SetAttribute("CommunityAsk", nil)
		assert(not C.nightStart() and C.outside(), "asked not long ago: no window (the icon still shows)")
		player:SetAttribute("CommunityAsk", true)
		W:SetAttribute("Act", "Guest")
		assert(not C.nightStart() and windows == 0 and count("Community") == n0, "a night that starts in the dark: no window")
		W:SetAttribute("Act", "Evening")
		ctx.Notice.show({ Title = "x", Body = "x" })
		assert(C.nightStart() and windows == 0, "a card is up: after it")
		for _, d in H.unwrap(pg):GetDescendants() do
			if d:IsA("TextButton") and d.Text == "OK" and d.Visible then H.wrap(d).Activated:Fire() end
		end
		H.task.wait(0.1)
		assert(windows == 1 and count("Community") == n0 + 1, "the night starts: Roblox's window by itself, and the server's told, got " .. windows)
		W:SetAttribute("Act", nil)
		assert(H.unwrap(pg):FindFirstChild("Join", true), "the icon beside the trophy")
		player:SetAttribute("InCommunity", nil)
		player:SetAttribute("CommunityAsk", nil)
		print("community window ok")
	end
	-- (v155, players: "dont teleport us in", "do not make us spawn in a game") a notice with a second button: that button (and the
	-- close key) only closes it; PLAY still queues
	do
		local played = 0
		ctx.Notice.show({ Title = "Welcome", Body = "x", Button = "PLAY", Secondary = "LOOK AROUND FIRST" }, function() played += 1 end)
		local second = nil
		for _, d in H.unwrap(pg):GetDescendants() do
			if d:IsA("TextButton") and d.Text == "LOOK AROUND FIRST" and d.Visible then second = d end
		end
		assert(second, "the welcome card has LOOK AROUND FIRST")
		H.wrap(second).Activated:Fire()
		H.task.wait(0.05)
		assert(played == 0 and not ctx.Notice.isOpen(), "LOOK AROUND FIRST closes the card without queueing")
		ctx.Notice.show({ Title = "Welcome", Body = "x", Button = "PLAY", Secondary = "LOOK AROUND FIRST" }, function() played += 1 end)
		for _, d in H.unwrap(pg):GetDescendants() do
			if d:IsA("TextButton") and d.Text == "PLAY" and d.Visible then H.wrap(d).Activated:Fire() end
		end
		H.task.wait(0.05)
		assert(played == 1, "PLAY still plays")
		print("welcome notice ok")
	end
	-- (v119, the owner: "dont offer become him in lobby")
	for _, d in H.unwrap(pg):GetDescendants() do
		assert(not (d:IsA("TextLabel") and d.Text == "BE HIM"), "no BE HIM in the lobby")
	end
	assert(H.unwrap(pg):FindFirstChildWhichIsA("UIGridLayout", true), "the dock wraps into a second column")
	-- (v124) a friend's house: a small JOIN card at the top; JOIN asks the server, the card goes
	local fc0 = H.unwrap(pg):FindFirstChild("FriendHouse", true)
	assert(not fc0 or not fc0.Visible, "no card without a friend's house")
	player:SetAttribute("FriendHouse", "Sam")
	ctx.Social._friendHouse()
	local fcard = H.unwrap(pg):FindFirstChild("FriendHouse", true)
	assert(fcard and fcard.Visible and string.find(fcard:FindFirstChild("Text").Text, "Sam"), "the card names the friend")
	local nsent = #sent
	H.wrap(fcard:FindFirstChild("Join")).Activated:Fire()
	assert(sent[#sent] == "JoinFriend" and #sent == nsent + 1 and not fcard.Visible, "JOIN: the server takes them there")
	player:SetAttribute("FriendHouse", nil)
	ctx.Social._friendHouse()
	assert(not fcard.Visible, "gone with the house")
	-- (v123) the feedback mailbox's prompt opens Roblox's feedback window; other prompts don't
	S.ProximityPromptService.PromptTriggered:Fire({ Name = "DonatePrompt" })
	S.ProximityPromptService.PromptTriggered:Fire({ Name = "FeedbackPrompt" })
	H.task.wait(0.05)
	assert(feedbackAsked == 1, "the mailbox opens the feedback window once, got " .. feedbackAsked)
	-- (v171) the Weapon Roll in the lobby: a 🎲 ROLL icon, the odds window says it's for the next night, ROLL opens the purchase
	-- window; saved rolls show on the icon; never where paid random items are restricted
	local rollDock = H.unwrap(pg):FindFirstChild("RollDock", true)
	assert(rollDock and rollDock.Visible, "a ROLL icon in the lobby dock")
	local prompted = nil
	local oldPrompt = S.MarketplaceService.PromptProductPurchase
	S.MarketplaceService.PromptProductPurchase = function(_, _, id) prompted = id end
	H.wrap(rollDock).Activated:Fire()
	local rp = H.unwrap(pg):FindFirstChild("WeaponRollPanel", true)
	assert(rp and rp.Visible, "the odds window opens")
	local saysNext = false
	for _, d in rp:GetDescendants() do
		if d:IsA("TextLabel") and string.find(d.Text, "next night") then saysNext = true end
	end
	assert(saysNext, "the lobby's window says the roll is for the next night")
	H.wrap(rp:FindFirstChild("Roll", true)).Activated:Fire()
	assert(prompted == ctx.Config.Shop.WeaponRoll.Id, "ROLL opens the purchase window: " .. tostring(prompted))
	rp.Visible = false
	player:SetAttribute("RollCredits", 2)
	ctx.WeaponRoll._refresh()
	local hasTwo = false
	for _, d in rollDock:GetDescendants() do
		if d:IsA("TextLabel") and d.Text == "2" and d.Parent.Visible then hasTwo = true end
	end
	assert(hasTwo, "two saved rolls on the icon")
	player:SetAttribute("RollRestricted", true)
	ctx.WeaponRoll._refresh()
	assert(not rollDock.Visible, "no ROLL where paid random items are restricted")
	H.wrap(rollDock).Activated:Fire()
	assert(not rp.Visible, "and its window doesn't open")
	player:SetAttribute("RollRestricted", nil)
	S.MarketplaceService.PromptProductPurchase = oldPrompt
	print("lobby roll ok")
	-- (v138) codes: the CODES icon and the gold chip until the newest code is used (v171: HIDE); USE asks the server
	local NEW = H.load("RS/Shared/Economy").newestCode().Code -- (HIDE, or SNOW while the winter event runs)
	local codesDock = H.unwrap(pg):FindFirstChild("CodesDock", true)
	local chip = H.unwrap(pg):FindFirstChild("CodeChip", true)
	assert(codesDock and chip and chip.Visible and string.find(chip.Text, NEW), "the CODES icon and the newest code's chip")
	player:SetAttribute("Eco", '{"Owned":[]}')
	ctx.Codes._refresh()
	H.wrap(chip).Activated:Fire()
	local cp = H.unwrap(pg):FindFirstChild("Featured", true)
	assert(cp and string.find(cp:FindFirstChild("Code").Text, NEW), "the panel shows the newest code")
	local like = H.unwrap(pg):FindFirstChild("LikeAsk", true)
	assert(like, "the panel asks for a like")
	local ns = #sent
	H.wrap(cp:FindFirstChild("Use")).Activated:Fire()
	assert(sent[ns + 1] == "Economy", "USE asks the server: " .. tostring(sent[ns + 1]))
	ctx.Remotes.EconomyResult.OnClientEvent:Fire({ Kind = "Code", Ok = true, Code = "RELEASE", Coins = 300, Title = "Day One" })
	local st = H.unwrap(pg):FindFirstChild("Status", true)
	assert(st and string.find(st.Text, "300") and string.find(st.Text, "Day One"), "the answer: " .. tostring(st and st.Text))
	player:SetAttribute("Eco", '{"Owned":["Code_RELEASE","Title_DayOne"]}')
	ctx.Codes._refresh()
	assert(chip.Visible, "RELEASE used: the newest one's chip stays")
	player:SetAttribute("Eco", '{"Owned":["Code_RELEASE","Title_DayOne","Code_' .. NEW .. '"]}')
	ctx.Codes._refresh()
	assert(not chip.Visible, "used: the chip goes")
	ctx.Remotes.EconomyResult.OnClientEvent:Fire({ Kind = "Code", Ok = false, Text = "You've already used RELEASE." })
	assert(string.find(st.Text, "already"), "a refusal is shown")
	print("codes ok")
	-- count UI objects
	local n = 0
	for _ in H.unwrap(pg):GetDescendants() do n += 1 end
	print("gui objects", n)
end)
print(ok and "CLIENT OK" or ("CLIENT FAIL: " .. tostring(err)))
for _, e in H.errors do print(e) end
