


local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TvSize = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("TvSize"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function Child(name) return function(gui) return gui:FindFirstChild(name) end end
local MENUS = {
	ReportMenu = Child("Frame"), Barber = Child("Frame"), Surgery = Child("Frame"), CarCustoms = Child("Frame"), ServerMenu = Child("Frame"),
	Wardrobe = Child("Frame"), InviteMenu = Child("Frame"),
}
local MARGIN = 12


local SHORTEN = { CarCustoms = true, Barber = true, Surgery = true, ServerMenu = true, InviteMenu = true }


local SCROLL = { ReportMenu = true, Wardrobe = true }
local HEADER = 44

local function MakeScrollBody(panel: GuiObject)
	if panel:FindFirstChild("FitBody") or panel:FindFirstChildWhichIsA("UIGridStyleLayout") then return end
	local full = panel.Size.Y.Offset
	local body = Instance.new("ScrollingFrame")
	body.Name = "FitBody"
	body.BackgroundTransparency, body.BorderSizePixel = 1, 0
	body.Position, body.Size = UDim2.fromOffset(0, HEADER), UDim2.new(1, 0, 1, -HEADER)
	body.CanvasSize = UDim2.fromOffset(0, full - HEADER)
	body.ScrollBarThickness, body.ScrollBarImageTransparency = 3, 0.5
	body.ScrollingDirection = Enum.ScrollingDirection.Y
	local edge = panel:FindFirstChildOfClass("UIPadding")
	if edge and edge.PaddingRight.Offset >= 10 then
		body.Size += UDim2.fromOffset(10, 0)
		local inset = Instance.new("UIPadding")
		inset.PaddingRight, inset.Parent = UDim.new(0, 7), body
	end
	for _, child in panel:GetChildren() do
		local top = child:IsA("GuiObject") and child.Position.Y.Offset + child.Position.Y.Scale * full - child.AnchorPoint.Y * child.AbsoluteSize.Y
		if top and top >= HEADER - 4 then

			local scaleY = child.Position.Y.Scale
			child.Position = UDim2.new(child.Position.X, UDim.new(0, child.Position.Y.Offset + scaleY * full - HEADER))
			if child.Size.Y.Scale ~= 0 then
				child.Size = UDim2.new(child.Size.X, UDim.new(0, child.Size.Y.Offset + child.Size.Y.Scale * full))
			end
			child.Parent = body
		end
	end
	body.Parent = panel
end

local function Fit(gui: ScreenGui)
	if not gui.Enabled then return end
	local panel = MENUS[gui.Name](gui)
	if not panel or not panel:IsA("GuiObject") then return end

	local scale = panel:FindFirstChildWhichIsA("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PanelFit"
		scale.Parent = panel
	end


	local camera = workspace.CurrentCamera.ViewportSize - Vector2.new(0, if gui.IgnoreGuiInset then 0 else GuiService:GetGuiInset().Y)
	local view = Vector2.new(math.min(gui.AbsoluteSize.X, camera.X), math.min(gui.AbsoluteSize.Y, camera.Y))
	if SCROLL[gui.Name] and (panel:GetAttribute("FullHeight") or panel.Size.Y.Offset) > view.Y - 2 * MARGIN then
		MakeScrollBody(panel)
	end
	if SHORTEN[gui.Name] or (SCROLL[gui.Name] and panel:FindFirstChild("FitBody")) then
		local full = panel:GetAttribute("FullHeight")
		if not full then full = panel.Size.Y.Offset panel:SetAttribute("FullHeight", full) end
		local tall = math.clamp(math.floor(view.Y - 2 * MARGIN), 220, full)
		if panel.Size.Y.Offset ~= tall then panel.Size = UDim2.new(panel.Size.X, UDim.new(panel.Size.Y.Scale, tall)) end
	end
	local current = scale.Scale

	local w = if panel.Size.X.Offset > 0 then panel.Size.X.Offset + panel.Size.X.Scale * view.X else panel.AbsoluteSize.X / current
	local h = if panel.Size.Y.Offset > 0 then panel.Size.Y.Offset + panel.Size.Y.Scale * view.Y else panel.AbsoluteSize.Y / current

	if panel.AnchorPoint.X == 1 then w += math.max(0, -panel.Position.X.Offset) end

	if panel.AnchorPoint.Y == 1 then h += math.max(0, -panel.Position.X.Offset) end
	local s = math.min(TvSize.Window(), (view.X - 2 * MARGIN) / w, (view.Y - 2 * MARGIN) / h)
	if math.abs(s - current) > 0.01 then scale.Scale = s end
end



local GROW = {
	ShopMenu = "Backdrop.Panel", MachineMenu = "Backdrop.Panel", FleaMenu = "Backdrop.Panel", ControlsPanel = "Backdrop.Panel", DropTool = "Shade.Panel",
	CarDealer = "Panel", HomeMenu = "Panel", HomePanel = "Panel", SafeMenu = "Panel", Wiki = "Panel", Scoreboard = "Panel", CarAnywhere = "Panel",
	ChuteShop = "Panel", Gym = "Panel", FreshBuy = "Panel", EscapeHellOffer = "Offer",
}
local function GrowPanel(gui: Instance)
	if MENUS[gui.Name] then
		gui:GetPropertyChangedSignal("Enabled"):Connect(function() if TvSize.On() then pcall(Fit, gui) end end)
	end
	local at: Instance? = gui
	for _, name in string.split(GROW[gui.Name] or "", ".") do
		at = if at and name ~= "" then at:WaitForChild(name, 30) else nil
	end
	if at then TvSize.Grow(at :: GuiObject) end
end
playerGui.ChildAdded:Connect(function(gui) task.defer(GrowPanel, gui) end)
for _, gui in playerGui:GetChildren() do task.spawn(GrowPanel, gui) end





local OPENERS = { "DailyRewards", "CarDealer", "GunStore", "ClothingStore", "ShopMenu", "HomeMenu", "HomePanel", "SafeMenu", "Wiki", "ATMMenu", "FleaMenu", "MachineMenu" }


local SHOW_BANK = { "GunStore", "ClothingStore" }
local function IsOpen(name: string): boolean
	local gui = playerGui:FindFirstChild(name)
	return gui ~= nil and gui:IsA("ScreenGui") and gui.Enabled
end
local player = Players.LocalPlayer
local hidActions = false


local function PhoneOverBar(): boolean
	local gui, toolbar = playerGui:FindFirstChild("Phone"), playerGui:FindFirstChild("Toolbar")
	local body = gui and gui:FindFirstChildWhichIsA("Frame")
	local bar = toolbar and toolbar:FindFirstChild("Bar")
	if not (body and bar) then return true end
	local at, size = bar.AbsolutePosition, bar.AbsoluteSize
	local bottom = workspace.CurrentCamera.ViewportSize.Y
	local left, right = body.AbsolutePosition.X, body.AbsolutePosition.X + body.AbsoluteSize.X
	return math.min(at.X + size.X, right) - math.max(at.X, left) > size.X / 4
		and at.Y + size.Y > bottom - body.AbsoluteSize.Y - GuiService:GetGuiInset().Y - 24
end
local function Driving(): boolean
	for _, gui in playerGui:GetChildren() do
		if gui.Name == "TouchGui" and gui:FindFirstChild("Wheel") then return true end
	end
	return false
end
local function ShowThumbs()
	GuiService.TouchControlsEnabled = not Driving() and not player:GetAttribute("Captive") and (not player:GetAttribute("HudCovered") or (player:GetAttribute("InventoryOpen") == true and not player:GetAttribute("WindowOpen")))
end
for _, name in { "HudCovered", "InventoryOpen", "WindowOpen", "Captive" } do player:GetAttributeChangedSignal(name):Connect(ShowThumbs) end

for _, signal in { playerGui.ChildAdded, playerGui.ChildRemoved } do
	signal:Connect(function(gui) if gui.Name == "TouchGui" then task.defer(ShowThumbs) end end)
end
ShowThumbs()

while true do
	local anyOpen = false
	for name in MENUS do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") then
			pcall(Fit, gui)
			if gui.Enabled then anyOpen = true end
		end
	end
	for _, name in OPENERS do anyOpen = anyOpen or IsOpen(name) end
	local food = playerGui:FindFirstChild("FoodMenu")
	local foodPanel = food and food:FindFirstChild("Panel")
	if foodPanel and foodPanel.Visible then anyOpen = true end
	local phone = IsOpen("Phone")
	local barCovered = anyOpen or (phone and PhoneOverBar())
	if player:GetAttribute("BarCovered") ~= barCovered then player:SetAttribute("BarCovered", barCovered) end
	anyOpen = anyOpen or phone
	local bankShown = false
	for _, name in SHOW_BANK do bankShown = bankShown or IsOpen(name) end
	local talk = playerGui:FindFirstChild("NPCMenu")
	if talk and talk.Enabled and talk:GetAttribute("OverMoney") then bankShown = true end
	if player:GetAttribute("BankShown") ~= bankShown then player:SetAttribute("BankShown", bankShown) end
	if player:GetAttribute("MenuOpen") ~= anyOpen then player:SetAttribute("MenuOpen", anyOpen) end
	local actions = playerGui:FindFirstChild("ContextActionGui")
	if actions and actions:IsA("ScreenGui") then
		if anyOpen and actions.Enabled then actions.Enabled, hidActions = false, true
		elseif not anyOpen and hidActions then actions.Enabled, hidActions = true, false end
	end
	task.wait(0.3)
end
