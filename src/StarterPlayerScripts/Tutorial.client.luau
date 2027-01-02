





local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local GuideGoals = require(Client:WaitForChild("GuideGoals"))
local GuideRing = require(Client:WaitForChild("GuideRing"))
local GuideSteps = require(Client:WaitForChild("GuideSteps"))
local MapMarkers = require(Client:WaitForChild("MapMarkers"))
local Places = require(Client:WaitForChild("Places"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local StarterGun = require(Client:WaitForChild("StarterGun"))
local TopStack = require(Client:WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local WikiMenu = require(Client:WaitForChild("WikiMenu"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))

local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local remote = RemoteEvents:WaitForChild("TutorialStep")
local SetWaypoint = script.Parent:WaitForChild("MapClient"):WaitForChild("SetWaypoint", math.huge)

local player = Players.LocalPlayer
local PlayerGui = player:WaitForChild("PlayerGui")
local theme = UIStyle.Current()
local GOLD = Color3.fromRGB(232, 192, 92)

local JOB, TITLES = GuideSteps.JOB, GuideSteps.Titles
local NEAR = 40
local COUNTER = 25
local AIM_REACH = 10
local ROUTE_REACH = 6
local LOST_FOR = 5
local LEFT = 120
local THEIRS_FOR = 60
local DONE_FOR = 4
local WIKI_FOR = 20


type View = { Title: string, Hint: string, Target: Vector3?, Spot: Vector3?, Ring: GuiObject?, Rob: number?, NoArrow: boolean? }



local function Root(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function Away(at: Vector3?): number
	local root = Root()
	return if root and at then (at - root.Position).Magnitude else math.huge
end
local WALL = 10
local sight = RaycastParams.new()
sight.RespectCanCollide = true
local function Sees(at: Vector3?): boolean
	local root = Root()
	if not (root and at) then return false end
	sight.FilterDescendantsInstances = { player.Character :: Instance }
	local eyes = root.Position + Vector3.new(0, 1.5, 0)
	local hit = workspace:Raycast(eyes, at + Vector3.new(0, 1.5, 0) - eyes, sight)
	return hit == nil or hit.Instance.Transparency > 0.3 or ((hit.Position - at).Magnitude < 5 and hit.Instance.Size.Y < WALL)
end
local function AtCounter(at: Vector3?): boolean
	return Away(at) < COUNTER and Sees(at)
end
local function Upright(at: Vector2?): Vector3?
	local root = Root()
	return if root and at then Vector3.new(at.X, root.Position.Y, at.Y) else nil
end
local function Place(name: string): Vector3?
	local at = player:GetAttribute(name)
	return if typeof(at) == "Vector3" then at else nil
end
local function OnPad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end


local function Slot(name: string): GuiObject?
	local toolbar = PlayerGui:FindFirstChild("Toolbar")
	local bar = toolbar and toolbar:FindFirstChild("Bar")
	for _, box in if bar then bar:GetChildren() else {} do
		if box:IsA("GuiObject") and box:GetAttribute("Tool") == name then return box end
	end
	return nil
end


local jobAt: Vector2?, jobName: string? = nil, nil
RemoteEvents:WaitForChild("JobWaypoint").OnClientEvent:Connect(function(at: Vector2?, name: string?)
	jobAt, jobName = at, name
end)



local function Job(): View
	local title = TITLES[JOB]
	local page = player:GetAttribute("PhonePage")
	if page then
		return { Title = title, Hint = if page == "Guide" then (if UIStyle.Touch() then "Tap Start" elseif OnPad() then "Pick Start (A)" else "Press Start") else "Open Guide" }
	end
	local gun = StarterGun.Carried()
	if OnPad() and gun and gun.Parent == player.Character then return { Title = title, Hint = "Put your gun away" } end
	return { Title = title, Ring = Slot("Phone"), Hint = if OnPad() then "D-pad right" elseif UIStyle.Touch() then "Tap your phone"
		else "Press " .. PlayerSettings.KeyLabel("Phone") }
end

local function GrabBox(): View
	local truck = workspace:GetAttribute("DeliveryTruck")
	local spot, nearest = nil, NEAR
	for _, prompt in CollectionService:GetTagged("TakeBox") do
		local part = prompt.Parent
		if prompt:GetAttribute("Open") ~= true or not (part and part:IsA("BasePart") and part:IsDescendantOf(workspace)) then continue end
		local away = Away(part.Position)
		if away < nearest then spot, nearest = part.Position, away end
	end
	return { Title = GuideSteps.Title(GuideSteps.BOX), Hint = if spot then "Take a box from the truck" else "Follow the arrows", Target = truck, Spot = spot or truck }
end

local function Deliver(): View
	local clerk, target = Place("DeliveryClerk"), Upright(jobAt)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack and backpack:FindFirstChild("Delivery Box") then
		return { Title = TITLES[GuideSteps.DELIVER], Hint = "Hold the box in your hands", Target = target, Spot = clerk, Ring = Slot("Delivery Box") }
	end
	return { Title = TITLES[GuideSteps.DELIVER], Hint = if AtCounter(clerk) then "Hand the box over" else jobName or "", Target = target, Spot = clerk }
end

local mo: Instance?
local function Mo(): Vector3?
	if not (mo and mo:IsDescendantOf(workspace)) then
		mo = workspace
		for _, name in { "Organised", "Poor Area", "Strips", "Strip 3", "Mo' Guns & Ammo", "Mo Miller" } do
			mo = mo and mo:FindFirstChild(name)
		end
	end
	return if mo and mo:IsA("PVInstance") then mo:GetPivot().Position else nil
end

local function BuyGun(): View
	local at, door = Mo(), Upright(Places.Nearest("Guns", "mo'"))
	return { Title = TITLES[GuideSteps.GUN], Hint = if AtCounter(at) then "Talk to Mo" else "Go to Mo's", Target = door, Spot = at or door }
end

local function AimHint(): string
	if OnPad() then return "Hold LT" end
	if UIStyle.Touch() then return "Tap Aim" end
	return if PlayerSettings.Get("KeyAim") == "MouseButton2" then "Hold right click" else "Hold " .. PlayerSettings.KeyLabel("Aim")
end
local function AimButton(): GuiObject?
	local buttons = UIStyle.Touch() and PlayerGui:FindFirstChild("GunButtons")
	return if buttons then buttons:FindFirstChild("AimButton") else nil
end

local rob, robbedAt, aimedAt, aimFrom = 0, 0, 0, 0
local clerkAt: number?
local function Rob(): View
	local gun = StarterGun.Carried() :: Tool
	local now, clerk = os.clock(), Place("TutorialClerk")
	if clerk or not clerkAt then clerkAt = now end
	local view: View = { Title = TITLES[GuideSteps.ROB], Hint = "", Target = Place("TutorialDoor"), Spot = clerk }
	local progress = player:GetAttribute("TutorialRob") or 0
	if progress > rob then robbedAt = now end
	rob = progress
	if progress > 0 then view.Rob = progress end

	local character = player.Character
	local aiming = character ~= nil and character:GetAttribute("GunAiming") == true
	if aiming then
		if now - aimedAt > 1 then aimFrom = now end
		aimedAt = now
	end
	local wait = math.ceil((player:GetAttribute("TutorialWait") or 0) - workspace:GetServerTimeNow())
	if wait > 0 then
		view.Hint = ("Wait %d:%02d"):format(wait // 60, wait % 60)
	elseif not clerk then
		view.Hint = if now - (clerkAt :: number) > 3 then "Every store is shut" else "Go to the store"
	elseif Away(clerk) > NEAR then
		view.Hint = "Go to the store"
	elseif not Sees(clerk) then
		view.Hint = "Go inside"
	elseif gun.Parent ~= character then
		view.Hint, view.Ring = "Take your gun out", Slot(gun.Name)
	elseif Away(clerk) > AIM_REACH then
		view.Hint = "Get closer"
	elseif aiming and now - math.max(robbedAt, aimFrom) > 1.5 then
		view.Hint = "Point it at the clerk"
	elseif aiming or progress > 0 and now - math.max(aimedAt, robbedAt) < 5 then
		view.Hint, view.NoArrow = "Keep it on the clerk", true
	else
		view.Hint, view.Ring = AimHint(), AimButton()
	end
	return view
end


local function Laundry(need: number, spot: Vector3?, hint: string): View
	return { Title = TITLES[need], Hint = if Away(spot) > NEAR then "Go to the laundromat" elseif Sees(spot) then hint else "Go inside", Target = Upright(Places.DoorOf("Laundromat", spot)) or spot, Spot = spot }
end
local function Washer(): Vector3?
	return Place("LaundryAt") or workspace:GetAttribute("LaundryWasher")
end
local function LoadWasher(): View
	return Laundry(GuideSteps.WASH, Washer(), "Put the cash in a washer")
end
local function TakeNotes(): View
	local view = Laundry(GuideSteps.NOTES, Washer(), "Take the cash out")
	if player:GetAttribute("LaundryStage") == "Washing" then
		local left = math.max(math.ceil((player:GetAttribute("LaundryDoneAt") or 0) - workspace:GetServerTimeNow()), 1)
		view.Hint = ("Time left %d:%02d"):format(left // 60, left % 60)
	end
	return view
end
local function GetPaid(): View
	local atm = Upright(Places.Nearest("ATM"))
	return { Title = TITLES[GuideSteps.PAID], Hint = "Pay the cash in at an ATM", Target = atm, Spot = atm }
end
local function CheckBin(): View
	return Laundry(#TITLES, workspace:GetAttribute("LaundryBin"), "There's cash in the bin")
end


local VIEWS: { () -> View } = { Job, GrabBox, Deliver, BuyGun, Rob, LoadWasher, TakeNotes, GetPaid, CheckBin }



local gui = UIStyle.Make("ScreenGui", { Name = "Tutorial", ResetOnSpawn = false, DisplayOrder = 5, Enabled = false, Parent = PlayerGui })
local HIGH, WORDS = 52, 250

local panel = UIStyle.Make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, HIGH), Parent = gui })
UIStyle.Dress(panel, theme.HudBox or theme.Panel)
local row = UIStyle.Make("Frame", { Name = "Row", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, HIGH), Parent = panel }, {
	UIStyle.Make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }),
	UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 4) }),
})
local tag = UIStyle.Label("", 16, { Name = "Step", TextColor3 = GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), LayoutOrder = 1, Parent = row })
local words = UIStyle.Make("Frame", { Name = "Words", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), LayoutOrder = 2, Parent = row }, {
	UIStyle.Make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
})
local function Line(name: string, size: number, tall: number, order: number): TextLabel
	return UIStyle.Label("", size, { Name = name, FontFace = theme.Bold, TextTruncate = Enum.TextTruncate.AtEnd, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, tall),
		LayoutOrder = order, Parent = words })
