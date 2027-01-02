




local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local KeyMenu = require(script.Parent:WaitForChild("KeyMenu"))
local Shown = KeyMenu.Shown

local LOOK_EVERY = 0.15
local openMenus: { Instance } = KeyMenu.Open

local function OnPad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		or (RunService:IsStudio() and workspace:GetAttribute("StudioPad") == true)
end

local function Steering(): boolean
	return OnPad() or KeyMenu.On()
end


local function FindButton(menu: Instance, from: Vector2?): GuiObject?
	local best, bestScore = nil, math.huge
	for _, object in menu:GetDescendants() do
		if not object:IsA("GuiButton") or not KeyMenu.Usable(object, menu) then continue end
		local size, at = object.AbsoluteSize, object.AbsolutePosition
		local score = if from then (at + size / 2 - from).Magnitude else at.Y * 4 + at.X
		if KeyMenu.IsClose(object) then score += 1e6 elseif object:GetAttribute("PadLast") then score += 1e5 end
		if not from then score -= if object:GetAttribute("PadFirst") then 1e6 elseif object:GetAttribute("PadStart") then 5e5 else 0 end
		if score < bestScore then best, bestScore = object, score end
	end
	return best
end

local function CloseButton(menu: Instance): GuiObject?
	for _, object in menu:GetDescendants() do
		if KeyMenu.IsClose(object) and Shown(object, menu) then return object end
	end
	return nil
end


local function SkipBackdrop(menu: Instance)
	local gui = if menu:IsA("ScreenGui") then menu else menu:FindFirstAncestorOfClass("ScreenGui")
	for _, object in if gui then gui:GetChildren() else {} do
		if object:IsA("GuiButton") and object.Size.X.Scale >= 1 and object.Size.Y.Scale >= 1 then object.Selectable = false end
	end
end

local function ShowPadMenu()
	Players.LocalPlayer:SetAttribute("PadMenu", #openMenus > 0 and OnPad())
end

local function PadLoop(menu: any, property: string, back: (() -> ())?)
	table.insert(openMenus, menu)
	SkipBackdrop(menu)
	ShowPadMenu()
	KeyMenu.MenuOpened(menu)
	local last: Vector2? = nil
	local lastButton: GuiObject? = nil
	local covered = false
	local settled = false
	local pressed = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonB or UserInputService:GetFocusedTextBox() or not OnPad() or openMenus[#openMenus] ~= menu then return end
		if back then
			task.defer(function() if menu[property] then back() end end)
			return
		end
		if menu:GetAttribute("PadClose") then return end
		local close = CloseButton(menu)
		if close then task.defer(function() if menu[property] then settled = true GuiService.SelectedObject = close end end) end
	end)
	while menu[property] and menu.Parent do
		if Steering() and openMenus[#openMenus] == menu then
			if covered and lastButton and lastButton:IsDescendantOf(menu) and Shown(lastButton, menu) then
				GuiService.SelectedObject = lastButton
			end
			covered = false
			local picked = GuiService.SelectedObject

			if picked and picked:IsA("ScrollingFrame") and picked:IsDescendantOf(menu) then
				local inside = FindButton(picked, last)
				if inside then
					GuiService.SelectedObject = inside
					picked.Selectable = false
					picked = inside
				elseif lastButton and picked.AbsoluteCanvasSize.Y <= picked.AbsoluteWindowSize.Y + 1 then
					GuiService.SelectedObject = lastButton
					picked = lastButton
				end
			end
			local valid = picked ~= nil and picked:IsDescendantOf(menu) and Shown(picked, menu)
			local close = CloseButton(menu)
			if valid and (settled or picked ~= close) then
				settled = true
				last = picked.AbsolutePosition + picked.AbsoluteSize / 2
				lastButton = picked
			else
				local found = FindButton(menu, last)
				settled = found ~= nil and found ~= close
				GuiService.SelectedObject = found
			end
		elseif openMenus[#openMenus] ~= menu then
			covered = true
		end
		task.wait(LOOK_EVERY)
	end
	pressed:Disconnect()
	local at = table.find(openMenus, menu)
	if at then table.remove(openMenus, at) end
	ShowPadMenu()

	if OnPad() and #openMenus == 0 then GuiService.SelectedObject = nil end
	KeyMenu.MenuClosed()
end

return function(menu: Instance, property: string, back: (() -> ())?)
	if back then KeyMenu.SetClose(menu, back) end
	local looping = false
	menu:GetPropertyChangedSignal(property):Connect(function()
		if looping or not (menu :: any)[property] then return end
		looping = true
		task.delay(LOOK_EVERY, function()
			PadLoop(menu, property, back)
			looping = false
		end)
	end)
end
