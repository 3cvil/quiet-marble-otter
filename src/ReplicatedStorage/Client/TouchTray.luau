--!strict




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local BLACK, WHITE, LIT = Color3.new(), Color3.new(1, 1, 1), Color3.fromRGB(205, 170, 90)
local ITEMS = { "Emotes", "Drop", "Kick", "Mode", "Light", "Car", "Goggles" }
local GUN_ONLY = { Kick = true, Mode = true, Light = true }
local WORDS = { Emotes = "Emotes", Drop = "Drop", Mode = "Mode", Light = "Light", Car = "Car", Goggles = "Goggles" }
local ICONS = {
	Sprint = "rbxassetid://90651561026782", Crouch = "rbxassetid://13050415802", Emotes = "rbxassetid://17494061085",
	Car = "rbxassetid://9033642906", Kick = "rbxassetid://102022927617440", Grab = "rbxassetid://127589342625914",
	Block = "rbxassetid://86767466336746", Goggles = "rbxassetid://98488039770109", Drop = "rbxassetid://107364918194164",
}
local BASH = "rbxassetid://13050670424"
local BIGGER: { [string]: number } = { Goggles = 1.2, Car = 1.2, Sprint = 1.35, Kick = 1.6 }
local GAP = 8

local OFFSETS = {
	Vector2.new(0, -1), Vector2.new(1, -1), Vector2.new(2, -1), Vector2.new(3, -1), Vector2.new(-1, -1), Vector2.new(-1, 0),
	Vector2.new(-2, -1), Vector2.new(-2, 0), Vector2.new(0, -2), Vector2.new(-1, -2), Vector2.new(-1, 1), Vector2.new(0, 1), Vector2.new(-2, 1),
}
local CLEAR_OF = { "Jump", "Fire", "Aim", "Reload", "Sprint", "Crouch", "Kick", "Grab", "Block", "Money", "Cash", "Level", "Map", "Toolbar", "Icons" }
local LEAST = 56

local TouchTray = {}
type Record = { Button: GuiButton, Ready: boolean }
local records: { [string]: Record } = {}
local hooked: { [GuiButton]: boolean } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
local open = false


function TouchTray.Make(guiName: string, name: string): (ScreenGui, TextButton)
	local gui = UIStyle.Make("ScreenGui", { Name = guiName, ResetOnSpawn = false, Enabled = false, Parent = playerGui })
	local button = UIStyle.Make("TextButton", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -240, 1, -230),
		Size = UDim2.fromOffset(LEAST, LEAST), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Text = "", Parent = gui }, {
		UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		UIStyle.Make("UIStroke", { Color = WHITE, Transparency = 0.6, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	UIStyle.Follow(button)
	return gui, button
end

local moreGui, more = TouchTray.Make("MoreButton", "Button")
local dots = UIStyle.Make("Frame", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.5, 0.5), Parent = more })
for i = -1, 1 do
	UIStyle.Make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + i * 0.36, 0.5), Size = UDim2.fromScale(0.22, 0.22),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = dots }, { UIStyle.Make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end
TouchTray.More = more


function TouchTray.GunOut(): boolean
	local editing = HudLayout.Editing()
	if editing then return editing == "Gun" end
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	return (tool ~= nil and tool:HasTag("Gun")) or GunSpread.Mounted(player.Character) ~= nil
end


function TouchTray.Holds(id: string): boolean
	return table.find(ITEMS, id) ~= nil and not HudLayout.Moved(id) and (id ~= "Kick" or TouchTray.GunOut())
end


function TouchTray.Face(id: string, button: GuiButton, title: string?)
	local tray = TouchTray.Holds(id)
	local image = if title == "Bash" then BASH else ICONS[id]
	local icon: any = button:FindFirstChild("Icon")
	if image and not icon then
		icon = UIStyle.Make("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Image = image,
			ScaleType = Enum.ScaleType.Fit, Parent = button })
	end
	if icon then
		if image then icon.Image = image end
		local size, y = if tray then 0.44 else 0.56, if tray then 0.36 else 0.5
		size *= if image == BASH then 1 else BIGGER[id] or 1
		icon.Size, icon.Position = UDim2.fromScale(size, size), UDim2.fromScale(0.5, y)
	end
	local word = button:FindFirstChild("Word")
	if not word then
		word = UIStyle.Make("TextLabel", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), FontFace = UIStyle.Current().Bold,
			TextColor3 = WHITE, Parent = button })
		UIStyle.Outline(word)
	end
	local label = word :: TextLabel
	label.Text = WORDS[id] or title or ""
	label.TextSize = 11
	label.Position = UDim2.fromScale(0.5, 0.74)
	label.Size = UDim2.new(1, 0, 0, 14)
	label.Visible = tray and label.Text ~= ""
end