end
local title, hint = Line("Title", 18, 22, 1), Line("Hint", 15, 19, 2)
for _, line in { title, hint } do UIStyle.Make("UISizeConstraint", { MaxSize = Vector2.new(WORDS, math.huge), Parent = line }) end
local track = UIStyle.Make("Frame", { Name = "Bar", Position = UDim2.new(0, 0, 1, -3), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5,
	BorderSizePixel = 0, Visible = false, Parent = panel })
local fill = UIStyle.Make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = track })

row:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	track.Size = UDim2.fromOffset(row.AbsoluteSize.X * HIGH / math.max(row.AbsoluteSize.Y, 1), 3)
end)

local function Button(text: string, order: number, quiet: boolean?): TextButton
	local button = UIStyle.TextButton(text, { Name = text, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(44, 44),
		LayoutOrder = order, Visible = false, Parent = row }, quiet)
	UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = button })
	return button
end
local guide = Button("Guide", 3, true)
local go = Button("Set Waypoint", 4)
local skip = Button("Skip", 5, true)
local dismiss = Button("X", 6, true)

local function Ends()
	row.UIPadding.PaddingRight = UDim.new(0, if guide.Visible or go.Visible or skip.Visible or dismiss.Visible then 4 else 12)
end
for _, button in { guide, go, skip, dismiss } do button:GetPropertyChangedSignal("Visible"):Connect(Ends) end
Ends()
TopStack.Track(panel, TopStack.Order.Tutorial, true)

