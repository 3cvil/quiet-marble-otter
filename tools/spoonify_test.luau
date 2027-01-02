

local fs, roblox, serde = require("./gamefiles"), require("@lune/roblox"), require("@lune/serde")
local Enum, Vector2, Vector3, UDim2 = roblox.Enum, roblox.Vector2, roblox.Vector3, roblox.UDim2
local World = require("./fakegui")

local phone = fs.readFile("src/StarterPlayerScripts/Phone.client.luau")
local W, H = phone:match("local W, H = (%d+), (%d+)")
local STATUS, NAV = phone:match("local STATUS_H, NAV_H = (%d+), (%d+)")
local BEZEL = tonumber(phone:match("local BEZEL = (%d+)"))
W, H, STATUS, NAV = tonumber(W), tonumber(H), tonumber(STATUS), tonumber(NAV)


local function Open(wide, high, song)
	local world = World({ Width = wide, Height = high })
	local player = world.Player
	world.Services.HttpService = { JSONDecode = function(_, text) return serde.decode("json", text) end }
	world.Services.Players.PlayerAdded, world.Services.Players.PlayerRemoving = world.Signal(), world.Signal()
	local body = world.New("Humanoid")
	body.Parent = world.New("Folder")
	body._d.Extra.SeatPart = false
	player._d.Extra.Character, player._d.Extra.UserId = body.Parent, 1
	world.Services.UserInputService.MouseIcon = ""
	world.Services.UserInputService.IsGamepadButtonDown = function() return false end
	world.Services.UserInputService.GetGamepadState = function()
		return if world.Stick then { { KeyCode = Enum.KeyCode.Thumbstick1, Position = Vector3.new(world.Stick, 0, 0) } } else {}
	end
	rawset(world.Services.GuiService, "SelectedObject", false)
	world.Modules["ReplicatedStorage/Client/KeyMenu"] = { On = function() return false end }
	world.Modules["ReplicatedStorage/Client/CarExit"] = { CarOf = function() return nil end }
	world.Modules["ReplicatedStorage/PlayerSettings"] = nil
	player:SetAttribute("Settings", '{"MusicVolume":1.5}')
	player:SetAttribute("RadioSong", song or 133109240245022)
	player:SetAttribute("RadioStart", world.Now)
	player:SetAttribute("RadioStation", 6)

	local function New(class, props, children)
		local object = world.New(class)
		for name, value in props do if name ~= "Parent" then object[name] = value end end
		for _, child in children or {} do child.Parent = object end
		if props.Parent then object.Parent = props.Parent end
		return object
	end
	local gui = New("ScreenGui", { Name = "Phone", Parent = world.Gui })
	local short = high - 58 - 24 < H
	local tall = if short then math.min(H, high - 16) else H
	local gap = if short then 8 else 24
	local screen = New("Frame", { AnchorPoint = Vector2.one, Position = UDim2.new(1, -gap - BEZEL, 1, -gap - BEZEL), Size = UDim2.fromOffset(W - 2 * BEZEL, tall - 2 * BEZEL), Parent = gui })
	local function Page(name)
		local page = New("ScrollingFrame", { Name = name, Position = UDim2.fromOffset(0, STATUS), Size = UDim2.new(1, 0, 1, -STATUS - NAV), Parent = screen })
		page._d.Extra.AbsoluteWindowSize = page.AbsoluteSize
		return page
	end
	local font = roblox.Font.new("rbxasset://fonts/families/Roboto.json")
	local kit = { New = New, Page = Page, Theme = { Font = font, Bold = font }, Tint = function() end, OpenSound = function() end, Header = function() end,
		Corner = function(r) return New("UICorner", { CornerRadius = roblox.UDim.new(0, r) }) end,
		Showing = function() return true end, Greeting = function() return "Good evening" end, PawnShop = function() end,
		Text = function(text, size, props)
			local label = New("TextLabel", { Text = text, TextSize = size, BackgroundTransparency = 1 })
			for name, value in props do label[name] = value end
			return label
		end }
	for _, name in { "Grey", "Field", "Accent", "Ink", "White" } do kit[name] = roblox.Color3.new(1, 1, 1) end
	local app = world.Require("Client/SpoonifyPage")(kit)
	app.ShowPlaying()
	world.Run(0.5)
	return world, screen:FindFirstChild("Spoonify"), kit
end

local function Fail(what, got, want) error(`{what}: got {got}, wanted {want}`, 2) end
local function Same(got, want, what) if got ~= want then Fail(what, got, want) end end


