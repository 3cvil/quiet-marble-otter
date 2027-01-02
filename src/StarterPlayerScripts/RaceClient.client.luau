


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local ActivityConfig = require(ReplicatedStorage:WaitForChild("ActivityConfig"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local Client = ReplicatedStorage:WaitForChild("Client")
local MapMarkers = require(Client:WaitForChild("MapMarkers"))
local RacePath = require(Client:WaitForChild("RacePath"))
local RaceMenu = require(Client:WaitForChild("RaceMenu"))
local ActivityPanel = require(Client:WaitForChild("ActivityPanel"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Race")
local friends = ReplicatedStorage.RemoteEvents:WaitForChild("FriendRace")
local panel = ActivityPanel.New("Race")
local Make, theme = UIStyle.Make, UIStyle.Current()
local player = Players.LocalPlayer

local ROAD_Y, SEA_Y = 231.5, 204
local NEXT, AFTER, LAST = Color3.fromRGB(255, 190, 60), Color3.fromRGB(150, 150, 155), Color3.fromRGB(90, 220, 120)
local WHITE = Color3.new(1, 1, 1)
local MEDALS = { Gold = Color3.fromRGB(255, 205, 70), Silver = Color3.fromRGB(205, 212, 222), Bronze = Color3.fromRGB(214, 142, 84) }
local CRASHED = Color3.fromRGB(240, 80, 70)
local ORDER = { "Gold", "Silver", "Bronze" }
local XP_SCALE = 10
local ARROW_WIDTH, ARROW_HEIGHT = 40, 54

local count = Make("TextLabel", { Name = "Count", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if UIStyle.Touch() then 0.36 else 0.4), Size = UDim2.fromOffset(500, 230),
	BackgroundTransparency = 1, FontFace = theme.Bold, TextSize = if UIStyle.Touch() then 130 else 200, TextColor3 = WHITE, Text = "", Parent = panel.Gui })
UIStyle.Outline(count)
local beep = Make("Sound", { Name = "RaceBeep", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, Parent = SoundService })

local function TimeText(seconds: number): string
	return ("%d:%04.1f"):format(seconds // 60, seconds % 60)
end



local MEDALS_WIDE = if UIStyle.Touch() then 210 else 330
local medals = Make("Frame", { Name = "Medals", LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.fromOffset(MEDALS_WIDE, 74), Visible = false, Parent = panel.Holder })
local medalText = {}
for i, name in ORDER do
	local box = Make("Frame", { Name = name, Position = UDim2.new((i - 1) / 3, (i - 1) * 2, 0, 0), Size = UDim2.new(1 / 3, -4, 1, 0), BackgroundTransparency = 1, Parent = medals })
	local function Line(y: number, size: number, colour: Color3): TextLabel
		return UIStyle.Label("", size, { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, size + 3), FontFace = theme.Bold,
			TextColor3 = colour, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
	end
	medalText[name] = { Cash = Line(5, 14, MEDALS[name]), Time = Line(22, 14, WHITE), XP = Line(38, 13, Color3.fromRGB(190, 190, 195)), Clean = Line(54, 13, WHITE) }
end


local phoneCount = UIStyle.Label("", 92, { Name = "PhoneCount", LayoutOrder = 0, Size = UDim2.fromOffset(MEDALS_WIDE, 78), FontFace = theme.Bold,
	TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Parent = panel.Holder })
local function PhoneCount(text: string)
	phoneCount.Text, phoneCount.Visible = text, text ~= ""
	panel.Top.Parent.Visible = text == ""
end


local arrowHolder = Make("Frame", { Name = "Arrow", LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 84), Parent = panel.Holder })
local arrow = Make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 32),
	Size = UDim2.fromOffset(ARROW_WIDTH, ARROW_HEIGHT), Parent = arrowHolder })
local arrowText = Make("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(120, 18),
	FontFace = theme.Bold, TextSize = 15, TextColor3 = WHITE, Text = "", Parent = arrowHolder })
