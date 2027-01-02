--!strict










local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ScreenGrade = require(script.Parent:WaitForChild("ScreenGrade"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))


local SHARP = { CarCustoms = true, HomePanel = true, AdminReplay = true }
local SKIP = { Phone = true, WorldMap = false }
local GREY = 0.22
local SEE_THROUGH = 0.3
local OUTLINE = 0.55
local GLASS = Color3.new(0.98, 0.98, 0.98)

type Record = { Raw: { [string]: any }, Shown: { [string]: any }, Links: { RBXScriptConnection },
	Dark: boolean?,
	On: string? }
local records: { [Instance]: Record } = {}
type Menu = { Links: { RBXScriptConnection }, Inside: { [Instance]: boolean }, Box: boolean }
local menus: { [Instance]: Menu } = {}
local CLEAR_WHITE, CLEAR_BLACK = 2, 3
local look = 0
local function Clear(): boolean return look == CLEAR_WHITE or look == CLEAR_BLACK end

local function Smoke(): (Color3, number)
	return if look == CLEAR_WHITE then Color3.new(0.36, 0.36, 0.38) else Color3.new(), 0.3
end

local changed = Instance.new("BindableEvent")
local MenuLook = { Changed = changed.Event }

local function Parts(colour: Color3): (number, number)
	local _, saturation, value = colour:ToHSV()
	return if value < 0.15 then 0 else saturation, value
end
local function Bright(colour: Color3): number
	return 0.3 * colour.R + 0.59 * colour.G + 0.11 * colour.B
end
local function Flip(colour: Color3): Color3
	local grey = 0.97 - 0.88 * Bright(colour)
	return Color3.new(grey, grey, grey)
end

local function Deepen(colour: Color3): Color3
	local hue, saturation, value = colour:ToHSV()
	local deep = Color3.fromHSV(hue, math.max(saturation, 0.75), math.min(value, 0.58))
	return Color3.new():Lerp(deep, math.min(1, 0.32 / math.max(Bright(deep), 0.01)))
end


local putting: Instance? = nil
local function Raw(object: Instance, property: string): any
	local record, now = records[object], (object :: any)[property]
	if not record or record.Raw[property] == nil then return now end

	if putting ~= object and record.Shown[property] ~= nil and record.Shown[property] ~= now then record.Raw[property] = now end
	return record.Raw[property]
end


local function Sheet(object: GuiObject): boolean
	if object.Size.X.Scale < 1 or object.Size.Y.Scale < 1 or object:HasTag(UIStyle.BOX_TAG) then return false end
	local parent = object.Parent
	return parent ~= nil and (parent:IsA("LayerCollector")
		or (parent:IsA("GuiObject") and Raw(parent, "BackgroundTransparency") >= 1 and Sheet(parent)))
end


local function StaysLight(object: Instance, menu: Instance): boolean
	local record = records[object]
	return look == 1 and menus[menu].Box and not (record and record.Dark)
end


local function InKept(object: Instance?, menu: Instance): boolean
	local at = object
	while at and at ~= menu.Parent and not at:IsA("LayerCollector") do
		if at:GetAttribute("KeepColour") == true then return true end
		at = at.Parent
	end
	return false
end



local function Surface(object: Instance?, menu: Instance): string?
	if InKept(object, menu) then return "Colour" end
	local at, tint = object, nil :: string?
	while at and at ~= menu.Parent and not at:IsA("LayerCollector") do
		if at:IsA("GuiObject") then
			if at:GetAttribute("KeepColour") or at:IsA("ViewportFrame") then return "Colour" end
			if Sheet(at) then return tint end
			local clear = Raw(at, "BackgroundTransparency")
			local saturation, value = Parts(Raw(at, "BackgroundColor3"))
			if clear < 0.5 then
				if saturation > GREY or at:FindFirstChildOfClass("UIGradient") then return "Colour" end
				if value <= 0.5 or clear >= SEE_THROUGH then return "Grey" end
				return if StaysLight(at, menu) and not Surface(at.Parent, menu) then "Colour" else "Light"
			end
			if look == 1 and clear < 0.97 and value < 0.5 and saturation <= GREY then tint = "Grey" end
		end
		at = at.Parent
	end
	return tint