local function Write(tagText: string, titleText: string, hintText: string, guided: boolean?)
	tag.Text, title.Text, hint.Text = tagText, titleText, hintText
	guide.Visible = guided == true
	hint.Visible = hintText ~= ""
end


local outline = panel:FindFirstChild("StyleOutline") :: UIStroke?
local settle = outline and TweenService:Create(outline, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	{ Color = outline.Color, Transparency = outline.Transparency })
local function Flash()
	if not (outline and settle) then return end
	settle:Cancel()
	outline.Color, outline.Transparency = GOLD, 0
	settle:Play()
end

local function Bar(progress: number?)
	if track.Visible ~= (progress ~= nil) then
		track.Visible = progress ~= nil
		fill.Size = UDim2.fromScale(progress or 0, 1)
	elseif progress then
		TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(progress, 1) }):Play()
	end
end

skip.Activated:Connect(function()
	GuideSteps.Skip()
	skip.Text = GuideSteps.SkipText()
end)



local ringed: GuiObject?
local function Ring(button: GuiObject?)
	if button then
		GuideRing.Ring(button)
	elseif ringed and GuideRing.On() == ringed then
		GuideRing.Clear()
	end
	ringed = button
end

local function Spot(at: Vector3?)
	if player:GetAttribute("GuideSpot") ~= at then player:SetAttribute("GuideSpot", at) end
