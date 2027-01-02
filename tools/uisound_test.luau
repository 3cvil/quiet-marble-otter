

local roblox = require("@lune/roblox")
local Enum, Vector2, Vector3, UDim2 = roblox.Enum, roblox.Vector2, roblox.Vector3, roblox.UDim2
local World = require("./fakegui")

for _, deferred in { false, true } do
	local world = World({ Deferred = deferred, Settings = { MenuSounds = 1 } })
	local input, guiService = world.Services.UserInputService, world.Services.GuiService
	local mouse, held = Vector2.zero, false
	input.MouseEnabled = true
	input.GetMouseLocation = function() return mouse end
	input.IsMouseButtonPressed = function() return held end
	rawset(guiService, "SelectedObject", false)
	world.Modules["ReplicatedStorage/Client/KeyMenu"] = { IsClose = function(button) return button.Text == "X" end }

	local function Make(class, props)
		local object = world.New(class)
		for name, value in props do if name ~= "Parent" then object[name] = value end end
		object.Parent = props.Parent
		return object
	end
	local function Button(parent, text, y)
		return Make("TextButton", { Text = text, Active = true, Position = UDim2.fromOffset(100, y), Size = UDim2.fromOffset(200, 40), Parent = parent })
	end
	local shop = Make("ScreenGui", { Name = "Shop", Parent = world.Gui })
	local buy = Button(shop, "Buy", 100)
	local UISound = world.Require("Client/UISound")
	world.Start("UISounds")
	local close, other = Button(shop, "X", 200), Button(shop, "Other", 300)

	local function Expect(what, ...)
		world.Run(0.1)
		local want, got = table.concat({ ... }, " "), table.concat(world.Played, " ")
		assert(got == want, `{what}: played "{got}", not "{want}" (deferred {deferred})`)
		table.clear(world.Played)
		world.Run(2)
	end
	local function Event(kind, x, y) return { UserInputType = kind, Position = Vector3.new(x, y, 0) } end
	local MOUSE, TOUCH = Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch
	local function Down(button) button.MouseButton1Down:Fire() world.Run(0.05) end
	local function Press(button, y)
		mouse = Vector2.new(150, y)
		Down(button)
		input.InputEnded:Fire(Event(MOUSE, 150, y))
	end
	local function Hover(button, y)
		mouse = Vector2.new(150, y)
		button.MouseEnter:Fire()
		world.Run(0.05)
	end

	Press(buy, 110) Expect("a press", "UIClick")
	Press(close, 210) Expect("the X", "UIBack")
	Down(buy) input.InputEnded:Fire(Event(MOUSE, 500, 500)) Expect("let go somewhere else")
	input.InputEnded:Fire(Event(MOUSE, 150, 110)) Expect("then let go on it without pressing")
	Down(other) other:Destroy() input.InputEnded:Fire(Event(MOUSE, 150, 310)) Expect("a button that goes as it's pressed", "UIClick")
	Down(buy) input.InputEnded:Fire(Event(TOUCH, 900, 600)) input.InputEnded:Fire(Event(TOUCH, 150, 110)) Expect("the other thumb lifting", "UIClick")
	Down(buy) buy.Position = UDim2.fromOffset(100, 80) input.InputEnded:Fire(Event(TOUCH, 150, 110)) Expect("a finger scrolling")
	buy.Position = UDim2.fromOffset(100, 100)
	buy.Active = false Press(buy, 110) Expect("a button that's off") buy.Active = true


	local gun = Make("ScreenGui", { Name = "GunButtons", Parent = world.Gui })
	Press(Button(gun, "", 100), 110) Expect("the fire button")
	local atm = Make("ScreenGui", { Name = "ATMMenu", Parent = world.Gui })
	atm:SetAttribute("OwnSounds", true)
	Press(Button(atm, "1", 100), 110) Expect("a menu with its own sounds")
	local prompts = Make("ScreenGui", { Name = "ProximityPrompts", Parent = world.Gui })
	Press(Button(prompts, "", 100), 110) Expect("a prompt in the world")
	local backdrop = Make("TextButton", { Text = "", Active = true, Size = UDim2.fromScale(1, 1), Parent = shop })
	Press(backdrop, 110) Expect("the backdrop")


	Press(buy, 110) world.Run(0.03) UISound.Play("Open") Expect("a press that opens a window", "UIClick", "UIOpen")
	UISound.Play("Open") Press(buy, 110) Expect("the window first", "UIOpen")
	UISound.Play("Back") UISound.Play("Open") UISound.Play("Back") Expect("one window for another", "UIBack", "UIOpen")
	Press(buy, 110) world.Run(0.03) UISound.Play("BagOpen") Expect("the inventory", "UIClick", "UIBagOpen", "UIBagOpen1") UISound.Play("BagClose") Expect("and shut", "UIBagClose")
	for _ = 1, 3 do UISound.Play("Error") end Expect("refusals make no sound")


	Hover(buy, 110) Expect("hovering in play")
	world.Player:SetAttribute("PromptsCovered", true)
	Hover(close, 210) Expect("hovering in a menu", "UIHover")
	close.MouseEnter:Fire() Expect("the menu moving under a still mouse")
	held = true Hover(buy, 111) held = false Expect("dragging over it")
	for i = 1, 8 do
		mouse = Vector2.new(150, 100 + i * 5)
		local under = if i % 2 == 0 then buy else close
		under.MouseEnter:Fire()
		world.Run(0.01)
	end
	world.Run(0.1)
	assert(#world.Played >= 2 and #world.Played <= 4, `running down a list in a quarter of a second: {#world.Played} sounds`)
	table.clear(world.Played)
	world.Run(2)


	local function Key(code) input.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, Position = Vector3.zero }) end
	local function Pick(button)
		rawset(guiService, "SelectedObject", button)
		guiService:GetPropertyChangedSignal("SelectedObject"):Fire()
	end
	Pick(buy) Expect("the game picking one")
	Key(Enum.KeyCode.Down) Pick(close) Expect("an arrow", "UIHover")
	Pick(buy) Key(Enum.KeyCode.Down) Expect("an arrow heard after it moved", "UIHover")
	Key(Enum.KeyCode.Down)
	for i = 1, 10 do Pick(if i % 2 == 0 then buy else close) world.Run(0.1) end
	Expect("an arrow held down", "UIHover")
	local function Stick(x) input.InputChanged:Fire({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.Thumbstick1, Position = Vector3.new(x, 0, 0) }) end
	Stick(1)
	for i = 1, 6 do Pick(if i % 2 == 0 then buy else close) world.Run(0.4) end
	Expect("the stick held over", "UIHover")
	Stick(0) Stick(1) Pick(close) Expect("the stick pushed again", "UIHover")
	Stick(0) Pick(buy) world.Run(1)
	Key(Enum.KeyCode.Return) Expect("Enter", "UIClick")

	world.Set("MenuSounds", 0)
	Press(buy, 110) Expect("Menu sounds off")
end
print("menu sounds ok")
