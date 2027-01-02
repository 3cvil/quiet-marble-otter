











local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local OpenMenus = require(script.Parent:WaitForChild("OpenMenus"))
local TopLayout = require(script.Parent:WaitForChild("TopLayout"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))

local TopStack = {}


TopStack.Order = { Restart = 1, OnShow = 2, Activity = 3, Offer = 4, Announcement = 5, Tutorial = 6, Tip = 6.2, Parcel = 6.5, Message = 7 }

local TOP = 6
local TOOLBAR = 90
local EDGE = 2
local NARROW = { 280, 230, 180, 140 }
local LOOK = 0.15

local entries = {}
local reserved: { [string]: number } = {}
local watched: { [Instance]: boolean } = {}
local stepping: RBXScriptConnection?
local avoid: { () -> { TopLayout.Box } } = {}
local boxes: { TopLayout.Box }, boxesAt = {}, -math.huge


local function ScaleOf(parent: Instance?): number
	local scale = 1
	while parent and parent:IsA("GuiBase2d") do
		local own = parent:FindFirstChildOfClass("UIScale")
		if own then scale *= own.Scale end
		parent = parent.Parent
	end
	return scale
end



local function BoxOf(entry): (Vector2, Vector2)
	if not entry.At then entry.At, entry.Box = entry.Object.AbsolutePosition, entry.Object.AbsoluteSize end
	return entry.At, entry.Box
end


local function MenuBoxes(object: any, view: Vector2, list: { TopLayout.Box }, depth: number)
	if #list >= 40 then return end
	if object:IsA("GuiObject") then
		if not object.Visible then return end
		local at, size = object.AbsolutePosition, object.AbsoluteSize
		local whole = size.X >= view.X * 0.95 and size.Y >= view.Y * 0.85
		local drawn = object.BackgroundTransparency < 0.95 or object:IsA("TextLabel") or object:IsA("ImageLabel") or object:IsA("ViewportFrame")
		if drawn and not whole then
			if size.X > 4 and size.Y > 4 then table.insert(list, { Left = at.X, Top = at.Y, Right = at.X + size.X, Bottom = at.Y + size.Y }) end
			return
		end
	elseif not object:IsA("LayerCollector") or not object.Enabled then
		return
	end
	if depth < 5 then
		for _, child in object:GetChildren() do MenuBoxes(child, view, list, depth + 1) end
	end
end
local function Boxes(): { TopLayout.Box }
	if os.clock() - boxesAt < LOOK then return boxes end
	boxesAt = os.clock()
	boxes = {}
	for menu in OpenMenus do
		if typeof(menu) == "Instance" then MenuBoxes(menu, workspace.CurrentCamera.ViewportSize, boxes, 0) end
	end
	for _, fn in avoid do
		for _, box in fn() do table.insert(boxes, box) end
	end
	return boxes
end


local function Wrap(across: number, tall: number, start: number, top: number, limit: number): boolean
	local least = 0
	for _, entry in entries do
		if entry.Height > 0 and not entry.Wrap then least = math.max(least, entry.Object.AbsoluteSize.X) end
	end
	for _, wide in NARROW do
		if wide < least then return false end
		if not TopLayout.Spot(Boxes(), across, wide, tall * 1.6, start, top, limit) then continue end
		local any = false
		for _, entry in entries do
			if entry.Height > 0 and entry.Wrap and (entry.Wide or math.huge) > wide then
				entry.Wide, any = wide, true
				entry.Wrap(math.floor(wide / TvSize.Hud()))
			end
		end
		if any then return true end
	end
	return false
end

local function Place(dt: number?)
	local inset = GuiService:GetGuiInset().Y
	local start = 0
	for _, bottom in reserved do start = math.max(start, bottom) end
	start += TOP
	local wide, tall = 0, 0
	for _, entry in entries do
		entry.At = nil
		local showing = not entry.Closing and entry.Gui.Enabled and entry.Object.Visible
		entry.Height = if showing then math.ceil(entry.Object.AbsoluteSize.Y) else 0
		if entry.Height > 0 then wide, tall = math.max(wide, entry.Object.AbsoluteSize.X), tall + entry.Height + TOP end
	end
	local view = workspace.CurrentCamera.ViewportSize
	local limit = view.Y - inset - TOOLBAR * (if TvSize.On() then 1.8 else 1)
	local aside, over = 0, false
	if tall > 0 then
		local x, y = TopLayout.Spot(Boxes(), view.X, wide, tall, start, TOP - inset, limit)
		if not x and Wrap(view.X, tall, start, TOP - inset, limit) then x, y = TopLayout.Spot(Boxes(), view.X, NARROW[1], tall, start, TOP - inset, limit) end
		if x and y then aside, start = math.round(x - view.X / 2), y else over = next(OpenMenus) ~= nil end
	end
	for _, entry in entries do
		entry.Away = over and not entry.Boxed and (entry.Order == TopStack.Order.Activity or entry.Order == TopStack.Order.Tip)
		if entry.Away then entry.Height = 0 end
	end
	local out = TopLayout.TooLow(entries, start, limit)
	while out do
		out.Closing, out.Height = true, 0
		out.Drop()
		out = TopLayout.TooLow(entries, start, limit)
	end

	local moving = TopLayout.Step(entries, start, if GuiService.ReducedMotionEnabled then math.huge else dt or 0)
	for i = #entries, 1, -1 do
		local entry = entries[i]
		local frame = entry.Holder or entry.Object
		if entry.Closing and entry.Space == 0 then
			table.remove(entries, i)
			frame:Destroy()
			continue
		end
		local scale = ScaleOf(frame.Parent)
		local y = if entry.Away then -2000 else (entry.Y + if entry.Gui.IgnoreGuiInset then inset else 0) / scale
		if entry.Holder then
			frame.Position = UDim2.fromOffset(aside / scale, y - EDGE)
			frame.Size = UDim2.new(1, 0, 0, if entry.Shown > 0 then entry.Shown / scale + 2 * EDGE else 0)
		else
			frame.Position = UDim2.new(entry.X.Scale, entry.X.Offset + aside / scale, 0, y)
		end
		if not entry.Boxed then
			entry.Object.BackgroundTransparency = if over then 0.15 else 1
			entry.Line.Enabled = over == true
		end
	end

	if moving and not stepping then
		stepping = RunService.RenderStepped:Connect(Place)
	elseif stepping and not moving then
		stepping:Disconnect()
		stepping = nil
	end
