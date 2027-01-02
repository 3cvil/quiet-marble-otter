


local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local MOUSE_MOVED = 12
local BLUE = Color3.fromRGB(70, 175, 255)
local KEYS = { Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Return,
	Enum.KeyCode.Tab, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Backspace }

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local hudChanged = Instance.new("BindableEvent")

local KeyMenu = {
	Open = {} :: { Instance },
	HudChanged = hudChanged.Event,
}
KeyMenu.HitAt = -math.huge
local on, hud = false, false
local mouseFrom: Vector2? = nil
local closers: { [Instance]: () -> () } = {}

function KeyMenu.On(): boolean
	return on and UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad
end


function KeyMenu.SetClose(menu: Instance, close: () -> ())
	closers[menu] = close
end



local shows: { [Instance]: string } = {}
local hits: { [Instance]: () -> () } = {}
function KeyMenu.Watch(menu: Instance, property: string)
	shows[menu] = property
	menu.Destroying:Connect(function() shows[menu], hits[menu] = nil, nil end)
end
function KeyMenu.OnHit(menu: Instance, hit: () -> ())
	hits[menu] = hit
end
local MOST_STEPS = 6
function KeyMenu.Hit()
	KeyMenu.HitAt = os.clock()
	for menu, property in table.clone(shows) do
		if not (menu :: any)[property] or menu:GetAttribute("StayOpen") then continue end
		if hits[menu] then hits[menu]() continue end
		local close = closers[menu]
		if not close then (menu :: any)[property] = false continue end
		for _ = 1, MOST_STEPS do
			close()
			if not (menu :: any)[property] then break end
		end
	end
end

function KeyMenu.Shown(object: GuiObject, _menu: Instance): boolean
	local at: Instance? = object
	while at do
		if at:IsA("GuiObject") and not at.Visible then return false end
		if at:IsA("LayerCollector") then return at.Enabled end
		at = at.Parent
	end
	return true
end

function KeyMenu.IsClose(object: Instance): boolean
	return object:IsA("TextButton") and (object.Text == "X" or object.Text == "×")
end


function KeyMenu.Usable(object: Instance, menu: Instance): boolean
	if not (object:IsA("GuiButton") or object:IsA("TextBox")) or not object.Selectable or not object.Active then return false end
	local size = object.AbsoluteSize
	return size.X >= 8 and size.Y >= 8 and size.X <= workspace.CurrentCamera.ViewportSize.X * 0.9 and KeyMenu.Shown(object, menu)
end



