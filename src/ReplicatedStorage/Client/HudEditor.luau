--!strict




local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local HudSpec = require(ReplicatedStorage:WaitForChild("HudSpec"))
local KeyMenu = require(script.Parent:WaitForChild("KeyMenu"))
local MenuLook = require(script.Parent:WaitForChild("MenuLook"))
local MenuPrompts = require(script.Parent:WaitForChild("MenuPrompts"))
local PadMenu = require(script.Parent:WaitForChild("PadMenu"))
local PadSlider = require(script.Parent:WaitForChild("PadSlider"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME: any = UIStyle.Current()
local Make = UIStyle.Make

local player = Players.LocalPlayer
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local GOLD, RED = Color3.fromHex("E8C05C"), Color3.fromHex("D7263D")
local ACTION = "HudEditor"
local EDGE, ROW, HEAD, PANEL, LIST = 8, 40, 44, 240, 222
local BAR_TALL, BAR_WIDE = 52, 370
local HOLD, AGAIN = 0.35, 0.07
local TOUCHING = 4
local STICK_SLOW, STICK_FAST = 60, 600

local BUSY = { "InMenu", "InCreator", "WindowOpen", "MenuOpen" }
local PRESETS = { "Default", "Small", "Large", "Bare", "Left hand" }

type Handle = {
	Id: string, Frame: Frame, Edge: UIStroke, Name: TextLabel,
	At: Vector2?, Size: Vector2, Live: boolean,
	Corner: Vector2, Box: Vector2,
	Red: boolean,
}
type Line = { At: number, Parts: { number } }
type Drag = {
	Id: string, Touch: InputObject?, Kind: string,
	From: Vector2, Now: Vector2, Corner: Vector2, Box: Vector2, Size: number, Under: { string },
	Side: Vector2?,
	Second: InputObject?, Other: Vector2, Spread: number,
}

local HudEditor = {}

local root: TextButton, back: Frame, front: Frame, layer: Frame, bar: Frame, panel: Frame, chips: Frame
local grip: Frame, nameTag: TextLabel, guides: { X: Frame, Y: Frame }
local list: ScrollingFrame, title: TextLabel, modeButton: TextButton, undoButton: TextButton
local open, touch, pad = false, false, false
local device = ""
local handles: { [string]: Handle } = {}
local picked: string? = nil
local page: string? = nil
local focus = "Hud"
local lifted: { Id: string, Own: any, Free: Vector2? }? = nil
local drag: Drag? = nil
local fresh: { () -> () } = {}
local stopWatch: (() -> ())? = nil
local links: { RBXScriptConnection } = {}
local liftLink: RBXScriptConnection? = nil
local gunHeld: Instance? = nil
local every: { size: number?, o: number?, c: string? } = {}
local presses = 0

local Close: () -> (), DrawPanel: () -> (), Arrange: () -> (), Focus: (string) -> ()

local function GunContext(): any
	local inputs = ReplicatedStorage:FindFirstChild("Inputs")
	return inputs and inputs:FindFirstChild("GunContext")
end
local function InHand(): Instance?
	local character = player.Character
	return character and (GunSpread.Mounted(character) or character:FindFirstChildOfClass("Tool")) or nil
end



local function Within(point: Vector2, corner: Vector2, size: Vector2): boolean
	return point.X >= corner.X and point.Y >= corner.Y and point.X <= corner.X + size.X and point.Y <= corner.Y + size.Y
end
local function Over(object: GuiObject, point: Vector2): boolean
	return object.Visible and Within(point, object.AbsolutePosition, object.AbsoluteSize)
end
local function Set(object: GuiObject, corner: Vector2, size: Vector2?)
	local at = corner - root.AbsolutePosition
	object.Position = UDim2.fromOffset(math.round(at.X), math.round(at.Y))
	if size then object.Size = UDim2.fromOffset(math.round(size.X), math.round(size.Y)) end
end

local function Overlap(a: Vector2, aSize: Vector2, b: Vector2, bSize: Vector2): boolean
	local across = math.min(a.X + aSize.X, b.X + bSize.X) - math.max(a.X, b.X)
	local down = math.min(a.Y + aSize.Y, b.Y + bSize.Y) - math.max(a.Y, b.Y)
	return across > TOUCHING and down > TOUCHING
end

local function Top(left: number, wide: number): number
	local at = HudLayout.Area()
	local free, inset = GuiService.TopbarInset, GuiService:GetGuiInset().Y
	local covered = free.Height > 0 and (left < free.Min.X or left + wide > free.Max.X)
	return math.max(at.Y, if covered then free.Max.Y - inset else at.Y) + EDGE
end

local function Shown(id: string): boolean
	local spec = HudSpec.Widgets[id]
	return HudLayout.On(id) and not spec.Own and (not spec.Guns or HudLayout.Editing() == "Gun")
end

local function Paint(handle: Handle)
	local on = handle.Id == picked
	local edge = handle.Edge
	edge.Color = if handle.Red then RED elseif on then GOLD else WHITE
	edge.Thickness = if on or handle.Red then 2 else 1
	edge.Transparency = if on or handle.Red then 0 elseif handle.Live then 0.45 else 0.7
	handle.Name.Visible = not handle.Live and not on
	handle.Frame.ZIndex = if on then 2 else 1
end


local function GripSide(handle: Handle): Vector2
	if drag and drag.Side and drag.Id == handle.Id then return drag.Side end
	local at, size = HudLayout.Area()
	local middle, centre = handle.Corner + handle.Box / 2, at + size / 2
	return Vector2.new(if middle.X > centre.X + 1 then 0 else 1, if middle.Y > centre.Y + 1 then 0 else 1)
end
local function DressPicked()
	local handle = picked and handles[picked]
	local on = handle ~= nil and handle.At ~= nil
	nameTag.Visible, grip.Visible = on, on and not pad and not HudSpec.Widgets[(handle :: Handle).Id].Fixed
	if not handle or not on then return end
	local at, size = HudLayout.Area()
	nameTag.Text = HudSpec.Widgets[handle.Id].Name
	local above = handle.Corner.Y - 20 >= at.Y
	local x = math.clamp(handle.Corner.X + handle.Box.X / 2, at.X + 60, math.max(at.X + size.X - 60, at.X + 60))
	Set(nameTag, Vector2.new(x - 60, if above then handle.Corner.Y - 20 else handle.Corner.Y + handle.Box.Y + 2))
	Set(grip, handle.Corner + handle.Box * GripSide(handle) - Vector2.one * grip.Size.X.Offset / 2)
end

local function Follow(handle: Handle)
	local at, size, live = HudLayout.Rect(handle.Id)
	handle.At, handle.Frame.Visible = at, at ~= nil
	if not (at and size) then return end
	local least = if touch then 44 else 20
	handle.Size, handle.Live = size, live
	handle.Box = size:Max(Vector2.new(least, least))
	handle.Corner = at - (handle.Box - size) / 2
	Set(handle.Frame, handle.Corner, handle.Box)
	Paint(handle)
	if handle.Id == picked then DressPicked() end
end

local function Outline(id: string): Handle
	local frame = Make("Frame", { Name = id, BackgroundTransparency = 1, Parent = layer }, { Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	local handle: Handle = {
		Id = id, Frame = frame, At = nil, Size = Vector2.zero, Live = false, Corner = Vector2.zero, Box = Vector2.zero, Red = false,
		Edge = Make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame }),
		Name = UIStyle.Label(HudSpec.Widgets[id].Name, 13, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
			TextTransparency = 0.25, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame }),
	}
	if not touch and not pad then DragCursor.Watch(frame) end
	return handle
end


local function Refresh()
	for _, id in HudSpec.Order do
		local handle = handles[id]
		if Shown(id) then
			handle = handle or Outline(id)
			handles[id] = handle
			Follow(handle)
		elseif handle then
			handle.Frame:Destroy()
			handles[id] = nil
		end
	end
	DressPicked()
end


local function Usual(handle: Handle): (Vector2?, Vector2)
	local middle, wide = HudLayout.Home(handle.Id)
	if not (middle and wide) then return nil, Vector2.zero end
	if HudSpec.Widgets[handle.Id].Hand and handle.Id ~= "Stick" and HudLayout.Mirrored() then
		local at, size = HudLayout.Area()
		middle = Vector2.new(2 * at.X + size.X - middle.X, middle.Y)
	end
	local size = Vector2.new(wide, wide * handle.Size.Y / math.max(handle.Size.X, 1))
	return middle - size / 2, size
end


local function MarkRed()
	local buttons: { Handle } = {}
	for id, handle in handles do
		handle.Red = false
		local spec = HudSpec.Widgets[id]
		if spec.Press and (not spec.Pick or HudLayout.Moved(id)) and handle.Live and handle.At then table.insert(buttons, handle) end
	end
	for i, a in buttons do
		for j = i + 1, #buttons do
			local b = buttons[j]
			if not Overlap(a.At :: Vector2, a.Size, b.At :: Vector2, b.Size) then continue end
			if HudSpec.Widgets[a.Id].Pick or HudSpec.Widgets[b.Id].Pick then
				if a.Id ~= "Toolbar" and b.Id ~= "Toolbar" then continue end
			else
				local aWas, aSize = Usual(a)
				local bWas, bSize = Usual(b)
				if aWas and bWas and Overlap(aWas, aSize, bWas, bSize) then continue end
			end
			a.Red, b.Red = true, true
		end
	end
	for _, handle in handles do Paint(handle) end
end


local function Under(point: Vector2): { string }
	local found: { Handle } = {}
	for _, handle in handles do
		if handle.At and Within(point, handle.Corner, handle.Box) then table.insert(found, handle) end
	end
	table.sort(found, function(a: Handle, b: Handle)
		local one, two = a.Box.X * a.Box.Y, b.Box.X * b.Box.Y
		return if one == two then a.Id < b.Id else one < two
	end)
	local ids = {}
	for i, handle in found do ids[i] = handle.Id end
	return ids
end



local function Busy(): boolean return drag ~= nil and drag.Kind ~= "Press" or lifted ~= nil end

local function Turn(to: string?)
	if page == to and to ~= "Widget" then return end
	page = to
	DrawPanel()
	Arrange()
end
local function Pick(id: string?)
	picked = id
	HudLayout.Edit(HudLayout.Editing() or "Hands", id)
	Refresh()
	MarkRed()
	page = if id then "Widget" else nil
	DrawPanel()
	Arrange()
end
local function PickNear(point: Vector2)
	local best: string?, least = nil, math.huge
	for id, handle in handles do
		local far = (handle.Corner + handle.Box / 2 - point).Magnitude
		if handle.At and far < least then best, least = id, far end
	end
	Pick(best)
end

local function Changed()
	Refresh()
	MarkRed()
	if picked and not handles[picked] then Pick(nil) else Arrange() end
end

local function SetMode(to: string)
	HudLayout.Edit(to, picked)
	Changed()
end
local function Undo()
	HudLayout.Undo()
	Changed()
	if page == "Add" or page == "All" then DrawPanel() end
end
local function Remove()
	local id = picked
	if not id or HudSpec.Locked(id, device) then return end
	local handle = handles[id]
	HudLayout.Mark()
	HudLayout.Draft(id, { v = 0 })
	Pick(nil)
	if pad and handle then PickNear(handle.Corner + handle.Box / 2) end
end
local function Add(id: string)
	local spec = HudSpec.Widgets[id]
	HudLayout.Mark()
	HudLayout.Draft(id, { v = 1 })
	if spec.Own or not HudLayout.On(id) then
		DrawPanel()
		Changed()
		return
	end
	if spec.Guns then HudLayout.Edit("Gun", picked) end
	Pick(id)
	Focus("Hud")
end

local function Stepped(value: number, by: number, step: number, low: number, high: number): number
	local to = if by > 0 then (value // step + 1) * step else (math.ceil(value / step) - 1) * step
	return math.clamp(to, low, high)
end
local function SizeBy(id: string, by: number)
	local limits = HudSpec.Widgets[id].Size
	HudLayout.Draft(id, { s = Stepped(HudLayout.Get(id).s, by, 5, limits[1], limits[2]) })
end


local function Everything(key: string, value: any)
	for _, id in HudSpec.Order do
		local spec = HudSpec.Widgets[id]
		if not HudSpec.For(id, device) or spec.Own or (key == "o" and not spec.Opacity) or (key == "c" and not spec.Colour) then continue end
		HudLayout.Draft(id, { [key] = if key == "s" then math.clamp(value, spec.Size[1], spec.Size[2]) else value })
	end
end



local lines: { X: { Line }, Y: { Line } } = { X = {}, Y = {} }

local function ReadLines(but: string)
	local across: { Line }, down: { Line } = {}, {}
	local function Box(at: Vector2, size: Vector2)
		table.insert(across, { At = at.X, Parts = { 0, 1 } })
		table.insert(across, { At = at.X + size.X / 2, Parts = { 0.5 } })
		table.insert(across, { At = at.X + size.X, Parts = { 0, 1 } })
		table.insert(down, { At = at.Y, Parts = { 0, 1 } })
		table.insert(down, { At = at.Y + size.Y / 2, Parts = { 0.5 } })
		table.insert(down, { At = at.Y + size.Y, Parts = { 0, 1 } })
	end
	Box(HudLayout.Area())
	for id, handle in handles do
		if id ~= but and handle.At and handle.Live and not HudSpec.Widgets[id].Fixed then Box(handle.At, handle.Size) end
	end
	lines = { X = across, Y = down }
end
local function Snapped(at: number, long: number, to: { Line }): (number, number?)
	local best, near, line = at, (if touch then 8 else 6) + 0.01, nil :: number?
	for _, each in to do
		for _, part in each.Parts do
			local off = math.abs(at + long * part - each.At)
			if off < near then best, near, line = each.At - long * part, off, each.At end
		end
	end
	return best, line
end
local function HideGuides()
	guides.X.Visible, guides.Y.Visible = false, false
end

local function Clamped(corner: Vector2, box: Vector2): Vector2
	local at, size = HudLayout.Area()
	return corner:Min(at + size - box):Max(at)
end

local function MoveTo(id: string, free: Vector2, box: Vector2)
	local at, size = HudLayout.Area()
	free = Clamped(free, box)
	local x, lineX = Snapped(free.X, box.X, lines.X)
	local y, lineY = Snapped(free.Y, box.Y, lines.Y)
	HudLayout.Drop(id, Vector2.new(x, y))
	guides.X.Visible, guides.Y.Visible = lineX ~= nil, lineY ~= nil
	if lineX then Set(guides.X, Vector2.new(lineX, at.Y), Vector2.new(1, size.Y)) end
	if lineY then Set(guides.Y, Vector2.new(at.X, lineY), Vector2.new(size.X, 1)) end
end

local function StopRepeat() presses += 1 end
local function Repeat(fn: () -> ())
	StopRepeat()
	local mine = presses
	fn()
	task.wait(HOLD)
	while open and presses == mine do
		fn()
		task.wait(AGAIN)
	end
end



local function Flat(position: Vector3): Vector2 return Vector2.new(position.X, position.Y) end
local function IsPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function OnGrip(point: Vector2): boolean
	if not (picked and grip.Visible) then return false end
	local reach = if touch then 22 else 10
	local handle = handles[picked]
	local out = GripSide(handle) * 2 - Vector2.one
	local middle = grip.AbsolutePosition + grip.AbsoluteSize / 2 + out * reach / 2
	return Within(point, middle - Vector2.new(reach, reach), Vector2.new(reach, reach) * 2)
end

local function Settled()
	HideGuides()
	Changed()
end
local function EndDrag(tapped: boolean)
	local held = drag
	if not held then return end
	drag = nil
	DragCursor.Grab(ACTION, false)
	if held.Kind ~= "Press" then
		Settled()
	elseif tapped and not held.Side then

		local at = if picked then table.find(held.Under, picked) else nil
		Pick(held.Under[if at then at % #held.Under + 1 else 1])
	end
end
local function StartDrag(held: Drag, kind: string)
	held.Kind = kind
	if held.Id ~= picked then
		Pick(held.Id)
		local at, box = HudLayout.Rect(held.Id)
		held.Corner, held.Box = at or held.Corner, box or held.Box
	end
	HudLayout.Mark()
	ReadLines(held.Id)
	DragCursor.Grab(ACTION, true)
	Arrange()
end

local function Press(input: InputObject)
	if not open or not IsPress(input) then return end
	local point = Flat(input.Position)
	if Over(bar, point) or Over(panel, point) then return end
	local finger = input.UserInputType == Enum.UserInputType.Touch
	local held = drag
	if held then
		if finger and held.Touch and not held.Second and not HudSpec.Widgets[held.Id].Fixed then

			held.Second, held.Other = input, point
			held.Spread, held.Size = math.max((point - held.Now).Magnitude, 20), HudLayout.Get(held.Id).s
			if held.Kind == "Press" then StartDrag(held, "Size") end
			return
		elseif finger then return end
		EndDrag(false)
	end
	local under, sizing = Under(point), OnGrip(point)
	local id = if picked and (sizing or table.find(under, picked)) then picked else under[1]
	if not id then
		if picked or page then Pick(nil) end
		return
	end
	local at, box = HudLayout.Rect(id)
	drag = {
		Id = id, Touch = if finger then input else nil, Kind = "Press", From = point, Now = point, Corner = at or point, Box = box or Vector2.one,
		Size = HudLayout.Get(id).s, Under = under, Side = if sizing then GripSide(handles[id]) else nil, Second = nil, Other = point, Spread = 1,
	}
end

local function DragMoved(input: InputObject)
	local held = drag
	if not held then return end
	local point = Flat(input.Position)
	if held.Second and input == held.Second then held.Other = point
	elseif if held.Touch then input == held.Touch else input.UserInputType == Enum.UserInputType.MouseMovement then held.Now = point
	else return end
	local spec = HudSpec.Widgets[held.Id]
	if held.Kind == "Press" then
		if (held.Now - held.From).Magnitude < (if held.Touch then 8 else 4) or spec.Fixed then return end
		StartDrag(held, if held.Side then "Size" else "Move")
	end
	if held.Second or held.Kind == "Size" then
		local times = 1
		if held.Second then
			times = (held.Other - held.Now).Magnitude / held.Spread
		elseif held.Side then
			local long = held.Box * (held.Side * 2 - Vector2.one)
			times = 1 + (held.Now - held.From):Dot(long) / math.max(long:Dot(long), 1)
		end
		local s = math.round(held.Size * times)
		if math.abs(s - 100) < 3 then s = 100 end
		HudLayout.Draft(held.Id, { s = math.clamp(s, spec.Size[1], spec.Size[2]) })
	else
		MoveTo(held.Id, held.Corner + held.Now - held.From, held.Box)

		local _, box = HudLayout.Rect(held.Id)
		if box and box ~= held.Box then
			held.Corner, held.Box = held.From - (held.From - held.Corner) * box / held.Box, box
			MoveTo(held.Id, held.Corner + held.Now - held.From, box)
		end
	end
end
local function DragEnded(input: InputObject)
	local held = drag
	if not held then return end
	if held.Second and (input == held.Second or input == held.Touch) then

		if input == held.Touch then held.Touch, held.Now = held.Second, held.Other end
		held.Second = nil
		local at, box = HudLayout.Rect(held.Id)
		held.From, held.Corner, held.Box = held.Now, at or held.Corner, box or held.Box
		held.Kind = "Move"
		held.Size = HudLayout.Get(held.Id).s
	elseif if held.Touch then input == held.Touch else input.UserInputType == Enum.UserInputType.MouseButton1 then
		EndDrag(input.UserInputState ~= Enum.UserInputState.Cancel)
	end
end



local function DrawChips()
	for _, chip in chips:GetChildren() do
		if chip:IsA("TextLabel") then chip:Destroy() end
	end
	if not pad then return end
	local words = if lifted then { "A  Drop", "LB RB  Size", "B  Back" } elseif focus ~= "Hud" then { "B  Back" }
		else { "A  Move", "X  Options", "Y  Menu", "B  Done" }
	for i, word in words do
		Make("TextLabel", { Text = word, FontFace = THEME.Bold, TextSize = 13, TextColor3 = WHITE, BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.3, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = i, Parent = chips }, {
			Make("UICorner", { CornerRadius = UDim.new(0, 4) }), Make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
	end
end



function Focus(to: string)
	if not pad then return end
	focus = to
	bar.Interactable, panel.Interactable = to == "Bar", to == "Panel"
	bar.SelectionGroup, panel.SelectionGroup = to == "Bar", to == "Panel"
	if to == "Hud" then GuiService.SelectedObject = nil end
	DrawChips()
	Arrange()
end
local function Unfocus()
	if focus == "Hud" then return end
	if page ~= "Widget" then
		page = if picked then "Widget" else nil
		DrawPanel()
	end
	Focus("Hud")
end

local function PutDown()
	local held = lifted
	if not held then return end
	lifted = nil
	StopRepeat()
	if liftLink then liftLink:Disconnect() end
	liftLink = nil
	DrawChips()
	Settled()
end
local function Lift()
	local id = picked
	if not id or not handles[id] or HudSpec.Widgets[id].Fixed then return end
	HudLayout.Mark()
	ReadLines(id)
	local held = { Id = id, Own = HudLayout.Get(id), Free = nil :: Vector2? }
	lifted = held
	liftLink = RunService.RenderStepped:Connect(function(dt: number)
		local push = PadSlider.Stick(Enum.KeyCode.Thumbstick1)
		if push == Vector2.zero then
			held.Free = nil
			return
		end
		local at, box = HudLayout.Rect(id)
		if not (at and box) then return end
		local speed = STICK_SLOW + (STICK_FAST - STICK_SLOW) * math.min(push.Magnitude, 1) ^ 2
		local free = Clamped((held.Free or at) + Vector2.new(push.X, -push.Y) * speed * dt, box)
		held.Free = free
		MoveTo(id, free, box)
	end)
	DrawChips()
	Arrange()
end
local function PutBack()
	local held = lifted
	if not held then return end
	local own = held.Own
	HudLayout.Draft(held.Id, { a = own.a or false, x = own.x or false, y = own.y or false, s = own.s })
	PutDown()
end


local function Step(way: Vector2)
	local at, size = HudLayout.Area()
	local handle = picked and handles[picked]
	local from = if handle then handle.Corner + handle.Box / 2 else at + size / 2
	local best: string?, least = nil, math.huge
	for id, other in handles do
		if id == picked or not other.At then continue end
		local off = other.Corner + other.Box / 2 - from
		local along = off:Dot(way)
		if along < 2 then continue end
		local far = along + 2 * (off - way * along).Magnitude
		if far < least then best, least = id, far end
	end
	if best then Pick(best) elseif not picked then PickNear(from) end
end



local WAYS: { [Enum.KeyCode]: Vector2 } = {
	[Enum.KeyCode.Up] = Vector2.new(0, -1), [Enum.KeyCode.Down] = Vector2.new(0, 1), [Enum.KeyCode.Left] = Vector2.new(-1, 0), [Enum.KeyCode.Right] = Vector2.new(1, 0),
	[Enum.KeyCode.DPadUp] = Vector2.new(0, -1), [Enum.KeyCode.DPadDown] = Vector2.new(0, 1), [Enum.KeyCode.DPadLeft] = Vector2.new(-1, 0), [Enum.KeyCode.DPadRight] = Vector2.new(1, 0),
}
local SIZES: { [Enum.KeyCode]: number } = { [Enum.KeyCode.Minus] = -1, [Enum.KeyCode.Equals] = 1, [Enum.KeyCode.KeypadMinus] = -1, [Enum.KeyCode.KeypadPlus] = 1,
	[Enum.KeyCode.ButtonL1] = -1, [Enum.KeyCode.ButtonR1] = 1 }
local MENU_KEYS: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Return] = true, [Enum.KeyCode.Tab] = true, [Enum.KeyCode.ButtonA] = true }
for key in WAYS do MENU_KEYS[key] = true end

local ALL_KEYS: { Enum.KeyCode } = { Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1,
	Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3, Enum.KeyCode.ButtonSelect, Enum.KeyCode.Thumbstick1,
	Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight }
local TAKEN: { [string]: boolean } = {}
for _, code in Enum.KeyCode:GetEnumItems() do
	if PlayerSettings.IsKey(code.Name) and code ~= Enum.KeyCode.Escape then
		table.insert(ALL_KEYS, code)
		TAKEN[code.Name] = true
	end
end

local heldKey: Enum.KeyCode? = nil
local backAt = 0
local function PadKey(key: Enum.KeyCode)
	if lifted then
		if key == Enum.KeyCode.ButtonA then PutDown() elseif key == Enum.KeyCode.ButtonB then PutBack() end
	elseif key == Enum.KeyCode.ButtonB then
		if focus ~= "Hud" then
			backAt = os.clock()
			Unfocus()
		elseif os.clock() - backAt > 0.2 then Close() end
	elseif key == Enum.KeyCode.ButtonY then
		if focus == "Bar" then Unfocus() else Focus("Bar") end
	elseif key == Enum.KeyCode.ButtonX then
		if focus == "Panel" then Unfocus()
		elseif picked then
			page = "Widget"
			DrawPanel()
			Focus("Panel")
		end
	elseif key == Enum.KeyCode.ButtonA and focus == "Hud" then Lift() end
end


local function OnKey(_: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult?
	if UserInputService:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	local key, selected = input.KeyCode, GuiService.SelectedObject
	if MENU_KEYS[key] and selected and (selected:IsDescendantOf(bar) or selected:IsDescendantOf(panel)) then return Enum.ContextActionResult.Pass end
	if state ~= Enum.UserInputState.Begin then
		if key == heldKey then
			heldKey = nil
			StopRepeat()
			if not lifted then Changed() end
		end
		return Enum.ContextActionResult.Sink
	end
	if drag then return Enum.ContextActionResult.Sink end
	local way, sizes = WAYS[key], SIZES[key]
	if pad and way and not lifted then
		if focus == "Hud" then Step(way) end
	elseif (way or sizes) and picked and (not pad or lifted) then
		local id = picked
		if not lifted then HudLayout.Mark() end
		heldKey = key
		task.spawn(Repeat, function()
			if picked ~= id then return end
			local fast = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
			if sizes then SizeBy(id, sizes) else HudLayout.Nudge(id, way * (if fast then 10 else 1)) end
		end)
	elseif key == Enum.KeyCode.Delete then Remove()
	elseif key == Enum.KeyCode.Z then Undo()
	elseif key == Enum.KeyCode.Backspace then Close()
	elseif pad then PadKey(key) end
	return Enum.ContextActionResult.Sink
end



local function Button(text: string, props: { [string]: any }): TextButton
	return UIStyle.TextButton(text, props, true)
end

local function Fits(object: any, most: number)
	object.TextScaled = true
	Make("UITextSizeConstraint", { MinTextSize = 9, MaxTextSize = most, Parent = object })
end
local function Fresh(fn: () -> ())
	table.insert(fresh, fn)
	fn()
end
local function Line(order: number, tall: number?): Frame
	return Make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(LIST, tall or if touch then 46 else ROW), LayoutOrder = order, Parent = list })
end


local function Held(button: TextButton, step: () -> ())
	local holding: InputObject?, stepped = nil, false
	button.InputBegan:Connect(function(input)
		if not IsPress(input) or input.UserInputState ~= Enum.UserInputState.Begin then return end
		local from = list.CanvasPosition
		holding, stepped = input, false
		task.delay(HOLD, function()
			while open and holding == input and button.Parent and list.CanvasPosition == from do
				if not stepped then HudLayout.Mark() end
				stepped = true
				step()
				task.wait(AGAIN)
			end
		end)
	end)
	local function LetGo()
		if not holding then return end
		holding = nil
		if stepped and open then Changed() end
	end
	button.InputEnded:Connect(function(input) if IsPress(input) then LetGo() end end)
	button.MouseLeave:Connect(LetGo)
	button.Activated:Connect(function()
		if not stepped then
			HudLayout.Mark()
			step()
		end
		stepped = false
		Changed()
	end)
end


local function Stepper(order: number, name: string, less: string, more: string, show: () -> string, step: (number) -> (), press: boolean)
	local line, y = Line(order), if touch then 1 else 2
	local face = if touch then Vector2.new(44, 44) else Vector2.new(40, 36)
	UIStyle.Label(name, 15, { Size = UDim2.new(1, -2 * face.X - 60, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = line })
	local down = Button(less, { Position = UDim2.fromOffset(LIST - 2 * face.X - 58, y), Size = UDim2.fromOffset(face.X, face.Y), Selectable = false, Parent = line })
	local up = Button(more, { Position = UDim2.fromOffset(LIST - face.X, y), Size = UDim2.fromOffset(face.X, face.Y), Selectable = false, Parent = line })
	local value = Make("TextButton", { Text = "", FontFace = THEME.Bold, TextColor3 = WHITE, BackgroundTransparency = 1, AutoButtonColor = false,
		Position = UDim2.fromOffset(LIST - face.X - 58, y), Size = UDim2.fromOffset(58, face.Y), Selectable = pad, Parent = line })
	UIStyle.Outline(value)
	Fits(value, 15)
	Held(down, function() step(-1) end)
	Held(up, function() step(1) end)
	if press then
		value.Activated:Connect(function()
			HudLayout.Mark()
			step(1)
			Changed()
		end)
	end
	if pad then
		local moving = false
		PadSlider.Watch(value, function(by: number)
			if not moving then HudLayout.Mark() end
			moving = true
			step(by)
		end, function()
			moving = false
			if open then Changed() end
		end)
	end
	Fresh(function() value.Text = show() end)
end
local function Choice(order: number, name: string, values: { string }, get: () -> number, set: (number) -> ())
	Stepper(order, name, "<", ">", function() return values[get() + 1] or "" end, function(by) set((get() + by) % #values) end, true)
end


local function Colours(order: number, get: () -> string?, set: (string?) -> ())
	local line = Line(order, if touch then 160 else 150)
	UIStyle.Label("Colour", 15, { Size = UDim2.new(1, 0, 0, 22), Parent = line })
	local rings: { [string]: UIStroke } = {}
	local function Cell(i: number, button: TextButton, hex: string)
		button.Position, button.Size, button.Parent = UDim2.fromOffset((i % 5) * 45, 24 + (i // 5) * 44), UDim2.fromOffset(40, 40), line
		rings[hex] = Make("UIStroke", { Color = GOLD, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button })
		button.Activated:Connect(function()
			HudLayout.Mark()
			set(if hex == "" then nil else hex)
			Changed()
		end)
	end
	local auto = Button("Auto", {})
	Fits(auto, 13)
	Cell(0, auto, "")
	for i, hex in HudSpec.Swatches do
		local swatch = Make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromHex(hex) }, { Make("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		swatch:SetAttribute("KeepColour", true)
		Cell(i, swatch, hex)
	end
	local box = Make("TextBox", { PlaceholderText = "Hex", Text = "", ClearTextOnFocus = false, FontFace = THEME.Font, TextSize = 14, TextColor3 = WHITE,
		Position = UDim2.fromOffset(0, 112), Size = UDim2.fromOffset(LIST - 2, if touch then 44 else 34), Parent = line })
	UIStyle.Dress(box, THEME.Small)
	box.FocusLost:Connect(function()
		local hex = (box.Text:gsub("#", "")):match("^%s*(%x%x%x%x%x%x)%s*$")
		if open and hex and hex:upper() ~= get() then
			HudLayout.Mark()
			set(hex:upper())
			Changed()
		end
		box.Text = get() or ""
	end)
	Fresh(function()
		local now = get()
		for hex, ring in rings do ring.Enabled = hex == now end
		if not box:IsFocused() then box.Text = now or "" end
	end)
end

local function Percent(value: number?): string return if value then `{value}%` else "" end


local function Common(key: string): any
	local value: any = nil
	for id, handle in handles do
		local spec = HudSpec.Widgets[id]
		if (key == "o" and not spec.Opacity) or (key == "c" and not spec.Colour) then continue end
		local own = HudLayout.Get(id)[key] or ""
		if value ~= nil and value ~= own then return nil end
		value = own
	end
	return value
end

local function WidgetPage(id: string)
	local spec = HudSpec.Widgets[id]
	if spec.Size[1] < spec.Size[2] then
		Stepper(1, "Size", "-", "+", function() return Percent(HudLayout.Get(id).s) end, function(by) SizeBy(id, by) end, false)
	end
	if spec.Opacity then
		Stepper(2, "Opacity", "-", "+", function() return Percent(HudLayout.Get(id).o) end,
			function(by) HudLayout.Draft(id, { o = Stepped(HudLayout.Get(id).o, by, 10, 20, 100) }) end, false)
	end
	if spec.Styles then
		Choice(3, "Style", spec.Styles, function() return HudLayout.Get(id).k - 1 end, function(to) HudLayout.Draft(id, { k = to + 1 }) end)
	end
	if spec.Colour then
		Colours(4, function() return HudLayout.Get(id).c or "" end, function(hex) HudLayout.Draft(id, { c = hex or false }) end)
	end
	for i, option in spec.Options or {} do
		Choice(4 + i, option.Name, option.Values, function() return HudLayout.Get(id)[option.Key] end, function(to) HudLayout.Draft(id, { [option.Key] = to }) end)
	end
	local line, locked = Line(30, if touch then 52 else 48), HudSpec.Locked(id, device)
	local tall = if touch then 44 else 40
	local wide = if locked then LIST - 2 else (LIST - 8) // 2
	Button("Reset", { Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(wide, tall), Parent = line }).Activated:Connect(function()
		HudLayout.Reset(id)
		if not HudLayout.On(id) then HudLayout.Draft(id, { v = 1 }) end
		Changed()
	end)
	if not locked then
		Button("Remove", { Position = UDim2.fromOffset(wide + 6, 6), Size = UDim2.fromOffset(wide, tall), Parent = line }).Activated:Connect(function()
			Remove()
			Focus("Hud")
		end)
	end
	stopWatch = HudLayout.Watch(id, function()
		for _, write in fresh do write() end
	end)
end

local function AllPage()
	every = { size = Common("s"), o = Common("o"), c = Common("c") }
	local function Write(key: string, value: any)
		Everything(key, value)
		for _, write in fresh do write() end
	end
	Stepper(1, "Size", "-", "+", function() return Percent(every.size) end, function(by)
		every.size = Stepped(every.size or 100, by, 5, 60, 200)
		Write("s", every.size)
	end, false)
	Stepper(2, "Opacity", "-", "+", function() return Percent(every.o) end, function(by)
		every.o = Stepped(every.o or 100, by, 10, 20, 100)
		Write("o", every.o)
	end, false)
	Colours(3, function() return every.c end, function(hex)
		every.c = hex or ""
		Write("c", hex or false)
	end)
end

local function Names(names: { { Text: string, Run: () -> (), Off: boolean? } })
	for i, each in names do
		local line = Line(i)
		local button = Button(each.Text, { Position = UDim2.fromOffset(0, 1), Size = UDim2.fromOffset(LIST - 2, if touch then 44 else 38), Parent = line })
		if each.Off then
			button.TextTransparency, button.Active, button.AutoButtonColor, button.Selectable = 0.6, false, false, false
		else
			button.Activated:Connect(function() each.Run() end)
		end
	end
end
local function AddPage()
	local gone, shortcuts, extras, count = {}, {}, {}, 0
	for _, id in HudSpec.Order do
		local spec = HudSpec.Widgets[id]
		if not HudSpec.For(id, device) then continue end
		if HudLayout.On(id) then
			if spec.Action then count += 1 end
			continue
		end
		if spec.Action and not HudActions.Has(spec.Action) then continue end
		table.insert(if spec.Action then shortcuts elseif spec.Extra then extras else gone, id)
	end
	local names = {}
	for _, ids in { gone, shortcuts, extras } do
		for _, id in ids do
			table.insert(names, { Text = HudSpec.Widgets[id].Name, Run = function() Add(id) end,
				Off = HudSpec.Widgets[id].Action ~= nil and count >= HudSpec.GO_LIMIT })
		end
	end
	Names(names)
end
local function PresetsPage()
	local names = {}
	for _, name in PRESETS do
		if name == "Left hand" and device == "Pc" then continue end
		table.insert(names, { Text = name, Run = function()
			if name == "Left hand" then
				HudLayout.Mark()
				HudLayout.Draft("Stick", { h = 1 - HudLayout.Get("Stick").h })
			else
				HudLayout.Load(HudSpec.Preset(name, device, {}))
			end
			Changed()
		end })
	end
	Names(names)
end

function DrawPanel()
	if stopWatch then stopWatch() end
	stopWatch = nil
	table.clear(fresh)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	list.CanvasPosition = Vector2.zero
	if not page then return end
	title.Text = if page == "Widget" and picked then HudSpec.Widgets[picked].Name else page
	if page == "Widget" and picked then WidgetPage(picked)
	elseif page == "All" then AllPage()
	elseif page == "Add" then AddPage()
	elseif page == "Presets" then PresetsPage() end
	local tall = 0
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then tall += child.Size.Y.Offset end
	end
	list.CanvasSize = UDim2.fromOffset(0, tall)
end


function Arrange()
	local at, size = HudLayout.Area()
	local quiet = not Busy()
	panel.Visible = quiet and page ~= nil and (not pad or focus == "Panel")
	bar.Visible = quiet
	local left, right = at.X + EDGE, at.X + size.X - EDGE
	local times = TvSize.Window()
	local across = PANEL * times
	if panel.Visible then
		local handle = page == "Widget" and picked and handles[picked]
		local onLeft = handle and handle.Corner.X + handle.Box.X / 2 > at.X + size.X / 2
		local x = if onLeft then left else right - across
		local top = Top(x, across)
		local tall = math.min((HEAD + list.CanvasSize.Y.Offset + EDGE) * times, at.Y + size.Y - EDGE - top);
		(panel:FindFirstChildOfClass("UIScale") :: UIScale).Scale = times
		panel.Size = UDim2.fromOffset(PANEL, tall / times)
		Set(panel, Vector2.new(x, math.max(top, at.Y + (size.Y - tall) / 2)))
		if onLeft then left += across + EDGE else right -= across + EDGE end
	end
	local scale = math.min(times, (right - left) / BAR_WIDE);
	(bar:FindFirstChildOfClass("UIScale") :: UIScale).Scale = scale
	local box = Vector2.new(BAR_WIDE, BAR_TALL) * scale

	local best, least = 0, math.huge
	for _, off in { 0, -56, 56, -112, 112 } do
		local corner, covered = Vector2.new((left + right - box.X) / 2, at.Y + (size.Y - box.Y) / 2 + off), 0
		for _, handle in handles do
			if handle.At and handle.Box.Y < 2 * BAR_TALL and Within(handle.Corner + handle.Box / 2, corner, box) then
				covered += if handle.Live then 3 else 1
			end
		end
		if covered < least then best, least = off, covered end
	end
	Set(bar, Vector2.new((left + right - box.X) / 2, at.Y + (size.Y - box.Y) / 2 + best))
	Set(chips, Vector2.new(at.X + EDGE, at.Y + size.Y - EDGE))
	modeButton.Text = HudLayout.Editing() or "Hands"
	undoButton.TextTransparency = if HudLayout.CanUndo() then 0 else 0.6
	DressPicked()
end



local function Build()
	local playerGui = player:WaitForChild("PlayerGui")
	local under = Make("ScreenGui", { Name = "HudEditorBack", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = -1, Parent = playerGui })
	back = Make("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 0.65, BorderSizePixel = 0, Visible = false, Parent = under })
	local gui = Make("ScreenGui", { Name = "HudEditor", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 45,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })

	root = Make("TextButton", { Name = "Root", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false, Modal = true, Visible = false,
		Size = UDim2.fromScale(1, 1), Parent = gui })
	root:SetAttribute("Window", false)
	root:SetAttribute("Solid", true)
	layer = Make("Frame", { Name = "Handles", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root })
	layer:SetAttribute("KeepColour", "Hud")
	guides = { X = Make("Frame", { BackgroundColor3 = GOLD, BorderSizePixel = 0, Visible = false, Parent = layer }),
		Y = Make("Frame", { BackgroundColor3 = GOLD, BorderSizePixel = 0, Visible = false, Parent = layer }) }
	nameTag = UIStyle.Label("", 14, { Name = "Picked", FontFace = THEME.Bold, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(120, 18),
		ZIndex = 3, Visible = false, Parent = layer })
	grip = Make("Frame", { Name = "Grip", BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = layer }, {
		Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	DragCursor.Watch(grip)


	local over = Make("ScreenGui", { Name = "HudEditorFront", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 47,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })
	front = Make("Frame", { Name = "Front", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = over })
	front:SetAttribute("Window", false)
	front:SetAttribute("Solid", true)
	bar = Make("Frame", { Name = "Bar", Active = true, Size = UDim2.fromOffset(BAR_WIDE, BAR_TALL), Parent = front }, { Make("UIScale", {}) })
	UIStyle.Dress(bar, THEME.Panel)
	local x = 4
	local function Item(text: string, wide: number, run: () -> ()): TextButton
		local button = Button(text, { Name = text, Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(wide, 44), Parent = bar })
		Fits(button, 15)
		button.Activated:Connect(function() run() end)
		x += wide + 4
		return button
	end
	local function Page(name: string)
		return function()
			Turn(if page == name then (if picked then "Widget" else nil) else name)
			if page == name then Focus("Panel") end
		end
	end
	modeButton = Item("Hands", 60, function() SetMode(if HudLayout.Editing() == "Gun" then "Hands" else "Gun") end)
	Item("All", 44, Page("All"))
	Item("Add", 48, Page("Add"))
	Item("Presets", 76, Page("Presets"))
	undoButton = Item("Undo", 56, Undo)
	Item("Done", 58, function() Close() end)

	panel = Make("Frame", { Name = "Panel", Active = true, Size = UDim2.fromOffset(PANEL, 200), Visible = false, Parent = front }, { Make("UIScale", {}) })
	UIStyle.Dress(panel, THEME.Panel)
	title = UIStyle.Label("", 17, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -60, 0, HEAD), TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
	local shut = Button("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(44, 44), Parent = panel })
	shut.Activated:Connect(function()
		if pad then Unfocus() elseif page == "Widget" or not picked then Pick(nil) else Turn("Widget") end
	end)
	list = Make("ScrollingFrame", { Name = "Rows", BackgroundTransparency = 1, BorderSizePixel = 0, Selectable = false, Position = UDim2.fromOffset(10, HEAD),
		Size = UDim2.new(1, -14, 1, -HEAD - 4), ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel }, {
		Make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	chips = Make("Frame", { Name = "Chips", BackgroundTransparency = 1, AnchorPoint = Vector2.yAxis, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromOffset(100, 0), Parent = root }, {
		Make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	TvSize.Grow(chips, TvSize.Hud)

	PadMenu(bar, "SelectionGroup", Unfocus)
	PadMenu(panel, "SelectionGroup", Unfocus)
	root.InputBegan:Connect(Press)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function() if not gui.Enabled then Close() end end)
	MenuPrompts(root, "Visible", true)
	KeyMenu.OnHit(root, function() Close() end)
	MenuLook.Watch(front)
end

local function CanOpen(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") or workspace:GetAttribute("HudLayoutOff") then return false end
	for _, name in BUSY do
		if player:GetAttribute(name) then return false end
	end
	return true
end
local function OnPad(): boolean return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad end


local function WatchPlayer()
	local character = player.Character :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local health = humanoid.Health
	table.insert(links, humanoid.HealthChanged:Connect(function(now: number)
		if now < health then Close() end
		health = now
	end))
	table.insert(links, humanoid.Seated:Connect(function(active: boolean) if active then Close() end end))
	table.insert(links, player.CharacterRemoving:Connect(function() Close() end))
	table.insert(links, character:GetAttributeChangedSignal("Downed"):Connect(function() Close() end))
	for _, name in BUSY do
		table.insert(links, player:GetAttributeChangedSignal(name):Connect(function() if player:GetAttribute(name) then Close() end end))
	end
	table.insert(links, HudLayout.EditChanged:Connect(function() if HudLayout.Device() ~= device then Close() end end))
	table.insert(links, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if OnPad() ~= pad or HudLayout.Device() ~= device then Close() end
	end))
	table.insert(links, workspace:GetAttributeChangedSignal("HudLayoutOff"):Connect(function() Close() end))
end

function HudEditor.Open()
	if open or not CanOpen() then return end
	if not root then Build() end
	if not (root.Parent :: ScreenGui).Enabled then return end
	open, touch, pad, device = true, UIStyle.Touch(), OnPad(), HudLayout.Device()
	picked, page, focus, every = nil, nil, "Hud", {}
	local guns = GunContext()
	local mode = if guns and guns.Enabled then "Gun" else "Hands"

	gunHeld = if mode == "Gun" then InHand() else nil
	if guns then guns.Enabled = false end
	player:SetAttribute("HudEditing", true)
	local face = if touch then 24 else 14
	grip.Size = UDim2.fromOffset(face, face)
	bar.Interactable, panel.Interactable = not pad, not pad
	root.Visible, back.Visible, front.Visible = true, true, true
	HudLayout.Edit(mode, nil)
	ContextActionService:BindActionAtPriority(ACTION, OnKey, false, Enum.ContextActionPriority.High.Value + 20, table.unpack(ALL_KEYS))
	WatchPlayer()
	table.insert(links, HudLayout.Placed:Connect(function(id: string)
		if handles[id] then Follow(handles[id]) end
	end))
	table.insert(links, UserInputService.InputChanged:Connect(DragMoved))
	table.insert(links, UserInputService.InputEnded:Connect(DragEnded))
	table.insert(links, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Changed() end))
	if pad then

		local function Quiet()
			if player:GetAttribute("PadMenu") ~= true then player:SetAttribute("PadMenu", true) end
		end
		table.insert(links, player:GetAttributeChangedSignal("PadMenu"):Connect(Quiet))
		Quiet()
	end
	Changed()
	DrawPanel()
	DrawChips()
	if pad then
		if handles.Toolbar then Pick("Toolbar") else Step(Vector2.xAxis) end
	end

	task.spawn(function()
		task.wait()
		if open then Arrange() end
		while open do


			if not touch then PlayerSettings.Take(TAKEN) end
			Refresh()
			if not Busy() then MarkRed() end
			task.wait(0.2)
		end
	end)
end

function Close()
	if not open then return end
	open = false
	player:SetAttribute("HudEditing", nil)
	local typing = UserInputService:GetFocusedTextBox()
	if typing and typing:IsDescendantOf(front) then typing:ReleaseFocus() end
	StopRepeat()
	for _, link in links do link:Disconnect() end
	table.clear(links)
	if liftLink then liftLink:Disconnect() end
	liftLink, lifted, drag, heldKey = nil, nil, nil, nil
	HudLayout.Save()
	HudLayout.Edit(nil)
	ContextActionService:UnbindAction(ACTION)
	picked, page = nil, nil
	DrawPanel()
	for _, handle in handles do handle.Frame:Destroy() end
	table.clear(handles)
	HideGuides()
	DragCursor.Clear(ACTION)
	DragCursor.Clear(grip)
	if pad then
		bar.Interactable, panel.Interactable = false, false
		bar.SelectionGroup, panel.SelectionGroup = false, false
		GuiService.SelectedObject = nil
	end
	root.Visible, back.Visible, front.Visible = false, false, false
	local guns = GunContext()
	if guns and gunHeld and InHand() == gunHeld then guns.Enabled = true end
	gunHeld = nil

	task.delay(0.1, function()
		if open then return end
		if not player:GetAttribute("MenuList") then PlayerSettings.Take({}) end
		if #KeyMenu.Open == 0 and player:GetAttribute("PadMenu") then player:SetAttribute("PadMenu", false) end
	end)
end
HudEditor.Close = Close

return HudEditor
