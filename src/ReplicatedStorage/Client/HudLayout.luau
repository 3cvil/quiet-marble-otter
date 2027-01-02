--!strict




local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HudSpec = require(ReplicatedStorage:WaitForChild("HudSpec"))
local MenuLook = require(script.Parent:WaitForChild("MenuLook"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

type Own = HudSpec.Own
type Layout = HudSpec.Layout
type Links = { RBXScriptConnection }
type Step = { Text: string, Values: { any }, Key: string }
type Entry = {
	Object: GuiObject, Links: Links, ParentLinks: Links,
	Anchor: Vector2, Position: UDim2, Base: number?, Here: boolean?,
	Shown: UDim2?, ShownAnchor: Vector2?, Last: { any }, Warned: boolean?,
}

local player = Players.LocalPlayer
local KEYS = { Pc = "LayoutPc", Phone = "LayoutPhone", Tablet = "LayoutTablet" }
local SMALL = 500
local UNDOS = 30
local NONE: Own = table.freeze({} :: Own)
local ANCHORS: { Vector2 } = {}
for i = 0, 8 do ANCHORS[i + 1] = Vector2.new(i % 3 / 2, i // 3 / 2) end

local TV_SIZES: { [string]: number } = { Scanner = 110 }
local UNDER_MONEY: { [string]: boolean } = { Fps = true, Clock = true, Mask = true, Pay = true, Double = true }

local HudLayout = {}
local placed, editChanged = Instance.new("BindableEvent"), Instance.new("BindableEvent")
HudLayout.Placed = placed.Event
HudLayout.EditChanged = editChanged.Event


local areaGui = Instance.new("ScreenGui")
areaGui.Name, areaGui.ResetOnSpawn, areaGui.ScreenInsets = "HudArea", false, Enum.ScreenInsets.DeviceSafeInsets
local area = Instance.new("Frame")
area.Name, area.Size, area.BackgroundTransparency, area.Parent = "Area", UDim2.fromScale(1, 1), 1, areaGui
areaGui.Parent = player:WaitForChild("PlayerGui")

function HudLayout.Area(): (Vector2, Vector2)
	return area.AbsolutePosition, area.AbsoluteSize
end

function HudLayout.Device(): string
	if not UIStyle.Touch() then return "Pc" end
	local view = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.zero
	return if math.min(view.X, view.Y - GuiService:GetGuiInset().Y) <= SMALL then "Phone" else "Tablet"
end



local device = HudLayout.Device()
local savedText: string = PlayerSettings.Get(KEYS[device])
local saved: Layout = HudSpec.Read(savedText)
local draft: Layout? = nil
local undo: { Step } = {}
local mode: string?, picked: string? = nil, nil
local off = workspace:GetAttribute("HudLayoutOff") == true

local filled: { [string]: Own } = {}
local watchers: { [string]: { [{}]: (Own) -> () } } = {}
local entries: { [string]: Entry } = {}

local bigger: { [string]: { From: Own, Own: Own } } = {}
local function OwnOf(id: string): Own
	local own = if off then NONE else (draft or saved)[id] or NONE
	if own.s or not TvSize.On() then return own end

	local made = bigger[id]
	if not made or made.From ~= own then
		local new, limits = table.clone(own), HudSpec.Widgets[id].Size
		new.s = math.clamp(TV_SIZES[id] or math.round(TvSize.Hud() * 100), limits[1], limits[2])
		made = { From = own, Own = new }
		bigger[id] = made
	end
	return made.Own
end

function HudLayout.Editing(): string? return mode end

function HudLayout.Mirrored(): boolean
	return device ~= "Pc" and OwnOf("Stick").h == 1
end


function HudLayout.Get(id: string): Own
	local own = filled[id]
	if own then return own end
	local spec = HudSpec.Widgets[id]
	own = table.clone(OwnOf(id))
	own.s, own.o, own.k = own.s or 100, own.o or 100, own.k or 1
	if spec.Link then own.v = if PlayerSettings.Get(spec.Link) > 0 then 1 else 0
	else own.v = own.v or if spec.Extra then 0 else 1 end
	for _, option in spec.Options or {} do
		own[option.Key] = if option.Link then PlayerSettings.Get(option.Link)
			else own[option.Key] or (if device ~= "Pc" then option.Touch else nil) or option.Default or 0
	end
	filled[id] = table.freeze(own)
	return own
end

function HudLayout.Size(id: string): number return HudLayout.Get(id).s / 100 end
function HudLayout.Moved(id: string): boolean return OwnOf(id).a ~= nil end

function HudLayout.On(id: string): boolean
	local spec = HudSpec.Widgets[id]
	if not spec or not HudSpec.For(id, device) then return false end
	if spec.Link then return HudLayout.Get(id).v == 1 end
	if HudSpec.Locked(id, device) then return true end
	if spec.Teach and not mode and ((player:GetAttribute("TutorialStep") or 0) :: number) > 0 then return true end
	return HudLayout.Get(id).v == 1
end


function HudLayout.Sample(id: string): boolean
	local spec = HudSpec.Widgets[id]
	if not mode or not HudLayout.On(id) or (spec.Guns and mode ~= "Gun") then return false end
	return not spec.Pick or (picked == id and UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad)
end


function HudLayout.Key(id: string): string
	local own = HudLayout.Get(id)
	local parts = { own.o, own.k, own.c or "" }
	for _, option in HudSpec.Widgets[id].Options or {} do table.insert(parts, own[option.Key]) end
	if own.c then table.insert(parts, tostring((MenuLook.Smoke()))) end
	return table.concat(parts, " ")
end



local function LiftOf(gui: Instance): number
	local lift = gui:FindFirstChild("WindowLift")
	return if lift and lift:IsA("UIPadding") then lift.PaddingBottom.Offset else 0
end
local function TopLeft(parent: GuiBase2d, position: UDim2): Vector2
	local size = parent.AbsoluteSize
	if TvSize.On() then size -= Vector2.new(0, LiftOf(parent)) end
	return parent.AbsolutePosition + Vector2.new(size.X * position.X.Scale + position.X.Offset, size.Y * position.Y.Scale + position.Y.Offset)
end
local function Inside(corner: Vector2, box: Vector2): Vector2
	local at, size = HudLayout.Area()
	return corner:Min(at + size - box):Max(at)
end

local function OwnCorner(own: Own, box: Vector2): Vector2
	local at, size = HudLayout.Area()
	local anchor = ANCHORS[own.a]
	return at + size * anchor + Vector2.new(own.x, own.y) - box * anchor
end


local function Natural(e: Entry): (Vector2, UIScale?)
	local scale = e.Object:FindFirstChildOfClass("UIScale")
	return e.Object.AbsoluteSize / (if scale then math.max(scale.Scale, 0.01) else 1), scale
end


local function Resize(e: Entry, own: Own): Vector2
	if not e.Base then return e.Object.AbsoluteSize end
	local natural, scale = Natural(e)
	local want, slack = e.Base * (own.s or 100) / 100, 0.0001
	local _, room = HudLayout.Area()
	if (own.s or own.a) and room.X > 0 then
		local fits = math.min(room.X / math.max(natural.X, 1), room.Y / math.max(natural.Y, 1))
		if fits < want then want, slack = fits, 0.005 end
	end
	if not scale and math.abs(want - 1) > 0.005 then
		scale = Instance.new("UIScale")
		scale.Name, scale.Parent = "HudScale", e.Object
	end
	if scale and math.abs(scale.Scale - want) > slack then scale.Scale = want end
	return natural * want
end

local function Move(e: Entry, anchor: Vector2, position: UDim2)
	local object = e.Object
	if object.AnchorPoint ~= anchor then object.AnchorPoint = anchor end
	if object.Position ~= position then object.Position = position end
	e.Shown, e.ShownAnchor = object.Position, object.AnchorPoint
end


local function TvShift(id: string, e: Entry, parent: GuiBase2d, box: Vector2): Vector2
	local edge = TvSize.Edge()
	local at, size = HudLayout.Area()
	if UNDER_MONEY[id] then
		local top = parent.AbsolutePosition.Y + e.Position.Y.Offset
		return Vector2.new(-edge, TvSize.Down(top) - top)
	end
	local x, out = (TopLeft(parent, e.Position) - box * e.Anchor).X, edge + 12
	return Vector2.new(math.round(math.max(math.min(x, at.X + size.X - out - box.X), at.X + out) - x), 0)
end

local function PlaceNow(id: string, e: Entry)
	local spec, own = HudSpec.Widgets[id], OwnOf(id)
	if spec.Fixed then
		e.Shown, e.ShownAnchor = e.Object.Position, e.Object.AnchorPoint
		return
	end
	local anchor, position = e.Anchor, e.Position
	if e.Here then
		Resize(e, {} :: any)
		Move(e, anchor, position)
		return
	end
	local box, parent = Resize(e, own), e.Object.Parent
	local at, size = HudLayout.Area()
	local corner: Vector2?
	if box.X > 0 and size.X > 0 and parent and parent:IsA("GuiBase2d") then
		if own.a then
			anchor, corner = ANCHORS[own.a], OwnCorner(own, box)
		elseif spec.Hand and HudLayout.Mirrored() then
			local usual = TopLeft(parent, position) - box * anchor
			corner = Vector2.new(2 * at.X + size.X - usual.X - box.X, usual.Y)
		elseif TvSize.On() then
			local shift = TvShift(id, e, parent, box)
			position += UDim2.fromOffset(shift.X, shift.Y)
		elseif own.s then
			local usual = TopLeft(parent, position) - box * anchor
			if Inside(usual, box) ~= usual then corner = usual end
		end
		if corner then
			corner = Inside(corner, box)


			local inset, bar = GuiService:GetGuiInset().Y, GuiService.TopbarInset
			if spec.Press and corner.Y + inset < bar.Max.Y and (corner.X < bar.Min.X or corner.X + box.X > bar.Max.X) then
				corner = Vector2.new(corner.X, bar.Max.Y - inset + 4)
			end
			local point = corner + box * anchor - parent.AbsolutePosition
			position = UDim2.fromOffset(math.round(point.X), math.round(point.Y))
		end
	end
	Move(e, anchor, position)
end

local function Place(id: string)
	local e = entries[id]
	if not e then return end
	local ok, problem = pcall(PlaceNow, id, e)
	if not ok then
		if not e.Warned then warn(`HudLayout: {id} is in its usual place: {problem}`) end
		e.Warned = true
		Move(e, e.Anchor, e.Position)
	end
	local now = { e.Anchor, e.Position, e.Base or 0, e.Object.AbsolutePosition, e.Object.AbsoluteSize } :: { any }
	for i, value in now do
		if e.Last[i] ~= value then
			e.Last = now
			placed:Fire(id)
			return
		end
	end
end


local dirty: { [string]: boolean }, queued = {}, false
local function Dirty(id: string)
	dirty[id] = true
	if queued then return end
	queued = true
	task.defer(function()
		local list = dirty
		dirty, queued = {}, false
		for each in list do Place(each) end
	end)
end
local function AllDirty()
	for id in entries do Dirty(id) end
end

local function Drop(links: Links)
	for _, link in links do link:Disconnect() end
	table.clear(links)
end

local function Bind(id: string, object: GuiObject): Entry
	local old = entries[id]
	if old then
		Drop(old.Links)
		Drop(old.ParentLinks)
	end
	local e: Entry = { Object = object, Links = {}, ParentLinks = {}, Anchor = object.AnchorPoint, Position = object.Position, Last = {} }
	entries[id] = e
	local function Again() Dirty(id) end
	local function Parent()
		Drop(e.ParentLinks)
		local parent = object.Parent
		if not parent or not parent:IsA("GuiBase2d") then return end
		table.insert(e.ParentLinks, parent:GetPropertyChangedSignal("AbsolutePosition"):Connect(Again))
		table.insert(e.ParentLinks, parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(Again))
		Again()
	end
	table.insert(e.Links, object:GetPropertyChangedSignal("AbsoluteSize"):Connect(Again))
	table.insert(e.Links, object:GetPropertyChangedSignal("AbsolutePosition"):Connect(Again))
	table.insert(e.Links, object:GetPropertyChangedSignal("Parent"):Connect(Parent))
	table.insert(e.Links, object.Destroying:Connect(function()
		if entries[id] ~= e then return end
		entries[id] = nil
		Drop(e.Links)
		Drop(e.ParentLinks)
	end))
	Parent()
	return e
end




function HudLayout.Put(id: string, object: GuiObject, anchor: Vector2, position: UDim2, base: number?, here: boolean?)
	local e = entries[id]
	if not e or e.Object ~= object then e = Bind(id, object)
	elseif e.Anchor == anchor and e.Position == position and e.Base == base and e.Here == here and object.Position == e.Shown and object.AnchorPoint == e.ShownAnchor then return end
	e.Anchor, e.Position, e.Base, e.Here = anchor, position, base, here
	Place(id)
end

function HudLayout.Object(id: string): GuiObject?
	return entries[id] and entries[id].Object
end


function HudLayout.Home(id: string): (Vector2?, number?)
	local e = entries[id]
	local parent = e and e.Object.Parent
	if not e or not parent or not parent:IsA("GuiBase2d") then return nil, nil end
	local box = if e.Base then Natural(e) * e.Base else e.Object.AbsoluteSize / HudLayout.Size(id)
	if box.X <= 0 then return nil, nil end
	local middle = TopLeft(parent, e.Position) - box * e.Anchor + box / 2
	return if TvSize.On() then middle + TvShift(id, e, parent, box) else middle, box.X
end




local function Sign(id: string): string
	local own = HudLayout.Get(id)
	return table.concat({ HudLayout.Key(id), own.s, own.v, own.a or "", own.x or "", own.y or "", tostring(HudLayout.On(id)), tostring(HudLayout.Sample(id)),
		device, tostring(HudLayout.Mirrored()) }, "|")
end

local signs: { [string]: string } = {}
local wasMirrored = HudLayout.Mirrored()

local function Check(only: string?)
	local mirrored = HudLayout.Mirrored()
	local ids = if only and mirrored == wasMirrored then { only } else HudSpec.Order
	wasMirrored = mirrored
	local different = {}
	for _, id in ids do
		filled[id] = nil
		local sign = Sign(id)
		if signs[id] ~= sign then
			signs[id] = sign
			table.insert(different, id)
		end
	end
	for _, id in different do Place(id) end
	for _, id in different do
		for _, fn in table.clone(watchers[id] or {}) do task.spawn(fn, HudLayout.Get(id)) end
	end
end
Check()


function HudLayout.Watch(id: string, fn: (Own) -> ()): () -> ()
	local list, key = watchers[id] or {}, {}
	watchers[id] = list
	list[key] = fn
	task.spawn(fn, HudLayout.Get(id))
	return function() (list :: any)[key] = nil end
end



local BAR_GAP = 4
local function Clearance(gui: ScreenGui, usual: number): number
	usual = math.round(usual * TvSize.Hud()) + math.max(LiftOf(areaGui) - LiftOf(gui), 0)
	local bar, health = OwnOf("Toolbar"), OwnOf("Health")
	if next(bar) == nil and next(health) == nil then return usual end
	local across = HudLayout.On("Toolbar") and HudLayout.Get("Toolbar").d ~= 1
	if across and bar.a then return usual end
	local bottom = areaGui.AbsolutePosition.Y + areaGui.AbsoluteSize.Y - LiftOf(gui)
	local above = usual
	local there: { [string]: boolean } = { Toolbar = across, Health = HudLayout.On("Health") and not health.a }
	for id, usualPlace in there do
		local object = HudLayout.Object(id)
		if usualPlace and object and object.AbsoluteSize.Y > 0 then above = math.max(above, math.ceil(bottom - object.AbsolutePosition.Y) + BAR_GAP) end
	end
	return above
end


function HudLayout.AboveBar(gui: ScreenGui, usual: number, fn: (number) -> ())
	local last: number? = nil
	local function Again()
		local above = Clearance(gui, usual)
		if above == last then return end
		last = above
		fn(above)
	end
	HudLayout.Watch("Toolbar", Again)
	HudLayout.Watch("Health", Again)
	local function WatchLift(pad: Instance)
		if pad.Name ~= "WindowLift" or not pad:IsA("UIPadding") then return end
		pad:GetPropertyChangedSignal("PaddingBottom"):Connect(Again)
		Again()
	end
	areaGui.ChildAdded:Connect(WatchLift)
	for _, child in areaGui:GetChildren() do WatchLift(child) end
	placed.Event:Connect(function(id: string)
		if id == "Toolbar" or id == "Health" then Again() end
	end)
end

local linked: { string } = {}
for _, id in HudSpec.Order do
	local spec = HudSpec.Widgets[id]
	if spec.Link then table.insert(linked, spec.Link) end
	for _, option in spec.Options or {} do
		if option.Link then table.insert(linked, option.Link) end
	end
end
local function LinkedValues(): { any }
	local values = {}
	for i, key in linked do values[i] = PlayerSettings.Get(key) end
	return values
end
local function LinkedNow(): string return table.concat(LinkedValues(), " ") end
local lastLinked = LinkedNow()

local function Copy(layout: Layout): Layout
	return HudSpec.Read(HudSpec.Write(layout))
end
local function Load()
	savedText = PlayerSettings.Get(KEYS[device])
	saved = HudSpec.Read(savedText)
end

PlayerSettings.Changed:Connect(function()
	local links = LinkedNow()
	if PlayerSettings.Get(KEYS[device]) == savedText and links == lastLinked then return end
	lastLinked = links
	Load()
	Check()
end)


local function Screen()
	local now = HudLayout.Device()
	if now == device then return end
	local key, text = KEYS[device], draft and HudSpec.Write(draft)
	device, draft = now, nil
	Load()
	if text then PlayerSettings.Set(key, text) end
	if mode then draft = Copy(saved) end
	table.clear(undo)
	Check()
	if mode then editChanged:Fire() end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	Screen()
	if mode then Check() end
end)
workspace:GetAttributeChangedSignal("ForcePhoneHud"):Connect(Screen)
local viewLink: RBXScriptConnection?
local function Camera()
	if viewLink then viewLink:Disconnect() end
	local camera = workspace.CurrentCamera
	viewLink = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(Screen) else nil
	Screen()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(Camera)
Camera()

area:GetPropertyChangedSignal("AbsoluteSize"):Connect(AllDirty)
area:GetPropertyChangedSignal("AbsolutePosition"):Connect(AllDirty)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(AllDirty)
TvSize.Changed(function()
	table.clear(bigger)
	Check()
	AllDirty()
end)
player:GetAttributeChangedSignal("TutorialStep"):Connect(function() Check() end)
workspace:GetAttributeChangedSignal("HudLayoutOff"):Connect(function()
	off = workspace:GetAttribute("HudLayoutOff") == true
	Check()
end)



function HudLayout.Colour(id: string, usual: Color3): Color3
	local own = HudLayout.Get(id).c
	return if own then Color3.fromHex(own) else usual
end


function HudLayout.Clear(id: string, own: number): number
	local opacity = HudLayout.Get(id).o
	return if opacity == 100 then own else 1 - (1 - own) * opacity / 100
end



function HudLayout.Style(id: string, base: any, watched: boolean?): any
	if not base then return base end
	local own, style = HudLayout.Get(id), table.clone(base)
	style.Stroke = base.Stroke and table.clone(base.Stroke)
	if own.c then
		local smoke, clear, outline = MenuLook.Smoke()
		if watched and smoke then
			style.Color, style.Transparency = smoke, clear
			if style.Stroke then style.Stroke.Transparency = math.min(style.Stroke.Transparency, outline :: number) end
		end
	end
	style.Color, style.Transparency = HudLayout.Colour(id, style.Color), HudLayout.Clear(id, style.Transparency)
	if style.Stroke then style.Stroke.Transparency = HudLayout.Clear(id, style.Stroke.Transparency) end
	return style
end


function HudLayout.Keep(id: string, object: GuiObject)
	local keep = if HudLayout.Get(id).c then "Hud" else nil
	if object:GetAttribute("KeepColour") == keep then return end
	object:SetAttribute("KeepColour", keep)
	MenuLook.Redraw(object)
end


type Faded = { [Instance]: { [string]: { Own: number, Shown: number } } }
type Dressed = { Fades: Faded, Colour: Color3?, Radius: UDim?, Corner: UICorner? }
local dressed: { [Instance]: Dressed } = {}

local function Remember(object: GuiObject): Dressed
	local record = dressed[object]
	if record then return record end
	local new: Dressed = { Fades = {} }
	dressed[object] = new
	object.Destroying:Once(function() dressed[object] = nil end)
	return new
end

local function Transparencies(object: Instance): { string }
	if object:IsA("UIStroke") then return { "Transparency" } end
	if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then return { "BackgroundTransparency", "TextTransparency", "TextStrokeTransparency" } end
	if object:IsA("ImageLabel") or object:IsA("ImageButton") or object:IsA("ViewportFrame") then return { "BackgroundTransparency", "ImageTransparency" } end
	return if object:IsA("GuiObject") then { "BackgroundTransparency" } else {}
end


local function Tint(id: string, root: GuiObject, bare: boolean)
	if not dressed[root] and not bare and HudLayout.Get(id).o == 100 then return end
	local fades, still: Faded = Remember(root).Fades, {}
	local all: { Instance } = root:GetDescendants()
	table.insert(all, root)
	for _, object in all do
		local hide = bare and (object == root or (object.Parent == root and object:IsA("UIStroke") and object.ApplyStrokeMode == Enum.ApplyStrokeMode.Border))
		for _, name in Transparencies(object) do
			local was, now = fades[object] and fades[object][name], MenuLook.Raw(object, name)
			local own = if was and was.Shown == now then was.Own else now
			local want = if hide and name ~= "TextTransparency" and name ~= "TextStrokeTransparency" and name ~= "ImageTransparency" then 1 else HudLayout.Clear(id, own)
			if now ~= want then (object :: any)[name] = want end
			if want ~= own then
				still[object] = still[object] or {}
				still[object][name] = { Own = own, Shown = MenuLook.Raw(object, name) }
			end
		end
	end
	dressed[root].Fades = still
end


function HudLayout.Fade(id: string, root: GuiObject)
	HudLayout.Keep(id, root)
	Tint(id, root, false)
end


function HudLayout.Button(id: string, button: GuiButton)
	local own, shortcut = HudLayout.Get(id), HudSpec.Widgets[id].Action ~= nil
	local record = dressed[button]
	HudLayout.Keep(id, button)
	if own.k ~= 1 or own.c or shortcut then record = Remember(button) end
	if record then
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner and corner ~= record.Corner and not record.Radius then record.Radius = corner.CornerRadius end
		local radius = if own.k == 2 then UDim.new(0, 8) elseif shortcut then UDim.new(1, 0) else record.Radius
		if radius then
			if not corner then
				corner = Instance.new("UICorner")
				record.Corner, (corner :: UICorner).Parent = corner, button
			end
			(corner :: UICorner).CornerRadius = radius
		elseif record.Corner then
			record.Corner:Destroy()
			record.Corner = nil
		end
		if own.c then
			record.Colour = record.Colour or MenuLook.Raw(button, "BackgroundColor3")
			button.BackgroundColor3 = Color3.fromHex(own.c)
		elseif record.Colour then
			button.BackgroundColor3, record.Colour = record.Colour, nil
		end
	end
	Tint(id, button, own.k == 3)
end




function HudLayout.Edit(newMode: string?, newPicked: string?)
	if newMode == mode and newPicked == picked then return end
	if not newMode then draft = nil elseif not mode then draft = Copy(saved) end
	if not newMode or not mode then table.clear(undo) end
	mode, picked = newMode, if newMode then newPicked else nil
	Check()
	editChanged:Fire()
end

local function Drafted(): Layout
	local now = draft or Copy(saved)
	draft = now
	return now
end

local function StepNow(): Step
	local text, values = HudSpec.Write(draft or saved), LinkedValues()
	return { Text = text, Values = values, Key = text .. "|" .. table.concat(values, " ") }
end


function HudLayout.Mark()
	local now, last = StepNow(), undo[#undo]
	if last and last.Key == now.Key then return end
	table.insert(undo, now)
	if #undo > UNDOS then table.remove(undo, 1) end
end
function HudLayout.CanUndo(): boolean
	local now = StepNow().Key
	for _, step in undo do if step.Key ~= now then return true end end
	return false
end
function HudLayout.Undo(): boolean
	local now = StepNow().Key
	while #undo > 0 do
		local step = table.remove(undo) :: Step
		if step.Key == now then continue end
		draft = HudSpec.Read(step.Text)
		for i, key in linked do PlayerSettings.Set(key, step.Values[i]) end
		Check()
		return true
	end
	return false
end


function HudLayout.Draft(id: string, fields: { [string]: any })
	local spec, layout = HudSpec.Widgets[id], Drafted()
	local own: Own = table.clone(layout[id] or NONE)
	for key, value in fields do
		local link = if key == "v" then spec.Link else nil
		for _, option in spec.Options or {} do
			if option.Key == key then link = option.Link end
		end
		if not link then own[key] = if value == false then nil else value
		elseif value == false then PlayerSettings.Set(link, PlayerSettings.Defaults[link])
		elseif key ~= "v" or (value > 0) ~= (PlayerSettings.Get(link) > 0) then PlayerSettings.Set(link, value)
		end
	end
	if spec.Action and own.v == 1 then
		local others = 0
		for other, set in layout do
			if other ~= id and HudSpec.Widgets[other].Action and set.v == 1 then others += 1 end
		end
		if others >= HudSpec.GO_LIMIT then own.v = nil end
	end
	if own.s == 100 and TvSize.On() then own.s = 101 end
	layout[id] = Copy({ [id] = own })[id]
	Check(id)
end

function HudLayout.Load(layout: Layout)
	HudLayout.Mark()
	draft = Copy(layout)
	Check()
end


function HudLayout.Reset(id: string?)
	if not id then HudLayout.Load({}) return end
	HudLayout.Mark()
	Drafted()[id] = nil
	for _, option in HudSpec.Widgets[id].Options or {} do
		if option.Link then PlayerSettings.Set(option.Link, PlayerSettings.Defaults[option.Link]) end
	end
	Check(id)
end

function HudLayout.Save()
	if not draft then return end
	savedText = HudSpec.Clean(HudSpec.Write(draft))
	saved = HudSpec.Read(savedText)
	if not mode then draft = nil end
	PlayerSettings.Set(KEYS[device], savedText)
	Check()
end


function HudLayout.Choose(id: string, key: string, value: number)
	if mode or off or not player:GetAttribute("Settings") then return end
	HudLayout.Draft(id, { [key] = value })
	HudLayout.Save()
end

local function Showing(object: Instance?): boolean
	while object and not object:IsA("LayerCollector") do
		if object:IsA("GuiObject") and not object.Visible then return false end
		object = object.Parent
	end
	return object ~= nil and (object :: LayerCollector).Enabled
end
HudLayout.Showing = Showing


function HudLayout.Rect(id: string): (Vector2?, Vector2?, boolean)
	local e, spec, own = entries[id], HudSpec.Widgets[id], OwnOf(id)
	local object = e and e.Object
	if object and object.AbsoluteSize.X >= 1 and Showing(object) then return object.AbsolutePosition, object.AbsoluteSize, true end
	local box = Vector2.new(spec.Ghost[1], spec.Ghost[2]) * HudLayout.Size(id)
	if own.a then return Inside(OwnCorner(own, box), box), box, false end
	if not object then return nil, nil, false end
	return Inside(object.AbsolutePosition + (object.AbsoluteSize - box) * object.AnchorPoint, box), box, false
end


function HudLayout.Drop(id: string, corner: Vector2)
	local spec = HudSpec.Widgets[id]
	local _, box = HudLayout.Rect(id)
	local at, size = HudLayout.Area()
	if spec.Fixed or spec.Own or size.X <= 0 then return end
	local real = box or Vector2.new(spec.Ghost[1], spec.Ghost[2]) * HudLayout.Size(id)
	corner = Inside(corner, real)
	local third = (corner + real / 2 - at) / size * 3
	local a = math.clamp(third.Y // 1, 0, 2) * 3 + math.clamp(third.X // 1, 0, 2) + 1
	local point = corner + real * ANCHORS[a] - at - size * ANCHORS[a]

	HudLayout.Draft(id, { a = a, x = math.round(point.X - 0.25), y = math.round(point.Y - 0.25) })
end


function HudLayout.Nudge(id: string, by: Vector2)
	local e, at, box, live = entries[id], HudLayout.Rect(id)
	if not (at and box) then return end

	if live and e.Shown and e.ShownAnchor then at = TopLeft(e.Object.Parent :: GuiBase2d, e.Shown) - box * e.ShownAnchor end
	HudLayout.Drop(id, at + by)
end

return HudLayout
