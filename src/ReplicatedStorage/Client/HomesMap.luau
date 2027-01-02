--!strict




local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local HomeListings = require(Client:WaitForChild("HomeListings"))
local MapGround = require(Client:WaitForChild("MapGround"))
local MapMarkers = require(Client:WaitForChild("MapMarkers"))
local MapWorld = require(Client:WaitForChild("MapWorld"))
local TvSize = require(Client:WaitForChild("TvSize"))

local HomesMap = {}

local RGB = Color3.fromRGB
local INK, WHITE, PRESS, LINE = RGB(34, 31, 28), Color3.new(1, 1, 1), RGB(243, 239, 234), RGB(230, 225, 219)
local TAKEN, OWN = RGB(150, 153, 160), RGB(166, 66, 44)
local MIDDLE = Vector2.new(0.5, 0.5)

local START, NEAREST = 0.45, 2.5
local PRESSED, WHEEL, INTO = 1.7, 1.18, 2
local PAN, TRIGGER = 420, 4
local REACH = 28
local STILL = 8
local APART = 28
local ALONE = 1.2
local HALF = 2
local SPARE = 20
local DOT, SMALL, DISC = 14, 10, 26
local PAD, HIGH = "HomesMap", Enum.ContextActionPriority.High.Value + 100

type Home = HomeListings.Home

type Mark = { At: Vector2, Count: number, Home: Home, Tier: string?, Dot: any }

export type HomesMap = { Set: ({ Home }) -> (), Start: (afresh: boolean) -> (), Pick: (Home?) -> (), Button: any }