end

local arrow = UIStyle.Make("ImageLabel", { Name = "Edge", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1,
	Image = MapMarkers.CHEVRON, ImageColor3 = MapMarkers.GOLD, Visible = false, Parent = gui })



local RING = Vector2.new(0.19, 0.24)
local pointAt: Vector3?

local function OnPrompt(at: Vector2, half: number): boolean
	local prompts = gui.Parent and gui.Parent:FindFirstChild("ProximityPrompts")
	for _, prompt in if prompts then prompts:GetChildren() else {} do
		local card = prompt:FindFirstChild("Panel") :: GuiObject?
		if not card or not (prompt :: GuiObject).Visible then continue end
		local from = card.AbsolutePosition - Vector2.new(half, half)
		local to = card.AbsolutePosition + card.AbsoluteSize + Vector2.new(half, half)
		if at.X > from.X and at.X < to.X and at.Y > from.Y and at.Y < to.Y then return true end
	end
	return false
end
RunService.RenderStepped:Connect(function()
	if not (gui.Enabled and pointAt) then
		arrow.Visible = false
		return
	end
	local camera = workspace.CurrentCamera
	local point, onScreen = camera:WorldToViewportPoint(pointAt)
	arrow.Visible = not onScreen
	if onScreen then return end
	local centre = camera.ViewportSize / 2
	local dir = Vector2.new(point.X, point.Y) - centre
	if point.Z < 0 then dir = -dir end
	dir = if dir.Magnitude < 1 then Vector2.new(0, -1) else dir.Unit
	local at = centre + dir * camera.ViewportSize * RING - game:GetService("GuiService"):GetGuiInset()
	at += Vector2.new(0, TopStack.Under(at.X, at.Y, 30))
	arrow.Visible = not OnPrompt(at, 15)
	arrow.Position = UDim2.fromOffset(at.X, at.Y)
	arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 90
end)




