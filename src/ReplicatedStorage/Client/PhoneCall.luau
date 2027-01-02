

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local CallFace = require(script.Parent:WaitForChild("CallFace"))
local TopStack = require(script.Parent:WaitForChild("TopStack"))

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")
local WHITE, GREEN = Color3.new(1, 1, 1), Color3.fromRGB(120, 200, 110)
local CENTRE, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left
local RED, LIVE, QUIET = Color3.fromRGB(226, 62, 54), Color3.fromRGB(44, 176, 86), Color3.fromRGB(66, 76, 94)
local KEY, KEYS_HIGH = 56, 78
local SHORT = 360
local RING, RINGBACK = "rbxassetid://9125561818", "rbxassetid://9113751951"

local function Clock(seconds: number): string
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

return function(kit: any)
	local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PhoneCall")
	local New, Text, Corner = kit.New, kit.Text, kit.Corner
	local PhoneCall = {}
	local call: { Id: number, Name: string, Video: boolean, Phase: string, Since: number? }? = nil
	local stopFaces: { () -> () } = {}

	local page = kit.Page("Call")
	page.CanvasSize = UDim2.new()
	local App = kit.App

	local picture = New("ViewportFrame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Visible = false, Parent = page })
	for _, shade in { { 0, 90, 0.35, 1 }, { 1, 130, 1, 0.2 } } do
		New("Frame", { AnchorPoint = Vector2.new(0, shade[1]), Position = UDim2.fromScale(0, shade[1]), Size = UDim2.new(1, 0, 0, shade[2]), BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(), ZIndex = 2, Parent = picture }, { New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(shade[3], shade[4]) }) })
	end
	local mine = New("ViewportFrame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(68, 90),
		ZIndex = 3, Parent = picture }, { Corner(12), New("UIStroke", { Color = WHITE, Transparency = 0.7, Thickness = 1 }) })
	local pulse = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Parent = page },
		{ New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local name = Text("", 24, { TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = page })
	local status = Text("", 15, { TextColor3 = kit.Grey, ZIndex = 3, Parent = page })
	local keys = New("Frame", { Name = "Keys", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, 0, 0, KEYS_HIGH), Parent = page })
	local function Key(word: string, icon: string, colour: Color3, turn: number): (Frame, TextButton)
		local holder = New("Frame", { Name = word, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 90, 1, 0), Parent = keys })
		local button = App.Button({ Name = "Press", BackgroundColor3 = colour, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(KEY, KEY),
			ZIndex = 3, Parent = holder }, colour:Lerp(Color3.new(), 0.3), { Corner(KEY // 2) })
		App.Icon(icon, 28, WHITE, { Rotation = turn, ZIndex = 3, Parent = button })
		Text(word, 13, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = CENTRE, ZIndex = 3, Parent = holder })
		return holder, button
	end
	local message, messageKey = Key("Message", "Message", QUIET, 0)
	local hang, hangKey = Key("End", "Phone", RED, 135)
	local decline, declineKey = Key("Decline", "Phone", RED, 135)
	local answer, answerKey = Key("Answer", "Phone", LIVE, 0)

	local face: any, letter: any, faceOf: any = nil, nil, nil
	local function Face(size: number, top: number)
		if not call then return end
		local of = ("%d %d %s"):format(size, call.Id, call.Name)
		if faceOf ~= of then
			faceOf = of
			if face then face:Destroy() end
			letter = nil
			face = App.Face(call.Id, call.Name, size, QUIET, WHITE, { AnchorPoint = Vector2.new(0.5, 0), Parent = page })
			if face:IsA("ImageLabel") and not face.IsLoaded then
				letter = Text(call.Name:sub(1, 1), math.floor(size * 0.46), { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTRE, Parent = face })
			end
		end
		if letter then letter.Visible = not face.IsLoaded end
		face.Position, pulse.Position = UDim2.new(0.5, 0, 0, top), UDim2.new(0.5, 0, 0, top + size // 2)
	end

	local ringing: { Tween } = {}
	local function Pulse(on: boolean, size: number)
		if on == (#ringing > 0) then return end
		for _, tween in ringing do tween:Cancel() end
		table.clear(ringing)
		pulse.Size, pulse.BackgroundTransparency = UDim2.fromOffset(size, size), if on then 0.7 else 1
		if not on then return end
		if GuiService.ReducedMotionEnabled then
			pulse.Size, pulse.BackgroundTransparency = UDim2.fromOffset(size + 16, size + 16), 0.85
		end
		local tween = TweenService:Create(pulse, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1),
			if GuiService.ReducedMotionEnabled then {} else { Size = UDim2.fromOffset(size * 1.55, size * 1.55), BackgroundTransparency = 1 })
		table.insert(ringing, tween)
		tween:Play()
	end


	local gui = New("ScreenGui", { Name = "CallBanner", ResetOnSpawn = false, DisplayOrder = 7, Enabled = false, Parent = PlayerGui })
	local banner = New("TextButton", { Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(210, 44), Parent = gui })
	local bannerName = UIStyle.Label("", 15, { FontFace = kit.Theme.Bold, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 19), TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = banner })
	local bannerState = UIStyle.Label("", 13, { FontFace = kit.Theme.Bold, Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -20, 0, 17), TextXAlignment = Enum.TextXAlignment.Center, Parent = banner })
	TopStack.Track(banner, TopStack.Order.Offer)

	local ring = New("Sound", { Name = "PhoneRing", Looped = true, Volume = 0.35, Parent = SoundService })

	local function Showing(): boolean
		return kit.IsOpen() and page.Visible
	end
	local function Faces(live: boolean)
		for _, stop in stopFaces do stop() end
		stopFaces = {}
		if not (live and call and call.Video) then return end
		local this = call
		task.spawn(function()
			local copy = PlayerGui:WaitForChild("CallFace", 5)
			if call ~= this or not copy then return end

			local other = Players:GetPlayerByUserId(this.Id)
			table.insert(stopFaces, CallFace.Show(picture, copy:Clone(), function() return other and other.Character end,
				function() return PlayerGui:FindFirstChild("CallScene") end, Showing))
			local me = player.Character and CallFace.Copy(player.Character)
			local around: Model? = nil
			local function MyScene(): Model?
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and not (around and (root.Position - around:GetAttribute("At").Position).Magnitude < CallFace.MOVED) then
					if around then around:Destroy() end
					around = CallFace.Scene(player.Character, 50)
				end
				return around
			end
			if me then
				table.insert(stopFaces, CallFace.Show(mine, me, function() return player.Character end, MyScene, Showing))
				table.insert(stopFaces, function() if around then around:Destroy() end end)
			end
		end)
	end

	local function State(): string
		if not call then return "" end
		if call.Phase == "Live" then return Clock(os.clock() - (call.Since or 0)) end
		return if call.Phase == "Out" then "Calling" elseif call.Video then "Incoming video call" else "Incoming call"
	end
	local function Refresh()
		local on = call ~= nil and not Showing()
		gui:SetAttribute("Wanted", on)
		gui.Enabled = on
		if not call then return end
		name.Text, status.Text = call.Name, State()
		bannerName.Text = call.Name
		bannerState.Text = (if call.Phase == "In" then "Calling" else State()) .. (if UIStyle.Touch() or kit.IsOpen() then "" else ("  [%s]"):format(PlayerSettings.KeyLabel("Phone")))
		bannerState.TextColor3 = if call.Phase == "In" then GREEN else WHITE
		local video, short = call.Video and call.Phase == "Live", page.AbsoluteSize.Y < SHORT
		local size = if short then 72 else 120
		local top = if short then 8 else 64
		Face(size, top)
		picture.Visible, face.Visible = video, not video
		Pulse(call.Phase ~= "Live", size)
		local at = if video then 10 else top + size + (if short then 6 else 18)
		local wide = if video then UDim2.new(1, -108, 0, 30) else UDim2.new(1, -24, 0, 30)
		name.Position, name.Size = UDim2.fromOffset(if video then 16 else 12, at), wide
		status.Position, status.Size = UDim2.fromOffset(if video then 16 else 12, at + 30), UDim2.new(1, -24, 0, 18)
		name.TextXAlignment = if video then LEFT else CENTRE
		status.TextXAlignment = name.TextXAlignment
		status.TextColor3 = if video then WHITE else kit.Grey
		keys.Position, keys.Visible = UDim2.new(0, 0, 1, if short then -4 else -24), true
		local rings = call.Phase == "In"
		decline.Visible, answer.Visible, message.Visible, hang.Visible = rings, rings, not rings, not rings
		for _, key in { message, decline } do key.Position = UDim2.fromScale(0.27, 0) end
		for _, key in { hang, answer } do key.Position = UDim2.fromScale(0.73, 0) end
		hangKey:SetAttribute("PadFirst", not rings)
		answerKey:SetAttribute("PadFirst", rings)
	end
	local function Sound(id: string?)
		if id then
			if ring.SoundId ~= id or not ring.IsPlaying then
				ring.SoundId = id
				ring:Play()
			end
		else
			ring:Stop()
		end
	end

	function PhoneCall.Active(): boolean return call ~= nil end
	function PhoneCall.HangUp() if call then remote:FireServer("End") end end
	function PhoneCall.Start(id: number, video: boolean) if not call then remote:FireServer("Call", id, video) end end
	PhoneCall.Refresh = Refresh

	answerKey.Activated:Connect(function() remote:FireServer("Answer") end)
	hangKey.Activated:Connect(PhoneCall.HangUp)
	declineKey.Activated:Connect(PhoneCall.HangUp)
	messageKey.Activated:Connect(function() if call then kit.Message(call.Id, call.Name) end end)
	banner.Activated:Connect(function()
		if kit.IsOpen() then kit.Go("Call") else kit.SetOpen(true) end
	end)
	page:GetPropertyChangedSignal("Visible"):Connect(Refresh)
	page:GetPropertyChangedSignal("AbsoluteSize"):Connect(Refresh)

	remote.OnClientEvent:Connect(function(what: string, id: number, who: string, extra: any)
		if what == "End" then
			local was = call
			call = nil
			Sound(nil)
			Faces(false)
			status.Text = extra
			if extra == "Missed call" then kit.Note(id, who, extra) end
			Refresh()
			if was and kit.Current() == "Call" then
				name.Text, keys.Visible, picture.Visible = who, false, false
				if face then face.Visible = true end
				Pulse(false, 0)
				task.delay(1.2, function()
					if not call and kit.Current() == "Call" then kit.Go("Home") end
				end)
			elseif not was then
				kit.Problem(id, who, extra)
			end
			return
		end
		call = { Id = id, Name = who, Video = extra == true, Phase = what, Since = if what == "Live" then os.clock() else nil }
		Sound(if what == "Out" then RINGBACK elseif what == "In" then RING else nil)
		Faces(what == "Live")
		if what == "Out" or kit.IsOpen() then kit.Go("Call") end
		Refresh()
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if call then Refresh() end
		end
	end)
	return PhoneCall
end