function HomesMap.new(App: any, holder: Frame, colours: { [string]: Color3 }, up: () -> boolean, picked: (Home?) -> number): HomesMap
	local New, Corner = App.New, App.Corner
	local whole = UDim2.fromScale(1, 1)
	local world = MapWorld.Size


	local button = New("TextButton", { Name = "City", Text = "", AutoButtonColor = false, BackgroundColor3 = MapWorld.Colors.Void, BorderSizePixel = 0, ClipsDescendants = true, Size = whole, Parent = holder })
	button:SetAttribute("PadFirst", true)
	local ground, scale = MapGround.new(App, button)
	local over = New("Frame", { Name = "Homes", BackgroundTransparency = 1, ZIndex = 2, Parent = button })
	local function At(spot: Vector2): UDim2 return UDim2.fromScale(spot.X / world.X, spot.Y / world.Y) end
	local function Disc(name: string, size: number, colour: Color3, edge: Color3, thick: number): any
		return New("Frame", { Name = name, AnchorPoint = MIDDLE, BackgroundColor3 = colour, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), ZIndex = 2, Visible = false, Parent = over },
			{ Corner(DISC), New("UIStroke", { Color = edge, Thickness = thick }) })
	end
	local own = Disc("Yours", DISC, OWN, WHITE, 2)
	own.ZIndex = 3
	App.Icon("House", 17, WHITE, { ZIndex = 3, Parent = own })
	local ring = Disc("Picked", DOT + 6, WHITE, WHITE, 3)
	ring.ZIndex = 3
	local arrow = New("TextLabel", { Name = "You", AnchorPoint = MIDDLE, BackgroundTransparency = 1, Text = "▲", TextSize = 22, TextColor3 = WHITE, Size = UDim2.fromOffset(22, 22), ZIndex = 3,
		FontFace = Font.new("rbxasset://fonts/families/Arial.json"), Parent = over }, { New("UIStroke", { Color = Color3.new(), Thickness = 1.5 }) })
	local cross = App.Text("+", 30, { Name = "Cross", AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), TextXAlignment = App.Centre, Visible = false, ZIndex = 3, Parent = button })
	New("UIStroke", { Color = Color3.new(), Thickness = 1.5, Parent = cross })


	local key = New("Frame", { Name = "Key", BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(66, 24), Visible = false, ZIndex = 3, Parent = holder }, { Corner(12) })
	New("Frame", { AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = TAKEN, Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(SMALL, SMALL), ZIndex = 3, Parent = key }, { Corner(5) })
	App.Text("Taken", 14, { FontFace = App.Font("SourceSansPro"), TextColor3 = INK, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -28, 1, 0), ZIndex = 3, Parent = key })



	local middle, zoom = world / 2, START
	local homes: { Home } = {}
	local gathered: { [number]: { Mark } } = {}
	local marks: { Mark } = {}
	local spare: { any } = {}
	local function Room(): Vector2 return holder.AbsoluteSize / TvSize.Inside(holder) end
	local function View(spot: Vector2): Vector2 return (spot - middle) * zoom + Room() / 2 end


	local function Gather(step: number): { Mark }
		local list: { Mark } = {}
		local apart = if 2 ^ (step / HALF) >= ALONE then 0 else APART / 2 ^ (step / HALF)
		for _, taken in { false, true } do
			for _, home in homes do
				if home.Mine or home.Taken ~= taken then continue end
				local at = MapGround.On(home.X, home.Z)
				local joined: Mark? = nil
				for _, mark in if apart > 0 then list else {} do
					if (mark.At - at).Magnitude < apart then joined = mark break end
				end
				if not joined then
					table.insert(list, { At = at, Count = 1, Home = home, Tier = home.Tier, Dot = nil })
				elseif not taken then
					joined.Count += 1
					if joined.Tier ~= home.Tier then joined.Tier = nil end
				end
			end
		end
		return list
	end

	local function Draw(mark: Mark)
		local dot = table.remove(spare)
		if not dot then
			dot = Disc("Dot", DOT, WHITE, INK, 1.5)
			App.Text("", 14, { Name = "Count", FontFace = App.Font("SourceSansPro", Enum.FontWeight.Bold), TextXAlignment = App.Centre, Size = whole, ZIndex = 2, Parent = dot })
		end
		local many = mark.Count > 1
		local size = if many then DISC elseif mark.Home.Taken then SMALL else DOT
		dot.Size, dot.Position = UDim2.fromOffset(size, size), At(mark.At)
		dot.BackgroundColor3 = if mark.Home.Taken then TAKEN elseif mark.Tier then colours[mark.Tier] else WHITE
		dot.Count.Text, dot.Count.TextColor3 = if many then tostring(mark.Count) else "", INK
		dot.Visible, mark.Dot = true, dot
	end
	local function Rub(mark: Mark)
		mark.Dot.Visible = false
		table.insert(spare, mark.Dot)
		mark.Dot = nil
	end

	local function Look()
		local size = Room()
		if size.X < 1 or size.Y < 1 then return end
		local all = math.min(size.X / world.X, size.Y / world.Y)
		zoom = math.clamp(zoom, all, NEAREST)

		local loose = world / 2 * math.clamp((zoom / all - 1) * 2, 0, 1)
		middle = Vector2.new(math.clamp(middle.X, world.X / 2 - loose.X, world.X / 2 + loose.X), math.clamp(middle.Y, world.Y / 2 - loose.Y, world.Y / 2 + loose.Y))
		local corner = View(Vector2.zero)
		scale.Scale = zoom
		ground.Position, over.Position = UDim2.fromOffset(corner.X, corner.Y), UDim2.fromOffset(corner.X, corner.Y)
		over.Size = UDim2.fromOffset(world.X * zoom, world.Y * zoom)

		local step = math.floor(math.log(zoom, 2) * HALF)
		local now = gathered[step] or Gather(step)
		gathered[step] = now
		if now ~= marks then
			for _, mark in marks do if mark.Dot then Rub(mark) end end
			marks = now
		end
		for _, mark in marks do
			local at = View(mark.At)
			local shown = at.X > -SPARE and at.Y > -SPARE and at.X < size.X + SPARE and at.Y < size.Y + SPARE
			if shown and not mark.Dot then Draw(mark) elseif not shown and mark.Dot then Rub(mark) end
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(Look)


	local function Zoom(point: Vector2, times: number)
		local off = point - Room() / 2
		local under = middle + off / zoom
		zoom *= times
		Look()
		middle = under - off / zoom
		Look()
	end



	local function Pick(home: Home?)
		local covered = picked(home)
		ring.Visible = home ~= nil and not home.Mine
		if not home then return end
		local spot = MapGround.On(home.X, home.Z)
		ring.Position, ring.BackgroundColor3 = At(spot), if home.Taken then TAKEN else colours[home.Tier]
		local under = View(spot).Y + SPARE - (Room().Y - covered)
		if under > 0 then
			middle += Vector2.new(0, under / zoom)
			Look()
		end
	end

	local function Tap(point: Vector2)
		local best: Mark?, home: Home?, near = nil, nil, REACH
		for _, mark in marks do
			local away = (View(mark.At) - point).Magnitude
			if mark.Dot and away <= near then best, home, near = mark, mark.Home, away end
		end
		for _, one in homes do
			if one.Mine and (View(MapGround.On(one.X, one.Z)) - point).Magnitude <= near then best, home = nil, one end
		end
		if best and best.Count > 1 then
			middle, zoom = best.At, zoom * INTO
			Look()
		else
			Pick(home)
		end
	end


	button.Activated:Connect(function(input: InputObject?)
		if input and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then return end
		local size = Room()
		local best: Home?, near = nil, math.min(size.X, size.Y) / 2
		for _, home in homes do
			local away = (View(MapGround.On(home.X, home.Z)) - size / 2).Magnitude
			if away < near then best, near = home, away end
		end
		Pick(best)
	end)
	button.SelectionGained:Connect(function() cross.Visible = true end)
	button.SelectionLost:Connect(function() cross.Visible = false end)



	local down: { [any]: Vector2 } = {}
	local far = 0
	local function Finger(input: InputObject): any
		return if input.UserInputType == Enum.UserInputType.Touch then input else "Mouse"
	end
	local function On(input: InputObject): Vector2 return (Vector2.new(input.Position.X, input.Position.Y) - holder.AbsolutePosition) / TvSize.Inside(holder) end
	local function Over(input: InputObject): boolean
		local at, size = On(input), Room()
		return up() and at.X >= 0 and at.Y >= 0 and at.X <= size.X and at.Y <= size.Y
	end
	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if next(down) == nil then far = 0 end
		down[Finger(input)] = On(input)
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			if Over(input) then Zoom(On(input), WHEEL ^ input.Position.Z) end
			return
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local finger = Finger(input)
		local from = down[finger]
		if not from then return end
		local at = On(input)
		down[finger] = at
		local other: Vector2? = nil
		for one, spot in down do if one ~= finger then other = spot end end
		far += (at - from).Magnitude
		if other then
			far = math.huge
			middle -= (at - from) / 2 / zoom
			Zoom((at + other) / 2, math.max((at - other).Magnitude, 1) / math.max((from - other).Magnitude, 1))
		elseif far > STILL then
			middle -= (at - from) / zoom
			Look()
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local at = down[Finger(input)]
		if not at then return end
		down[Finger(input)] = nil
		if next(down) == nil and far <= STILL and up() then Tap(at) end
	end)

	local keys = New("Frame", { Name = "Zoom", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(44, 89), ZIndex = 3, Parent = holder }, { Corner(3) })
	for i, times in { PRESSED, 1 / PRESSED } do
		local press = App.Button({ Name = if i == 1 then "Closer" else "Further", BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, (i - 1) * 45), Size = UDim2.fromOffset(44, 44), ZIndex = 3, Parent = keys }, PRESS, { Corner(3) })
		local function Bar(wide: number, high: number)
			New("Frame", { AnchorPoint = MIDDLE, BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(wide, high), ZIndex = 3, Parent = press })
		end
		Bar(16, 2)
		if i == 1 then Bar(2, 16) end
		press.Activated:Connect(function() Zoom(Room() / 2, times) end)
	end
	App.Line(LINE, { Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 1), ZIndex = 3, Parent = keys })



	local stick, closer = Vector2.zero, { [Enum.KeyCode.ButtonR2] = 0, [Enum.KeyCode.ButtonL2] = 0 }
	local function Pad(_, state: Enum.UserInputState, input: InputObject)

		if input.UserInputType == Enum.UserInputType.MouseWheel then return if Over(input) then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass end
		local held = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			local push = Vector2.new(input.Position.X, -input.Position.Y)
			stick = if held and push.Magnitude > 0.15 then push else Vector2.zero
		else
			closer[input.KeyCode] = if held then 1 else 0
		end
		return Enum.ContextActionResult.Sink
	end
	local function You()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local here = MapMarkers.Here()
		arrow.Visible = false
		if not root or not here then return end
		local at, edge = View(MapGround.On(here.X, here.Z)), Room() - Vector2.one * 11
		if at.X < 11 or at.Y < 11 or at.X > edge.X or at.Y > edge.Y then return end
		arrow.Visible = true
		local facing = root.CFrame.LookVector
		arrow.Position, arrow.Rotation = At(MapGround.On(here.X, here.Z)), math.deg(math.atan2(-facing.Z, -facing.X)) + 90
	end
	local stepping: RBXScriptConnection? = nil
	local function Step(dt: number)
		if not up() then
			if stepping then stepping:Disconnect() end
			stepping = nil
			ContextActionService:UnbindAction(PAD)
			return
		end
		You()
		if stick ~= Vector2.zero then
			middle += stick * PAN * dt / zoom
			Look()
		end
		local trigger = closer[Enum.KeyCode.ButtonR2] - closer[Enum.KeyCode.ButtonL2]
		if trigger ~= 0 then Zoom(Room() / 2, TRIGGER ^ (trigger * dt)) end
	end

	return {
		Button = button,
		Pick = Pick,

		Set = function(list: { Home })
			homes = list
			for _, mark in marks do if mark.Dot then Rub(mark) end end
			marks = {}
			table.clear(gathered)
			own.Visible, key.Visible = false, false
			for _, home in homes do
				if home.Mine then own.Position, own.Visible = At(MapGround.On(home.X, home.Z)), true end
				if home.Taken then key.Visible = true end
			end
			Look()
		end,

		Start = function(afresh: boolean)
			local here = MapMarkers.Here()
			if afresh then
				zoom, middle = START, if here then MapGround.On(here.X, here.Z) else world / 2
			end
			Look()
			if stepping then return end
			stick, closer[Enum.KeyCode.ButtonR2], closer[Enum.KeyCode.ButtonL2] = Vector2.zero, 0, 0
			ContextActionService:BindActionAtPriority(PAD, Pad, false, HIGH, Enum.KeyCode.Thumbstick2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2, Enum.UserInputType.MouseWheel)
			stepping = RunService.RenderStepped:Connect(Step)
		end,
	}
end

return HomesMap