local function Waypoint(): Vector2?
	for _, mark in MapMarkers.List() do
		if mark.Way and not mark.Own then return Vector2.new(mark.X, mark.Z) end
	end
	return nil
end
local function Same(a: Vector2?, b: Vector2?): boolean
	return a ~= nil and b ~= nil and (a - b).Magnitude < 2
end

local function On(way: Vector2?, spot: Vector2?): boolean
	return Same(way, spot) or way ~= nil and Same(MapMarkers.Was, spot)
end

local target: Vector2?
local routed: Vector2?
local placed = false
local lostAt: number? = nil
local lastWay: Vector2?
local theirs: Vector2?, theirsAt: number = nil, 0

local function Send(to: Vector2)
	routed, placed, lostAt, theirs = to, true, nil, nil
	player:SetAttribute("GuidedRoute", true)
	SetWaypoint:Fire(to, ROUTE_REACH, true)
end




local function Route(to: Vector3?)
	local way = Waypoint()
	lastWay = if way then MapMarkers.Was or way else lastWay
	local flat = if to then Vector2.new(to.X, to.Z) else nil
	local job = player:GetAttribute("CarryingCrate") == true and On(way, jobAt)
	if not flat then
		if On(way, routed) and not job then SetWaypoint:Fire(nil, nil, true) end
		if target then player:SetAttribute("GuidedRoute", nil) end
		target, routed, placed = nil, nil, false
		return
	end
	if not Same(flat, target) then target, placed, lostAt = flat, false, nil end
	if On(way, flat) then

		routed, placed, lostAt, theirs = flat, true, nil, nil
		if not player:GetAttribute("GuidedRoute") then player:SetAttribute("GuidedRoute", true) end
		return
	end

	if not way then theirs = nil end
	local away = Away(Upright(flat))
	if job then
		if player:GetAttribute("GuidedRoute") then player:SetAttribute("GuidedRoute", nil) end
	elseif way and not On(way, routed) then
		if not On(way, theirs) then
			theirs, theirsAt = way, os.clock()
			player:SetAttribute("GuidedRoute", nil)
		elseif os.clock() - theirsAt > THEIRS_FOR then
			Send(flat)
		end
	elseif not placed then
		if away > ROUTE_REACH then
			Send(flat)
		elseif way then
			SetWaypoint:Fire(nil, nil, true)
		end
	elseif away > (if MapMarkers.Arrived and Same(lastWay, flat) then LEFT else NEAR) then
		lostAt = lostAt or os.clock()
		if os.clock() - lostAt > LOST_FOR then Send(flat) end
	end
end



local goal: GuideGoals.Goal?
local wikiLeft = 0
local wikiShown = false


local function Occupied(): boolean
	local gun = StarterGun.Carried()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart and TopStack.IsShort() then return true end
	return player:GetAttribute("CarryingCrate") == true or player:GetAttribute("Racing") ~= nil or player:GetAttribute("Skydiving") ~= nil
		or gun ~= nil and gun.Parent == player.Character
end

dismiss.Activated:Connect(function()
	if wikiLeft > 0 then
		wikiLeft = 0
	else
		if player:GetAttribute("GuidedRoute") then SetWaypoint:Fire(nil, nil, true) end
		GuideSteps.PutAway()
	end
	gui.Enabled = false
end)
local lostUntil = 0
local hereUntil = 0
guide.Activated:Connect(function()
	if goal then WikiMenu.Open(goal.Article, goal.Part) end
end)
go.Activated:Connect(function()
	if wikiLeft > 0 then
		wikiLeft = 0
		gui.Enabled = false
		HudActions.Run("Guide")
		return
	end
	if goal and not GuideSteps.Go(goal) then lostUntil = os.clock() + 2 end
end)


local goalWay: Vector2?
local guideAt = 0
local guidedFrom: number? = nil