end

local function Put(object: Instance, record: Record, property: string, value: any)
	if (object :: any)[property] ~= value then
		local outer = putting
		putting = object
		;(object :: any)[property] = value
		putting = outer
	end
	record.Shown[property] = (object :: any)[property]
end

local function Fill(object: GuiObject, record: Record, menu: Instance)
	local colour, clear = Raw(object, "BackgroundColor3"), Raw(object, "BackgroundTransparency")
	local newColour, newClear = colour, clear
	local saturation, value = Parts(colour)
	if value < 0.5 and saturation <= GREY and clear < 1 then record.Dark = true end
	local whole, box = Sheet(object), menus[menu].Box
	local kept = object:GetAttribute("KeepColour") or object:FindFirstChildOfClass("UIGradient")
	if clear < 1 and saturation <= GREY and not whole and not kept then
		local behind = Surface(object.Parent, menu)

		if box and object ~= menu and behind ~= "Colour" and object:FindFirstChild("StyleOutline") then behind = nil end
		if behind == "Colour" then
		elseif Clear() and value < 0.5 and not behind and (box or SHARP[menu.Name] or menu:GetAttribute("Window") == false) then

			newColour, newClear = Smoke()
			if box then newColour, newClear = newColour:Lerp(Color3.new(), 0.5), math.min(newClear, clear) end
			if menu:GetAttribute("Solid") then newColour, newClear = newColour:Lerp(Color3.new(), 0.45), 0.05 end
			newClear = math.max(newClear, 1 - (1 - clear) * 1.4)
		elseif look == CLEAR_BLACK and value < 0.5 and not behind then
			newColour, newClear = Color3.new(), math.max(clear, 0.5)
		elseif Clear() then
			if value < 0.5 and behind ~= "Light" then
				newColour = GLASS
				newClear = if clear >= SEE_THROUGH then 1 - (1 - clear) * 0.3 elseif behind then 0.84 else 0.88
			elseif clear >= SEE_THROUGH then newClear = math.max(clear, 0.52)
			end
		elseif value > 0.5 and not behind and StaysLight(object, menu) then
		elseif clear < SEE_THROUGH or (value < 0.5 and not behind) then
			newColour, newClear = Flip(colour), clear ^ 3
		elseif behind then
			newColour = Color3.new()
			newClear = 1 - math.min(1, (1 - clear) * (if value < 0.5 then 0.35 else 1.4))
		end
	end
	if whole and Clear() and clear < 1 then newClear = math.max(clear, 0.8) end
	Put(object, record, "BackgroundColor3", newColour)
	Put(object, record, "BackgroundTransparency", newClear)
end


local function Lighten(colour: Color3, box: boolean): Color3
	local saturation, value = Parts(colour)
	if value <= 0.4 or (saturation > GREY and not (box and look == CLEAR_WHITE)) then return colour end
	return colour:Lerp(Color3.new(1, 1, 1), if saturation > GREY then 0.5 else 0.4)
end

local function Ink(object: Instance, record: Record, property: string, surface: string?, box: boolean)
	local colour = Raw(object, property)
	local saturation = Parts(colour)
	if Clear() then
		if surface ~= "Light" and surface ~= "Colour" then colour = Lighten(colour, box and not object:IsA("UIStroke")) end
	elseif surface == "Grey" or surface == "Light" then
		colour = if saturation > GREY then Deepen(colour) else Flip(colour)
	end
	Put(object, record, property, colour)
end


local function Words(object: TextLabel, record: Record, surface: string?)
	local text = Raw(object, "Text")
	if look == 1 and (surface == "Grey" or surface == "Light") then
		text = text:gsub('color="#(%x%x%x%x%x%x)"', function(hex: string)
			local colour = Color3.fromHex(hex)
			return `color="#{(if Parts(colour) > GREY then Deepen(colour) else Flip(colour)):ToHex()}"`
		end)
	end
	Put(object, record, "Text", text)