end
local function PlaceNow() Place() end


local function Edge(object: Instance)
	if object:IsA("UIStroke") and object.Name == "TextOutline" then object.Thickness, object.Transparency = 1.5, 0.25 end
end

local function Add(entry)
	entry.Order = entry.Order or 0
	entry.Space, entry.Height, entry.Y, entry.Shown = 0, 0, 0, 0
	entry.X = entry.Object.Position.X
	TvSize.Grow(entry.Object, TvSize.Hud)
	if not entry.Boxed then
		entry.Object.BackgroundColor3, entry.Object.BackgroundTransparency = Color3.new(), 1
		entry.Object.BorderSizePixel = 0
		local corner, line = Instance.new("UICorner"), Instance.new("UIStroke")
		corner.CornerRadius = UDim.new(0, 6)
		line.ApplyStrokeMode, line.Color, line.Thickness, line.Transparency, line.Enabled = Enum.ApplyStrokeMode.Border, Color3.new(1, 1, 1), 1.2, 0.5, false
		corner.Parent, line.Parent = entry.Object, entry.Object
		entry.Line = line
		for _, object in entry.Object:GetDescendants() do Edge(object) end
		entry.Object.DescendantAdded:Connect(Edge)
	end
	local at = 1
	while entries[at] and entries[at].Order < entry.Order do at += 1 end
	table.insert(entries, at, entry)
	entry.Object:GetPropertyChangedSignal("AbsoluteSize"):Connect(PlaceNow)
	entry.Object:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() entry.At = nil end)
	entry.Object:GetPropertyChangedSignal("Visible"):Connect(PlaceNow)
	if not watched[entry.Gui] then
		watched[entry.Gui] = true
		entry.Gui:GetPropertyChangedSignal("Enabled"):Connect(PlaceNow)
	end
	Place()
end

function TopStack.Track(object: GuiObject, order: number, boxed: boolean?)
	Add({ Object = object, Gui = object:FindFirstAncestorWhichIsA("ScreenGui"), Order = order, Boxed = boxed })
end

function TopStack.Slot(card: GuiObject, gui: ScreenGui, order: number, drop: (() -> ())?, wrap: ((number) -> ())?): () -> ()

	local holder = Instance.new("Frame")
	holder.Name = "Slot"
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Size = UDim2.fromScale(1, 0)


	local room = Instance.new("Frame")
	room.Name = "Room"
	room.BackgroundTransparency = 1
	room.AnchorPoint, room.Position, room.Size = Vector2.new(0, 1), UDim2.new(0, 0, 1, -EDGE), UDim2.new(1, 0, 0, 1000)
	room.Parent = holder
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.fromScale(0.5, 1)
	card.Parent = room
	holder.Parent = gui
	local entry = { Object = card, Holder = holder, Gui = gui, Order = order, Slide = true, Drop = drop, Wrap = wrap, Closing = false }
	Add(entry)
	return function()
		if entry.Closing then return end
		entry.Closing = true
		Place()
	end
end

function TopStack.Reserve(key: string, bottom: number)
	if (reserved[key] or 0) == bottom then return end
	reserved[key] = if bottom > 0 then bottom else nil
	Place()
end


function TopStack.Under(x: number, y: number, size: number): number
	local half, from = size / 2, y
	for _, entry in entries do
		if entry.Height == 0 then continue end
		local at, box = BoxOf(entry)
		if x > at.X - half and x < at.X + box.X + half and y > at.Y - half and y < at.Y + box.Y + half then y = at.Y + box.Y + half + EDGE end
	end
	return y - from
end

function TopStack.Avoid(fn: () -> { TopLayout.Box })
	table.insert(avoid, fn)
end


function TopStack.Low(left: number, right: number): number
	local low = 0
	for _, entry in entries do
		if entry.Height == 0 then continue end
		local at, box = BoxOf(entry)
		if at.X < right and at.X + box.X > left then low = math.max(low, at.Y + box.Y) end
	end
	return low
end


function TopStack.Fixed(): number
	local low = 0
	for _, bottom in reserved do low = math.max(low, bottom) end
	return low
end

local SHORT = 500

function TopStack.IsShort(): boolean
	return workspace.CurrentCamera.ViewportSize.Y < SHORT
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(PlaceNow)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(PlaceNow)
Players.LocalPlayer:GetAttributeChangedSignal("PromptsCovered"):Connect(function()
	boxesAt = -math.huge
	Place()
end)
task.spawn(function()
	while true do
		task.wait(LOOK)
		for _, entry in entries do
			if entry.Height > 0 then Place() break end
		end
	end
end)

return TopStack