local function RouteOn(to: GuideGoals.Goal)
	if GuideSteps.Go(to) then
		guideAt = os.clock()
	else
		SetWaypoint:Fire(nil, nil, true)
	end
end
local function WatchGoal()
	if not player:GetAttribute("GuidedRoute") then
		goalWay, guidedFrom = nil, nil
		return
	end
	local now, way = os.clock(), Waypoint()
	guidedFrom = guidedFrom or now
	if player:GetAttribute("PhonePage") == "Guide" then guideAt = now end
	if On(way, goalWay) then return end
	if way and (not goalWay or now - guideAt < 2) then
		goalWay = way
	elseif goalWay or now - guidedFrom > 1 then
		if MapMarkers.Arrived and now - guidedFrom < 2 then hereUntil = now + 5 end
		player:SetAttribute("GuidedRoute", nil)
		goalWay = nil
	end
end



local riding, arrived = false, false
local function BoxInSight(): boolean
	for _, prompt in CollectionService:GetTagged("TakeBox") do
		if prompt:IsDescendantOf(workspace) then return true end
	end
	return false
end
remote.OnClientEvent:Connect(function(what: string, to: CFrame?)
	if what == "RideDone" then arrived = true end
	if what ~= "Ride" or riding then return end
	riding, arrived = true, false
	ScreenFlow.Fade(true, 0.35)
	local began = os.clock()
	while not arrived and os.clock() - began < 10 do task.wait() end
	began = os.clock()
	while not BoxInSight() and os.clock() - began < 5 do task.wait(0.1) end
	local function There(): BasePart?
		local root = Root()
		return if root and to and (root.Position - to.Position).Magnitude < 10 then root else nil
	end
	began = os.clock()
	while not There() and os.clock() - began < 2 do task.wait() end
	local root = There()
	if root and to then
		local at, look = root.Position, to.LookVector
		ScreenFlow.TurnCamera(CFrame.lookAt(at - look * 12 + Vector3.new(0, 5, 0), at + Vector3.new(0, 1.5, 0)))
	end
	ScreenFlow.Fade(false, 0.5)
	riding = false
end)



local TICK = 0.25
local SCREENS = { "Intro", "MainMenu", "JoinCover", "LoadingScreen", "KickedOut" }
local function Busy(): boolean
	for _, name in SCREENS do
		if PlayerGui:FindFirstChild(name) then return true end
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return riding or player:GetAttribute("InCreator") == true or not (character and humanoid and Root())
		or humanoid.Health <= 0 or character:GetAttribute("Downed") == true
end


local function Covered(): boolean
	if player:GetAttribute("PhonePage") then return UIStyle.Touch() end
	return player:GetAttribute("PromptsCovered") == true or player:GetAttribute("ListOverBar") == true
end
for _, name in { "PromptsCovered", "ListOverBar", "PhonePage" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if Covered() then gui.Enabled = false end
	end)
end


local prompts = 0
ProximityPromptService.PromptShown:Connect(function() prompts += 1 end)
ProximityPromptService.PromptHidden:Connect(function() prompts = math.max(prompts - 1, 0) end)

local shownStep = 0
local shownTitle = ""
local lastStep = 0
local doneUntil = 0
local doneTag, doneTitle, doneHint = "", "", ""


local function Finished(tagText: string, titleText: string, hintText: string)
	doneTag, doneTitle, doneHint, doneUntil = tagText, titleText, hintText, os.clock() + DONE_FOR
	Flash()
end
local goalsWere: string? = nil
player:GetAttributeChangedSignal("GoalsDone"):Connect(function()
	local now, before = player:GetAttribute("GoalsDone"), goalsWere
	goalsWere = now
	if not now or not before then return end
	local had = string.split(before, ",")
	for _, one in GuideGoals do
		if table.find(string.split(now, ","), one.Key) and not table.find(had, one.Key) then Finished("GOAL", one.Text, "Done") end
	end
end)
goalsWere = player:GetAttribute("GoalsDone")