end

local function PlayersOwn(object: Instance): boolean
	local at: Instance? = object
	while at and not at:IsA("LayerCollector") do
		if at:GetAttribute("KeepColour") == "Hud" then return true end
		at = at.Parent
	end
	return false
end

local function InkNames(object: Instance): { string }
	if object:IsA("UIStroke") then return { "Color" } end
	if object:IsA("Path2D") then return { "Color3" } end
	if object:IsA("TextBox") then return { "TextColor3", "PlaceholderColor3" } end
	if object:IsA("TextLabel") or object:IsA("TextButton") then return { "TextColor3" } end
	if object:IsA("ScrollingFrame") then return { "ScrollBarImageColor3" } end
	if object.Name == "Icon" and (object:IsA("ImageLabel") or object:IsA("ImageButton")) then return { "ImageColor3" } end
	return {}
end

local function Draw(object: Instance, menu: Instance)
	local record = records[object]
	if not record then return end
	if object:IsA("GuiObject") then
		Fill(object, record, menu)
		record.On = Surface(object, menu)
	end
	local names = InkNames(object)
	if #names == 0 or (object:IsA("UIStroke") and object:GetAttribute("KeepColour")) then return end
	if object:IsA("UIStroke") then
		local clear = Raw(object, "Transparency")
		local border = object.ApplyStrokeMode == Enum.ApplyStrokeMode.Border
		Put(object, record, "Transparency", if Clear() and border and clear < 1 and not PlayersOwn(object)
			then math.min(clear, math.max(OUTLINE, 1 - (1 - clear) * 3)) else clear)
	end

	local from: Instance? = object
	if object:IsA("UIStroke") then
		from = object.Parent
		local parent = from
		if parent and parent:IsA("GuiObject") and object.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			local on = Surface(parent, menu)
			from = if on == "Grey" or on == "Light" then parent else parent.Parent
		end
	end
	local surface = Surface(from, menu)
	for _, name in names do Ink(object, record, name, surface, menus[menu].Box) end
	if record.Raw.Text then Words(object :: TextLabel, record, surface) end
end

local function Add(object: Instance, menu: Instance)
	if records[object] then return end
	local names = InkNames(object)
	if object:IsA("GuiObject") then names = { "BackgroundColor3", "BackgroundTransparency", table.unpack(names) } end
	if object:IsA("UIStroke") then names = { "Color", "Transparency" } end
	if object:IsA("TextLabel") and object.RichText then table.insert(names, "Text") end
	if #names == 0 then return end
	local record: Record = { Raw = {}, Shown = {}, Links = {} }
	for _, name in names do record.Raw[name] = (object :: any)[name] end
	records[object], menus[menu].Inside[object] = record, true
	for _, name in names do
		table.insert(record.Links, object:GetPropertyChangedSignal(name):Connect(function()
			local now = (object :: any)[name]
			if putting == object or now == record.Shown[name] then return end
			local before = record.On
			record.Raw[name] = now
			Draw(object, menu)
			if record.On ~= before then
				for _, inside in object:GetDescendants() do Draw(inside, menu) end
			end
		end))
	end
end

local function Drop(object: Instance, menu: Instance)
	local record = records[object]
	if not record or not menus[menu].Inside[object] then return end
	records[object], menus[menu].Inside[object] = nil, nil
	for _, link in record.Links do link:Disconnect() end
	for name, value in record.Raw do
		if (object :: any)[name] == record.Shown[name] then (object :: any)[name] = value end
	end
end

local Forget: (box: Instance) -> ()
local function Start(menu: Instance)
	local all = menu:GetDescendants()
	table.insert(all, 1, menu)
	for _, object in all do Add(object, menu) end
	for _, object in all do Draw(object, menu) end
	menus[menu].Links = {
		menu.DescendantAdded:Connect(function(object)
			if menus[object] then Forget(object) end
			Add(object, menu)
			Draw(object, menu)
			local record = records[object]
			if record and object:IsA("GuiObject") and record.Shown.BackgroundColor3 ~= record.Raw.BackgroundColor3 then
				task.defer(function()
					if records[object] ~= record or not object:GetAttribute("KeepColour") then return end
					Draw(object, menu)
					for _, inside in object:GetDescendants() do Draw(inside, menu) end
				end)
			end
		end),
		menu.DescendantRemoving:Connect(function(object) Drop(object, menu) end),
	}