local function InOrder(root: Instance): { GuiObject }
	local units: { GuiObject } = {}
	local known: { [Instance]: boolean } = {}
	local view = workspace.CurrentCamera.ViewportSize
	for _, object in root:GetDescendants() do
		if not KeyMenu.Usable(object, root) then continue end
		if root == playerGui then
			local middle = (object :: GuiObject).AbsolutePosition + (object :: GuiObject).AbsoluteSize / 2
			if middle.X < 0 or middle.Y < -60 or middle.X > view.X or middle.Y > view.Y then continue end
		end
		local unit = object
		local at = object.Parent
		while at and at ~= root do
			if at:IsA("ScrollingFrame") then unit = at end
			at = at.Parent
		end
		if not known[unit] then
			known[unit] = true
			table.insert(units, unit :: GuiObject)
		end
	end
	table.sort(units, function(a, b) return a.AbsolutePosition.Y < b.AbsolutePosition.Y end)
	local row, top, height = {}, -math.huge, 0
	for _, unit in units do
		local size = if unit:IsA("ScrollingFrame") then 0 else unit.AbsoluteSize.Y
		if unit.AbsolutePosition.Y + size / 2 > top + height then top, height = unit.AbsolutePosition.Y, size end
		row[unit] = top
	end
	table.sort(units, function(a, b)
		if row[a] ~= row[b] then return row[a] < row[b] end
		return a.AbsolutePosition.X < b.AbsolutePosition.X
	end)
	local list: { GuiObject } = {}
	for _, unit in units do
		if unit:IsA("ScrollingFrame") then table.move(InOrder(unit), 1, 1e4, #list + 1, list) else table.insert(list, unit) end
	end
	return list
end


local function ScrollTo(object: GuiObject)
	local list = object:FindFirstAncestorWhichIsA("ScrollingFrame")
	if not list then return end
	local above = list.AbsolutePosition.Y - object.AbsolutePosition.Y
	local below = object.AbsolutePosition.Y + object.AbsoluteSize.Y - list.AbsolutePosition.Y - list.AbsoluteWindowSize.Y
	local move = if above > 0 then -above - 6 elseif below > 0 then below + 6 else 0
	if move ~= 0 then list.CanvasPosition += Vector2.new(0, move) end
end

local function Pick(object: GuiObject?)
	GuiService.SelectedObject = object
	if object then ScrollTo(object) end
end

local function Root(): Instance
	return KeyMenu.Open[#KeyMenu.Open] or playerGui
end


function KeyMenu.First(root: Instance): GuiObject?
	local list = InOrder(root)
	for _, object in list do if object:GetAttribute("PadFirst") then return object end end
	for _, object in list do if not KeyMenu.IsClose(object) and not object:GetAttribute("PadLast") then return object end end
	return list[1]
end

local function Step(by: number)
	local list = InOrder(Root())
	if #list == 0 then return end
	local at = GuiService.SelectedObject and table.find(list, GuiService.SelectedObject)
	Pick(if at then list[(at - 1 + by) % #list + 1] else KeyMenu.First(Root()))
end

local Bind: () -> ()
local function SetHud(to: boolean)
	if hud == to then return end
	hud = to
	hudChanged:Fire(to)
	Bind()
end

local function Start()
	if not on then
		on = true
		mouseFrom = UserInputService:GetMouseLocation()
	end
	local picked = GuiService.SelectedObject
	if not picked or not picked:IsDescendantOf(Root()) then Pick(KeyMenu.First(Root())) end
end

local function Stop()
	if not on then return end
	on = false
	GuiService.SelectedObject = nil
	SetHud(false)
end
KeyMenu.Stop = Stop

local function Back()
	local menu = KeyMenu.Open[#KeyMenu.Open]
	if not menu then Stop() return end
	if closers[menu] then closers[menu]() return end
	for _, object in InOrder(menu) do
		if KeyMenu.IsClose(object) then Pick(object) return end
	end
end

local STEPS = { [Enum.KeyCode.Q] = -1, [Enum.KeyCode.E] = 1, [Enum.KeyCode.Tab] = 1 }
local function OnKey(_, state: Enum.UserInputState, input: InputObject)
	if UserInputService:GetFocusedTextBox() or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		return Enum.ContextActionResult.Pass
	end
	if Players.LocalPlayer:GetAttribute("BindingKey") then return Enum.ContextActionResult.Sink end
	local key = input.KeyCode

	local top = KeyMenu.Open[#KeyMenu.Open]
	if not hud and not on and top and top.Name == "Phone" and (STEPS[key] or key == Enum.KeyCode.Backspace) then
		return Enum.ContextActionResult.Pass
	end
	if key == Enum.KeyCode.Return then
		local picked = GuiService.SelectedObject
		if state == Enum.UserInputState.End then

			if hud then task.delay(0.05, function() if hud then Stop() end end) end
		elseif state == Enum.UserInputState.Begin and not picked then
			Start()
		elseif state == Enum.UserInputState.Begin and picked and picked:IsA("TextBox") then
			task.defer(function() if not UserInputService:GetFocusedTextBox() then picked:CaptureFocus() end end)
		end
		return Enum.ContextActionResult.Sink
	end
	if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
	if key == Enum.KeyCode.Backspace then
		Back()
	elseif not on or not GuiService.SelectedObject then
		Start()
	elseif STEPS[key] then
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		Step(if key == Enum.KeyCode.Tab and shift then -1 else STEPS[key])
	end
	return Enum.ContextActionResult.Sink
end

local bound = false
function Bind()
	local wanted = hud or #KeyMenu.Open > 0
	if wanted == bound then return end
	bound = wanted
	if wanted then
		ContextActionService:BindActionAtPriority("KeyMenu", OnKey, false, Enum.ContextActionPriority.High.Value + 5, table.unpack(KEYS))
	else
		ContextActionService:UnbindAction("KeyMenu")
	end
end


local pressedFromHud = 0
function KeyMenu.MenuOpened(menu: Instance)
	Bind()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad or UserInputService.PreferredInput == Enum.PreferredInput.Touch then return end
	if hud then SetHud(false) end
	local first = KeyMenu.First(menu)


	if on or os.clock() - pressedFromHud < 1 or not menu:GetAttribute("OutlineOnKey")
		and (UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default or (first and first:GetAttribute("PadFirst"))) then Start() end
end
function KeyMenu.MenuClosed()
	if #KeyMenu.Open == 0 then Stop() end
	Bind()
end

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Return and hud then pressedFromHud = os.clock() end
	if not on then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then Stop() end
	if hud and (input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.D) then Stop() end
end)
UserInputService.InputChanged:Connect(function(input)
	if not on or input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then return end
	local picked = GuiService.SelectedObject
	local menu = KeyMenu.Open[#KeyMenu.Open]
	if picked and picked:GetAttribute("PadFirst") and not (menu and menu:GetAttribute("OutlineOnKey")) then return end
	if mouseFrom and (UserInputService:GetMouseLocation() - mouseFrom).Magnitude > MOUSE_MOVED then Stop() end
end)


UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local now = UserInputService.PreferredInput
	if now == Enum.PreferredInput.Touch then Stop() end
	if not on and now ~= Enum.PreferredInput.Gamepad then GuiService.SelectedObject = nil end
end)


GuiService.AutoSelectGuiEnabled = false
UserInputService.InputBegan:Connect(function(input)
	if not PlayerSettings.Is("Navigate", input) or UserInputService:GetFocusedTextBox() or Players.LocalPlayer:GetAttribute("BindingKey") then return end
	if on then Stop() return end
	if #KeyMenu.Open == 0 then SetHud(true) end
	Start()
end)


local function Ring(colour: Color3, out: number, thickness: number, parent: Instance?): Frame
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.Position, ring.Size = UDim2.fromOffset(-out, -out), UDim2.new(1, out * 2, 1, out * 2)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = colour, thickness
	stroke.Parent = ring
	ring.Parent = parent
	return ring
end
local outline = Ring(BLUE, 1, 3)
outline.Name = "KeyOutline"
Ring(Color3.new(), 0, 1, outline)
playerGui.SelectionImageObject = outline

return KeyMenu