local function Clear()
	Ring(nil)
	Spot(nil)
	pointAt = nil
	Bar(nil)
end

local function Live(step: number)
	lastStep = step
	local view = VIEWS[GuideSteps.Need(step)]()
	if player:GetAttribute("InHouseOf") and (view.Target or step == JOB) then
		view = { Title = view.Title, Hint = "Go outside" }
	else
		Route(view.Target)
	end
	Ring(if player:GetAttribute("PhonePage") then nil else view.Ring)
	Spot(if view.NoArrow then nil else view.Spot)
	pointAt = if view.NoArrow then nil elseif Away(view.Spot) < NEAR then view.Spot else view.Target
	Bar(view.Rob)
	Write(("%d/%d"):format(step, GuideSteps.COUNT), view.Title, view.Hint)
	skip.Text = GuideSteps.SkipText()
	skip.Visible, go.Visible, dismiss.Visible = true, false, false
	gui.Enabled = not Covered()
	if (step ~= shownStep or view.Title ~= shownTitle) and gui.Enabled then
		shownStep, shownTitle = step, view.Title
		Flash()
	end
end

local function Over()
	if target then Route(nil) end
	Clear()
	WatchGoal()
	skip.Visible = false
	if os.clock() < doneUntil then
		if Covered() then doneUntil = os.clock() + DONE_FOR end
		Write(doneTag, doneTitle, doneHint)
		go.Visible, dismiss.Visible = false, false
		gui.Enabled = not Covered()
		return
	end
	local clear = not Covered() and not Occupied() and not (prompts > 0 and TopStack.IsShort())
	if wikiLeft > 0 then
		if clear then
			if not gui.Enabled or title.Text ~= "You're ready" then Flash() end
			wikiLeft -= TICK
		end
		Write(("%d/%d"):format(GuideSteps.COUNT, GuideSteps.COUNT), "You're ready", "Your phone has a guide")
		go.Text = "Open"
		go.Visible, dismiss.Visible = true, true
		gui.Enabled = clear
		return
	end
	local offered, before = GuideSteps.Offered(), goal
	if offered and offered ~= before then Flash() end
	goal = offered
	if not offered then
		gui.Enabled = false
		return
	end
	local onWay = player:GetAttribute("GuidedRoute") == true
	local step = offered.Now()
	if step.Text ~= shownTitle then
		shownTitle = step.Text
		Flash()
		local led = onWay and before ~= nil and Places.Goal == before.Key
		if led and offered == before and step.Target and not step.Menu then
			task.spawn(RouteOn, offered)
		elseif led and table.find(string.split(player:GetAttribute("GoalsDone") or "", ","), before.Key) then
			SetWaypoint:Fire(nil, nil, true)
		end
	end
	Write("NEXT", step.Text, if GuideSteps.Finding() then "Finding the nearest one" elseif os.clock() < lostUntil then "There's none open right now" elseif os.clock() < hereUntil then "It's right here" elseif step.Text ~= offered.Text then offered.Text else "", true)
	go.Text = GuideSteps.Button(offered)
	go.Visible, dismiss.Visible = not onWay, true
	gui.Enabled = clear
end

while true do
	task.wait(TICK)
	local step = player:GetAttribute("TutorialStep")
	if type(step) ~= "number" then continue end
	if Busy() then
		Clear()
		gui.Enabled = false
	elseif player:GetAttribute("AtRange") then
		if target then Route(nil) end
		Clear()
		gui.Enabled = false
	elseif GuideSteps.Step() > 0 then
		Live(step)
	else
		if step == 0 and lastStep == GuideSteps.COUNT and os.clock() - GuideSteps.HidAt > 5 then
			Finished(("%d/%d"):format(GuideSteps.COUNT, GuideSteps.COUNT), "Done", "")
			if not wikiShown then wikiShown, wikiLeft = true, WIKI_FOR end
		end
		shownStep, lastStep = 0, 0
		Over()
	end
end