end
local function Stop(menu: Instance)
	for _, link in menus[menu].Links do link:Disconnect() end
	menus[menu].Links = {}
	for object in table.clone(menus[menu].Inside) do Drop(object, menu) end
end
function Forget(menu: Instance)
	Stop(menu)
	menus[menu] = nil
end


local BACKING: ScreenGrade.Look = { Brightness = -0.1, Tint = Color3.new(0.55, 0.55, 0.57), Blur = 16 }
local function Back()
	local show = Clear() and player:GetAttribute("WindowOpen") == true
	for menu in menus do
		if SHARP[menu.Name] and menu:IsA("LayerCollector") and menu.Enabled then show = false end
	end
	ScreenGrade.Set("Menu", BACKING, if show then 1 else 0)
end
player:GetAttributeChangedSignal("WindowOpen"):Connect(Back)

local function Update()
	local want = PlayerSettings.Get("MenuLook")
	if want == look then return end
	for menu in menus do Stop(menu) end
	look = want
	if look ~= 0 then
		for menu in menus do Start(menu) end
	end
	Back()
	changed:Fire()
end
PlayerSettings.Changed:Connect(Update)


function MenuLook.SeeThrough(): boolean
	return Clear()
end



function MenuLook.Smoke(): (Color3?, number?, number?)
	if not Clear() then return nil, nil, nil end
	local colour, clear = Smoke()
	return colour, clear, OUTLINE
end


function MenuLook.OnBox(colour: Color3): Color3
	return if look == 1 then Deepen(colour) else colour
end


MenuLook.Raw = Raw


function MenuLook.Count(): number
	local count = 0
	for _ in records do count += 1 end
	return count
end


function MenuLook.Redraw(object: Instance)
	local menu: Instance? = object
	while menu and not menus[menu] do menu = menu.Parent end
	if not menu or look == 0 then return end
	Draw(object, menu)
	for _, inside in object:GetDescendants() do Draw(inside, menu) end
end

function MenuLook.Watch(menu: Instance)
	local gui = if menu:IsA("LayerCollector") then menu else menu:FindFirstAncestorWhichIsA("LayerCollector")
	if (menus[menu] and not menus[menu].Box) or (gui and SKIP[gui.Name] ~= nil) then return end
	for box, entry in menus do
		if entry.Box and (box == menu or box:IsDescendantOf(menu)) then Forget(box) end
	end
	menus[menu] = { Links = {}, Inside = {}, Box = false }
	menu.Destroying:Connect(function() if menus[menu] then Forget(menu) end end)
	if look ~= 0 then Start(menu) end
end

look = PlayerSettings.Get("MenuLook")




local function Taken(object: Instance): boolean
	local at: Instance? = object
	while at do
		if menus[at] or SKIP[at.Name] or at:GetAttribute("KeepColour") == true then return true end
		at = at.Parent
	end
	return false
end
local function Box(object: Instance)
	if not object:IsDescendantOf(player) or Taken(object) then return end
	for box, entry in menus do
		if entry.Box and box:IsDescendantOf(object) then Forget(box) end
	end
	menus[object] = { Links = {}, Inside = {}, Box = true }
	if look ~= 0 then Start(object) end
end

CollectionService:GetInstanceAddedSignal(UIStyle.BOX_TAG):Connect(function(object) task.defer(Box, object) end)
CollectionService:GetInstanceRemovedSignal(UIStyle.BOX_TAG):Connect(function(object)
	if menus[object] and menus[object].Box then Forget(object) end
end)
for _, object in CollectionService:GetTagged(UIStyle.BOX_TAG) do task.defer(Box, object) end

return MenuLook