local WORDS, NO_WORDS = 133109240245022, 126423680384162
for _, size in { { 1280, 720 }, { 667, 375 }, { 844, 390 }, { 800, 360 }, { 1024, 768 }, { 640, 600 } } do
	for _, song in { WORDS, NO_WORDS } do
		local world, page = Open(size[1], size[2], song)
		local name = `{size[1]}x{size[2]}, song {song}`
		local now = page:FindFirstChild("Now")
		Same(now.Visible, true, name .. ": the song's page")
		local px, py, pw, ph = world.Rect(page)
		local boxes = {}
		local function Box(object, what)
			local x, y, w, h = world.Rect(object)
			table.insert(boxes, { What = what, X = x - px, Y = y - py, R = x - px + w, B = y - py + h })
		end
		local art
		for _, object in now:GetDescendants() do
			if object:IsA("TextButton") and object.Visible and object.Size.Y.Offset < 100 then Box(object, object.Name) end
			if object:IsA("TextLabel") and object.Visible and object.Text ~= "" and object.Text ~= "Lyrics" and not object:FindFirstAncestorWhichIsA("TextButton") then Box(object, object.Text) end
			if object:IsA("ImageLabel") and not art and object._d.Parent._d.Class == "Frame" then art = object Box(object, "the cover") end
		end
		assert(#boxes >= 16, `{name}: only {#boxes} things on the page`)
		for i, a in boxes do
			assert(a.X >= -0.1 and a.R <= pw + 0.1, `{name}: {a.What} is off the side`)
			for j = i + 1, #boxes do
				local b = boxes[j]
				local across, down = math.min(a.R, b.R) - math.max(a.X, b.X), math.min(a.B, b.B) - math.max(a.Y, b.Y)

				local times = (a.What == "Seek" or b.What == "Seek") and (a.What:match("^%d+:%d+$") or b.What:match("^%d+:%d+$"))
				assert(across <= 1 or down <= 1 or times, `{name}: {a.What} and {b.What} overlap by {across} by {down}`)
			end
			if a.What == "Volume" or a.What == "Speaker" or a.What == "Play" then
				assert(a.B <= ph, `{name}: {a.What} ends at {a.B} of the {ph} there is`)
				assert(a.B - a.Y >= 44, `{name}: {a.What} is {a.B - a.Y} high`)
			end
		end
	end
end

local MOUSE, TOUCH, MOVE = Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.UserInputType.MouseMovement
local world, page, kit = Open(1280, 720)
local input, settings = world.Services.UserInputService, world.Require("PlayerSettings")
local now = page:FindFirstChild("Now")
local bar, speaker, scroll = now:FindFirstChild("Volume", true), now:FindFirstChild("Speaker", true), now:FindFirstChildOfClass("ScrollingFrame")
local x, _, wide = world.Rect(bar)
local line = bar._d.Parent:FindFirstChildOfClass("Frame")
local fill = line:FindFirstChildOfClass("Frame")
local cross, waves
for _, image in speaker:GetDescendants() do
	if image:IsA("ImageLabel") then if image.Size.X.Offset == 10 then cross = image else waves = image end end
end
local function Event(kind, part) return { UserInputType = kind, UserInputState = Enum.UserInputState.Begin, Position = Vector3.new(x + wide * part, 0, 0) } end
local function Volume(want, what)
	local got = settings.Get("MusicVolume")
	if math.abs(got - want) > 0.001 then Fail(what, got, want) end
	if math.abs(fill.Size.X.Scale - want / 3) > 0.001 then Fail(what .. ", the bar", fill.Size.X.Scale, want / 3) end
	Same(cross.Visible, want == 0, what .. ", the cross on the speaker")
	Same(waves.Size.X.Offset, if want == 0 then 13 else 20, what .. ", the speaker's waves")
end
local function Green(want, what) Same(fill.BackgroundColor3.R < 0.5, want, what .. ", green") end
local function Saves(want, what)
	world.Run(2)
	local count, last = 0, nil
	for _, sent in world.Sent do
		Same(sent[1], "ReplicatedStorage/RemoteEvents/SaveSettings", what .. ", a call")
		count += 1
		last = sent[2].MusicVolume
	end
	Same(count, want, what .. ", saves")
	if want > 0 then Same(last, settings.Get("MusicVolume"), what .. ", the saved volume") end
	table.clear(world.Sent)
end
Volume(1.5, "as it was saved") Green(false, "at rest")


bar.InputBegan:Fire(Event(MOUSE, 0.5)) Green(true, "held")
for i = 1, 90 do
	input.InputChanged:Fire(Event(MOVE, 0.5 + i / 300))
	world.Run(1 / 30)
	if i == 30 then Volume(1.8, "part of the way") end
end
Same(#world.Sent, 0, "calls while dragging")
input.InputEnded:Fire(Event(MOUSE, 0.8)) Green(false, "let go")
Volume(2.4, "dragged") Saves(1, "dragged")
input.InputChanged:Fire(Event(MOVE, 0.1)) Volume(2.4, "moving the mouse after") Saves(0, "moving the mouse after")


speaker.Activated:Fire() Volume(0, "muted") Saves(1, "muted")
speaker.Activated:Fire() Volume(2.4, "unmuted") Saves(1, "unmuted")
bar.InputBegan:Fire(Event(MOUSE, 0.8))
for i = 7, -2, -1 do input.InputChanged:Fire(Event(MOVE, i / 10)) end
input.InputEnded:Fire(Event(MOUSE, 0)) Volume(0, "dragged to nothing") Saves(1, "dragged to nothing")
speaker.Activated:Fire() Volume(2.4, "back from nothing") Saves(1, "back from nothing")


local finger, thumb = Event(TOUCH, 0.5), Event(TOUCH, 0.1)
bar.InputBegan:Fire(finger) Same(scroll.ScrollingEnabled, false, "scrolling while dragging")
input.InputChanged:Fire(thumb) Volume(1.5, "the other thumb moving")
input.InputEnded:Fire(thumb) Green(true, "the other thumb lifting")
finger.Position = Event(TOUCH, 0.6).Position
input.InputChanged:Fire(finger) Volume(1.8, "the finger moving")
input.InputEnded:Fire(finger) Same(scroll.ScrollingEnabled, true, "scrolling again") Green(false, "the finger lifting") Saves(1, "a finger")


local passing = Event(TOUCH, 0.1)
passing.UserInputState = Enum.UserInputState.Change
bar.InputBegan:Fire(passing) Volume(1.8, "a finger sliding across") Green(false, "a finger sliding across") Same(scroll.ScrollingEnabled, true, "scrolling as one slides across")


bar.InputBegan:Fire(Event(TOUCH, 0.5))
local after = Event(TOUCH, 0.7)
bar.InputBegan:Fire(after) Volume(2.1, "a press after a lost finger")
input.InputEnded:Fire(after) Same(scroll.ScrollingEnabled, true, "scrolling after a lost finger") Green(false, "after a lost finger") Saves(1, "after a lost finger")
bar.InputBegan:Fire(Event(MOUSE, 0.6)) input.InputEnded:Fire(Event(MOUSE, 0.6)) Saves(1, "back to where it was")


world.Services.GuiService.SelectedObject = bar
bar.SelectionGained:Fire() world.Run(0.1) Green(true, "picked")
world.Stick = 1 world.Run(1.5) Same(#world.Sent, 0, "calls while the stick is held")
local pushed = settings.Get("MusicVolume")
assert(pushed > 2.4 and pushed <= 3, `the stick left it at {pushed}`)
world.Stick = nil world.Run(0.1) Volume(pushed, "the stick") Saves(1, "the stick")
world.Services.GuiService.SelectedObject = false
bar.SelectionLost:Fire() world.Run(0.1) Green(false, "not picked")


settings.Set("MusicVolume", 0.6) Volume(0.6, "changed in Settings") Saves(1, "changed in Settings")
local curves = 0
world.Environment.Path2DControlPoint = { new = function(at, left, right) return { Position = at, LeftTangent = left, RightTangent = right } end }
local New = kit.New
kit.New = function(class, props, children)
	if class ~= "Path2D" then return New(class, props, children) end
	return { SetControlPoints = function(_, points)
		curves += 1
		Same(#points, 6, "points on the equaliser's curve")
	end }
end
world.Require("Client/SoundPage")(kit)
kit.New = New
local sound = page._d.Parent:FindFirstChild("Sound")
Same(sound:FindFirstChild("MusicVolume", true), nil, "the sound page's volume")
assert(sound:FindFirstChild("MusicOthers", true) and sound:FindFirstChild("MusicNoise", true), "the sound page's other sliders")
for _, button in sound:GetChildren() do if button:IsA("TextButton") and button.Text == "Reset" then button.Activated:Fire() end end
Volume(0.6, "after the sound page's Reset")
local before = curves
settings.Set("MusicEq3", 6)
assert(curves > before, "the curve follows a band")
print("spoonify: all good")