local function Usable(record: Record): boolean
	local gui = record.Button:FindFirstAncestorOfClass("ScreenGui")
	return record.Ready and record.Button.Parent ~= nil and gui ~= nil and gui.Enabled
end

local function PaintMore()
	more.BackgroundColor3 = if open then LIT else HudLayout.Colour("More", BLACK)
	for _, dot in dots:GetChildren() do
		if dot:IsA("Frame") then dot.BackgroundColor3 = if open then BLACK else WHITE end
	end
end



local function Places(face: number): { Vector2 }
	local at, size = HudLayout.Area()
	local mirrored = HudLayout.Mirrored()
	local function Usual(x: number): number return if mirrored then 2 * at.X + size.X - x else x end
	local taken: { { Middle: Vector2, Half: Vector2 } } = {}
	for _, id in CLEAR_OF do
		local corner, box, live = HudLayout.Rect(id)
		if corner and box and live and not TouchTray.Holds(id) then
			local middle = corner + box / 2
			table.insert(taken, { Middle = Vector2.new(Usual(middle.X), middle.Y), Half = box / 2 })
		end
	end
	local centre = more.AbsolutePosition + more.AbsoluteSize / 2
	centre = Vector2.new(Usual(centre.X), centre.Y)
	local step, half = face + GAP, face / 2
	local side = if centre.X > at.X + size.X / 2 then 1 else -1
	local places = {}
	for _, offset in OFFSETS do
		local place = centre + Vector2.new(offset.X * side, offset.Y) * step
		local free = place.X - half >= at.X and place.X + half <= at.X + size.X and place.Y - half >= at.Y and place.Y + half <= at.Y + size.Y
		for _, other in taken do
			local gap = place - other.Middle
			if math.abs(gap.X) < half + other.Half.X and math.abs(gap.Y) < half + other.Half.Y then free = false end
		end
		if free then table.insert(places, place) end
	end
	return places
end


local function Driving(): boolean
	local actions = playerGui:FindFirstChild("ContextActionGui")
	local frame = actions and actions:FindFirstChild("ContextButtonFrame")
	return frame ~= nil and frame:IsA("GuiObject") and not frame.Visible
end


local function Tell(out: boolean?)
	if player:GetAttribute("TrayOpen") ~= out then player:SetAttribute("TrayOpen", out) end
end

function TouchTray.Layout()
	if not UIStyle.Touch() then moreGui.Enabled = false Tell(nil) return end
	local editing = HudLayout.Editing()
	local gun = TouchTray.GunOut()
	local covered = not editing and (player:GetAttribute("MenuOpen") or player:GetAttribute("HudCovered") or player:GetAttribute("MenuList") or Driving())
	if covered then open = false end
	local face = math.max(LEAST, more.AbsoluteSize.X)
	local places = Places(face)
	local index, any = 0, false
	for _, id in ITEMS do
		local record = records[id]
		local holds = TouchTray.Holds(id)

		if if editing then gun or not GUN_ONLY[id] else holds and record ~= nil and Usable(record) then index += 1 end
		if not record then continue end
		local button = record.Button
		if holds then
			any = any or Usable(record)
			button.Size = UDim2.fromOffset(face, face)
			local slot = places[index]
			local parent = button.Parent
			if slot and parent and parent:IsA("GuiBase2d") then
				local place = slot - parent.AbsolutePosition
				HudLayout.Put(id, button, Vector2.new(0.5, 0.5), UDim2.fromOffset(math.round(place.X), math.round(place.Y)), 1)
			end
		elseif id ~= "Kick" or gun then
			button.Size = UDim2.fromOffset(face, face)
			HudLayout.Put(id, button, Vector2.new(0.5, 0.5), button.Position, 1)
		else
			continue
		end
		local show = record.Ready and not (covered and holds) and (not holds or open or editing ~= nil)
		button:SetAttribute("InTray", if record.Ready and not show then true else nil)
		if button.Visible ~= show then button.Visible = show end
	end
	if not any then open = false end
	Tell(if open then true else nil)
	moreGui.Enabled = editing ~= nil or (any and not covered)
	PaintMore()
end

local function SetOpen(to: boolean)
	if open == to then return end
	open = to
	TouchTray.Layout()
end
more.Activated:Connect(function() SetOpen(not open) end)
UserInputService.TouchTapInWorld:Connect(function(_, processed) if not processed then SetOpen(false) end end)


function TouchTray.Set(id: string, button: GuiButton?, ready: boolean)
	local old = records[id]
	if not button then
		records[id] = nil
		if old then TouchTray.Layout() end
		return
	end
	if not hooked[button] then
		hooked[button] = true
		button.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			if open and TouchTray.Holds(id) then task.delay(0.1, SetOpen, false) end
		end)
	end
	if old and old.Button == button and old.Ready == ready then return end
	records[id] = { Button = button, Ready = ready }
	TouchTray.Layout()
end

return TouchTray
