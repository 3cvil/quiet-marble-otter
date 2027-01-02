







local player = game:GetService("Players").LocalPlayer

local PadMenu = require(script.Parent:WaitForChild("PadMenu"))
local KeyMenu = require(script.Parent:WaitForChild("KeyMenu"))
local MenuLook = require(script.Parent:WaitForChild("MenuLook"))
local ClearTopbar = require(script.Parent:WaitForChild("ClearTopbar"))
local ScrollBars = require(script.Parent:WaitForChild("ScrollBars"))
local UISound = require(script.Parent:WaitForChild("UISound"))
local open = require(script.Parent:WaitForChild("OpenMenus"))

local UIStyle = require(game:GetService("ReplicatedStorage"):WaitForChild("UIStyle"))


local freeMouse = Instance.new("TextButton")
freeMouse.Modal, freeMouse.Visible, freeMouse.Selectable, freeMouse.Text = true, false, false, ""
freeMouse.BackgroundTransparency, freeMouse.Size = 1, UDim2.fromOffset(1, 1)
do
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "FreeMouse", false
	freeMouse.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

local pointing: { [Instance]: boolean } = {}
local windows: { [Instance]: boolean } = {}
local stack: { Instance } = {}
local covered: { [Instance]: { GuiObject } } = {}
local function Uncover(menu: Instance)
	local list = covered[menu]
	covered[menu] = nil
	for _, object in list or {} do object.Visible = true end
end
local function Stack(menu: Instance, isOpen: boolean)
	local at = table.find(stack, menu)
	if at then table.remove(stack, at) end
	if isOpen then table.insert(stack, menu) end
	Uncover(menu)
	for i, window in stack do
		if i == #stack then
			Uncover(window)
		elseif not covered[window] then
			covered[window] = {}
			for _, object in window:GetChildren() do
				if object:IsA("GuiObject") and object.Visible then
					object.Visible = false
					table.insert(covered[window], object)
				end
			end
		end
	end
end

local MIDDLE = { "InventoryOpen", "Training", "Dancing" }
local function CoverHud()
	local bare = false
	for menu in windows do bare = bare or menu:GetAttribute("HidesHud") == true end
	local middle = false
	for _, name in MIDDLE do middle = middle or player:GetAttribute(name) == true end
	player:SetAttribute("HudCovered", (next(windows) ~= nil and (UIStyle.Touch() or MenuLook.SeeThrough() or bare)) or (middle and UIStyle.Touch()) or false)
end
for _, name in MIDDLE do player:GetAttributeChangedSignal(name):Connect(CoverHud) end
MenuLook.Changed:Connect(CoverHud)

KeyMenu.HudChanged:Connect(function(steering: boolean)
	open.Hud = steering or nil
	player:SetAttribute("PromptsCovered", next(open) ~= nil)
end)

return function(menu: Instance, property: string, noPad: boolean?)
	if not noPad then PadMenu(menu, property) end
	MenuLook.Watch(menu)
	KeyMenu.Watch(menu, property)
	local function Set(isOpen: boolean)
		if isOpen ~= (open[menu] == true) and not (menu:GetAttribute("OwnSounds") or menu:GetAttribute("OwnOpenSound")) then
			local own = menu:GetAttribute("OpensLike")
			UISound.Play(if own then own .. (if isOpen then "Open" else "Close") elseif isOpen then "Open" else "Back")
		end
		open[menu] = isOpen or nil
		ScrollBars(menu, isOpen)
		pointing[menu] = (isOpen and not menu:GetAttribute("KeepMouse")) or nil
		freeMouse.Visible = next(pointing) ~= nil
		player:SetAttribute("MouseFree", freeMouse.Visible or nil)
		player:SetAttribute("PromptsCovered", next(open) ~= nil)
		local window = menu:GetAttribute("Window")
		if window == nil then window = not noPad end
		windows[menu] = (isOpen and window) or nil
		Stack(menu, isOpen and window)
		if isOpen and window then ClearTopbar(menu, function() return open[menu] == true end) end
		player:SetAttribute("WindowOpen", next(windows) ~= nil)
		CoverHud()
	end
	menu:GetPropertyChangedSignal(property):Connect(function() Set((menu :: any)[property]) end)
	menu.Destroying:Connect(function() Set(false) end)
	if (menu :: any)[property] then Set(true) end
end