UIStyle.Outline(arrowText)
for _, back in { true, false } do
	for side = -1, 1, 2 do
		Make("Frame", { Name = if back then "Back" else "Bar", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -side * 38,
			Position = UDim2.new(0.5, side * 10, 0.36, 0), Size = UDim2.fromOffset(if back then 14 else 10, if back then 44 else 40),
			BackgroundColor3 = if back then Color3.new() else NEXT, BackgroundTransparency = if back then 0.35 else 0, ZIndex = if back then 1 else 2, Parent = arrow },
			{ Make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	Make("Frame", { Name = if back then "Back" else "Bar", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58),
		Size = UDim2.fromOffset(if back then 14 else 10, if back then 50 else 46), BackgroundColor3 = if back then Color3.new() else NEXT,
		BackgroundTransparency = if back then 0.35 else 0, ZIndex = if back then 1 else 2, Parent = arrow }, { Make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end

local ARROW_EVERY = 0.1
local OUT_OF_CAR = 8
local arrowAt = 0
local function PointArrow(point: { number }?, colour: Color3?, last: boolean?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	arrowHolder.Visible = point ~= nil and root ~= nil and not player:GetAttribute("ListOverBar")
	if not point or not root then return end
	if os.clock() - arrowAt < ARROW_EVERY then return end
	arrowAt = os.clock()
	local here = Vector2.new(root.Position.X, root.Position.Z)
	local way, side, far = Vector2.new(point[1], point[2]) - here, 0, nil
	far = way.Magnitude
	local straight = last == nil
	if last ~= nil then
		local bend, distance, ahead, back = RacePath.Turn(here, last)
		if back then
			straight, way, far = true, back - here, (back - here).Magnitude
		else
			side, far, way = bend, distance, ahead or way
		end
	end

	local look = workspace.CurrentCamera.CFrame.LookVector
	local off = math.atan2(look.X * way.Y - look.Z * way.X, look.X * way.X + look.Z * way.Y)
	if straight and math.abs(off) > math.rad(35) then side = math.sign(off) end
	local back = math.abs(off) > math.rad(120)
	arrow.Rotation = if back then 180 else side * 90
	arrowText.Text = if back then "Turn round" else ("%s  %dm"):format(if side < 0 then "Left" elseif side > 0 then "Right" elseif last and not straight then "Finish" else "Straight", math.round(far * MapMarkers.METRE))
	for _, bar in arrow:GetChildren() do
		if bar.Name == "Bar" then bar.BackgroundColor3 = colour or NEXT end
	end
end




local function Gate(): Model
	local model = Instance.new("Model")
	model.Name = "RaceGate"
	local function Piece(name: string, size: Vector3, at: CFrame, shape: Enum.PartType)
		Make("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Shape = shape, Size = size, CFrame = at, Parent = model })
	end
	local flat = CFrame.Angles(0, 0, math.rad(90))
	Piece("Ring1", Vector3.new(0.3, 36, 36), CFrame.new(0, 0.2, 0) * flat, Enum.PartType.Cylinder)
	Piece("Ring2", Vector3.new(60, 3, 3), CFrame.new(0, 30, 0) * flat, Enum.PartType.Cylinder)
	for i = 1, 4 do
		for side = -1, 1, 2 do
			Piece("Chevron", Vector3.new(2.4, 0.1, 11), CFrame.new(side * 3.2, 0.42, 14 - i * 8) * CFrame.Angles(0, side * math.rad(42), 0), Enum.PartType.Block)
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end
local gates = { Gate(), Gate() }

local race
local stepping: RBXScriptConnection?

local function ShowGate(gate: Model, info, index: number, lap: number, colour: Color3, see: number)
	local total = #info.Points
	if lap > info.Laps and index ~= 1 then
		gate.Parent = nil
		return
	end
	local point = info.Points[index]
	local finish = if info.Sprint then index == total else index == 1 and lap >= info.Laps
	local at = Vector3.new(point[1], point[3] or (if info.Craft then SEA_Y else ROAD_Y), point[2])
	local on = info.Points[index % total + 1]
	gate:PivotTo(CFrame.lookAt(at, Vector3.new(on[1], at.Y, on[2])))
	for _, part in gate:GetChildren() do
		part.Color = if finish then LAST else colour
		part.Transparency = if part.Name == "Chevron" then (if finish then 1 elseif see > 0.7 then 0.6 else 0) else see
	end
	gate.Parent = workspace
end

local function HideGates()
	for _, gate in gates do gate.Parent = nil end
end

local function ShowGates()
	local info = race.Info
	local total = #info.Points
	ShowGate(gates[1], info, race.Next, race.Lap, NEXT, 0.55)
	local last = if info.Sprint then race.Next == total else race.Next == 1 and race.Lap >= info.Laps
	if last then
		gates[2].Parent = nil
	else
		ShowGate(gates[2], info, race.Next % total + 1, if race.Next == 1 then race.Lap + 1 else race.Lap, AFTER, 0.8)
	end
	RacePath.Leg(if race.Next == 1 then total else race.Next - 1)
end


local function ShowPrompts(shown: boolean)
	for _, start in workspace.City.Activities:GetChildren() do
		local prompt = start.Name:match("^Race ") and start:FindFirstChild("Race", true)
		if prompt then prompt.Enabled = shown end
	end
end

local function Stop()
	ShowPrompts(true)
	race = nil
	RaceMenu.Racing, RaceMenu.Lobby = false, nil
	if stepping then stepping:Disconnect() end
	stepping = nil
	panel.Show(false)
	count.Text = ""
	PhoneCount("")
	panel.Top.TextColor3 = WHITE
	medals.Visible = false
	HideGates()
	RacePath.Set(nil)
end

local counted = ""
local function Step()
	if not race then
		local lobby = RaceMenu.Lobby
		if lobby then PointArrow(lobby.Info.Points[1]) end
		return
	end
	local info, now = race.Info, os.clock()
	local finish = if info.Sprint then race.Next == #info.Points else race.Next == 1 and race.Lap >= info.Laps

	local counting = not race.Running and (UIStyle.Touch() or race.StartsAt - now <= 3)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	race.OutAt = if race.Running and humanoid and not humanoid.SeatPart then race.OutAt or now else nil
	PointArrow(if counting or race.OutAt then nil else info.Points[race.Next], if finish then LAST else NEXT, finish)
	if not race.Running then
		local left = math.max(math.ceil(race.StartsAt - now), 0)
		panel.Top.Text = info.Race
		panel.Bottom.Text = "Wait for Go"
		local text = if left <= 3 and left > 0 then tostring(left) else ""
		if text ~= "" and text ~= counted then
			beep.PlaybackSpeed = 0.6
			beep:Play()
		end
		counted = text
		count.Text = if UIStyle.Touch() then "" else text
		PhoneCount(if UIStyle.Touch() then text else "")
		return
	end
	local time = now - race.StartsAt
	if time > 1 then count.Text = "" end
	panel.Top.Text = TimeText(time) .. (if race.Racers > 1 then ("   %d of %d"):format(race.Place, race.Racers) else "")
	panel.Top.TextColor3 = WHITE
	if race.OutAt then
		local left = math.max(math.ceil(OUT_OF_CAR - (now - race.OutAt)), 0)
		panel.Top.Text, panel.Top.TextColor3 = ("Get back %s: %d"):format(if info.Craft then "on" else "in", left), CRASHED
	end
	local aim, colour = if info.Bronze then "Too slow for a medal" else "", WHITE
	for _, name in if info.Bronze then ORDER else {} do
		if time <= info[name].Time and race.Crashes <= (info[name].Crashes or math.huge) then
			aim, colour = ("%s %s  %s"):format(name, TimeText(info[name].Time), ShopCatalog.Format(info[name].Cash)), MEDALS[name]
			break
		end
	end
	panel.Bottom.Text = (if info.Laps > 1 then ("Lap %d of %d   "):format(race.Lap, info.Laps) else "") .. aim
	panel.Bottom.TextColor3 = colour
	if race.CrashedAt and now - race.CrashedAt < 2 and time <= info.Gold.Time then
		panel.Bottom.Text, panel.Bottom.TextColor3 = if race.Crashes > info.Gold.Crashes then "Too many crashes for gold" else "You crashed", CRASHED
	end
end

local flash = 0
remote.OnClientEvent:Connect(function(action, a, b, c, of, took, xp)
	if action == "Join" then
		Stop()
		RaceMenu.Finish(nil)
		race = { Key = a, Info = c or ActivityConfig[a], StartsAt = os.clock() + b, Next = 2, Lap = 1, Place = 1, Racers = 1, Running = false, Crashes = 0 }
		RaceMenu.Racing = true
		panel.Button.Visible = false
		panel.Bottom.TextColor3 = WHITE
		medals.Visible = race.Info.Bronze ~= nil
		for _, name in if race.Info.Bronze then ORDER else {} do
			local medal = race.Info[name]
			local lines, cash, time = medalText[name], ShopCatalog.Format(medal.Cash), TimeText(medal.Time)
			if MEDALS_WIDE < 330 then
				lines.Cash.Text, lines.Time.Text, lines.XP.Text = name, cash, time
			else
				lines.Cash.Text, lines.Time.Text = name .. "  " .. cash, time
				lines.XP.Text = math.floor(medal.XP * XP_SCALE * ShopCatalog.XPTimes(player)) .. " XP"
			end
			medalText[name].Clean.Text = if medal.Crashes then ("%d crash max"):format(medal.Crashes) else ""
		end
		panel.Show(true)
		ShowPrompts(false)
		RacePath.Set(race.Info.Points, not race.Info.Sprint)
		ShowGates()
		stepping = RunService.RenderStepped:Connect(Step)
	elseif action == "End" and not race then
		Stop()
	elseif not race then
		return
	elseif action == "Go" then
		race.Running, race.Racers, race.StartsAt = true, a, os.clock()
		medals.Visible = false
		count.Text = "Go"
		PhoneCount("")
		beep.PlaybackSpeed = 0.95
		beep:Play()
	elseif action == "Crash" then
		race.Crashes, race.CrashedAt = a, os.clock()
	elseif action == "Gate" then
		race.Next, race.Lap, race.Place = a, b, c
		beep.PlaybackSpeed = 0.8
		beep:Play()
		ShowGates()
	elseif action == "End" then
		local crashes = race.Crashes
		Stop()
		if not c then return end

		flash += 1
		local mine = flash
		panel.Show(true)
		arrowHolder.Visible = false
		local won = a or (if of > 1 then "" else "Finished")
		if of > 1 then won = ("%d of %d   "):format(c, of) .. won end
		if b > 0 then won ..= "  +" .. ShopCatalog.Format(b) end
		panel.Top.Text, panel.Top.TextColor3 = won, MEDALS[a] or WHITE
		panel.Bottom.Text, panel.Bottom.TextColor3 = TimeText(took) .. (if crashes > 0 then ("   %d crash%s"):format(crashes, if crashes == 1 then "" else "es") else "") .. (if xp then ("   +%d XP"):format(xp) else ""), WHITE
		task.delay(5, function()
			if flash ~= mine then return end
			if not race and not RaceMenu.Lobby then Stop() end
		end)
	end
	if action == "Join" then flash += 1 end
end)



local invite = ActivityPanel.New("RaceInvite")
local inviteHost: Player?
local inviteToken = 0

local function HideInvite()
	inviteHost = nil
	invite.Show(false)
	invite.Button.Visible = false
end

local function KeyName(): string
	local using = UserInputService.PreferredInput
	return if using == Enum.PreferredInput.Touch then "" elseif using == Enum.PreferredInput.Gamepad then "  (Y)" else "  (G)"
end

friends.OnClientEvent:Connect(function(action, a, b, c, d, e)
	if action == "Lobby" then
		HideInvite()
		if race then return end
		local fresh = not RaceMenu.Lobby
		RaceMenu.Lobby = { Info = b, Host = c, Racers = d, Ready = e }
		if fresh then
			RaceMenu.Finish(nil)
			flash += 1
			panel.Top.TextColor3 = WHITE
			panel.Button.Visible = false
			panel.Show(true)
			ShowPrompts(false)
			RacePath.Set(b.Points, not b.Sprint)
			ShowGate(gates[1], b, 1, 1, NEXT, 0.55)
			if not stepping then stepping = RunService.RenderStepped:Connect(Step) end
		end
		panel.Bottom.TextColor3 = WHITE
		panel.Top.Text = b.Race .. (if b.Laps > 1 then ("   %d laps"):format(b.Laps) else "")
		panel.Bottom.Text = ("%d of %d racers are here"):format(e, d)
	elseif action == "Invited" then
		if race or RaceMenu.Lobby or RaceMenu.Making then return end
		inviteHost = a
		inviteToken += 1
		local mine = inviteToken
		invite.Top.Text = a.Name
		invite.Bottom.Text = "wants to race you: " .. b
		invite.Button.Text = "Join" .. KeyName()
		invite.Button.Visible = true
		invite.Show(true)
		beep.PlaybackSpeed = 0.8
		beep:Play()
		task.delay(20, function()
			if inviteToken == mine then HideInvite() end
		end)
	end
end)

local function Accept()
	local host = inviteHost
	HideInvite()
	if host then friends:FireServer("Accept", host) end
end
invite.Button.Activated:Connect(Accept)



local markers = {}

local function MakePanel()
	local points = RaceMenu.Making
	if not points then return end
	panel.Top.Text = "New route"
	panel.Bottom.Text = ("%d %s"):format(#points, if #points == 1 then "point" else "points")
	panel.Button.Text = "Add point" .. KeyName()
	RacePath.Set(points, false)
	while #markers > #points do table.remove(markers):Destroy() end
	for i = #markers + 1, #points do
		local at = points[i]
		table.insert(markers, Make("Part", { Name = "RoutePoint", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Color = NEXT, Transparency = 0.4, Shape = Enum.PartType.Cylinder, Size = Vector3.new(40, 2, 2),
			CFrame = CFrame.new(at[1], at[3] + 20, at[2]) * CFrame.Angles(0, 0, math.rad(90)), Parent = workspace }))
	end
end

function RaceMenu.Make()
	HideInvite()
	flash += 1
	RaceMenu.Making = {}
	panel.Top.TextColor3, panel.Bottom.TextColor3 = WHITE, WHITE
	arrowHolder.Visible = false
	panel.Show(true)
	panel.Button.Visible = true
	ShowPrompts(false)
	MakePanel()
end

function RaceMenu.Undo()
	if RaceMenu.Making then table.remove(RaceMenu.Making) end
	MakePanel()
end

function RaceMenu.Finish(loop: boolean?)
	local points = RaceMenu.Making
	if not points then return end
	RaceMenu.Making = nil
	for _, marker in markers do marker:Destroy() end
	table.clear(markers)
	panel.Button.Visible = false
	panel.Show(false)
	ShowPrompts(true)
	RacePath.Set(nil)
	if loop ~= nil then friends:FireServer("Save", points, loop) end
end

local function AddPoint()
	local points = RaceMenu.Making
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not points or not root or #points >= 40 then return end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local seat = player.Character.Humanoid.SeatPart
	local car = seat and seat:FindFirstAncestor("Car Rig")
	params.FilterDescendantsInstances = { player.Character, car and car.Parent or player.Character }
	local ground = workspace:Raycast(root.Position, Vector3.new(0, -30, 0), params)
	local last = points[#points]
	if last and Vector2.new(root.Position.X - last[1], root.Position.Z - last[2]).Magnitude < 40 then
		panel.Bottom.Text = "Too close"
		return
	end
	table.insert(points, { root.Position.X, root.Position.Z, if ground then ground.Position.Y else root.Position.Y - 3 })
	beep.PlaybackSpeed = 0.8
	beep:Play()
	MakePanel()
end
panel.Button.Activated:Connect(AddPoint)

UserInputService.InputBegan:Connect(function(input, taken)
	if input.KeyCode ~= Enum.KeyCode.G and input.KeyCode ~= Enum.KeyCode.ButtonY then return end

	if UserInputService:GetFocusedTextBox() or (taken and player:GetAttribute("MenuOpen")) then return end
	if RaceMenu.Making then AddPoint() elseif inviteHost then Accept() end
end)
