



local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(script.Parent:WaitForChild("PlayerSettings"))
local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local TvSize = require(script.Parent:WaitForChild("Client"):WaitForChild("TvSize"))

local GunCrosshair = {}

local LocalPlayer = Players.LocalPlayer
local BASE_GAP = 3
local LINE_LENGTH = 9
local LINE_THICKNESS = 2
local IMAGE_SIZE = 32
local DIRECTIONS = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }



function GunCrosshair.NewReticle(parent: Instance)
	local centre = Instance.new("Frame")
	centre.BackgroundTransparency = 1
	centre.Size = UDim2.fromOffset(0, 0)
	centre.Parent = parent

	local lines = {}
	for _, dir in DIRECTIONS do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BorderSizePixel = 0
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Transparency = 0.4
		stroke.Parent = line
		line.Parent = centre
		table.insert(lines, { Frame = line, Dir = dir })
	end

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BorderSizePixel = 0
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	local dotStroke = Instance.new("UIStroke")
	dotStroke.Transparency = 0.4
	dotStroke.Parent = dot
	dot.Parent = centre

	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Parent = ring
	ring.Parent = centre

	local image = Instance.new("ImageLabel")
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.BackgroundTransparency = 1
	image.Parent = centre

	local reticle = { Centre = centre, Size = 1, Shape = "Lines" }

	function reticle.Style()
		local size = PlayerSettings.Get("CrosshairSize")
		local colour = PlayerSettings.Colour("CrosshairColour")
		local id = PlayerSettings.Get("CrosshairImage")
		local style = if id > 0 then "Image" else PlayerSettings.Get("CrosshairStyle")
		reticle.Size, reticle.Shape = size, style
		image.Visible = id > 0
		image.Image = PlayerSettings.ImageUrl(id)
		image.ImageColor3 = colour
		image.Size = UDim2.fromOffset(IMAGE_SIZE * size, IMAGE_SIZE * size)
		local length, thickness = LINE_LENGTH * size, math.max(1, math.round(LINE_THICKNESS * size))
		local thick = math.max(1, math.round(LINE_THICKNESS * size))
		dot.Visible = style == "Dot" or style == "Lines + dot"
		dot.BackgroundColor3 = colour
		dot.Size = UDim2.fromOffset(thick + 2, thick + 2)
		ring.Visible = style == "Circle"
		ringStroke.Color, ringStroke.Thickness = colour, thick
		for _, line in lines do
			line.Frame.Visible = (style == "Lines" or style == "Lines + dot" or style == "Static cross" or style == "T")
				and not (style == "T" and line.Dir.Y < 0)
			line.Frame.BackgroundColor3 = colour
			line.Frame.Size = if line.Dir.X == 0 then UDim2.fromOffset(thickness, length) else UDim2.fromOffset(length, thickness)
		end
	end


	function reticle.Place(position: Vector2, spread: number)
		centre.Position = UDim2.fromOffset(position.X, position.Y)
		local gap = BASE_GAP * reticle.Size + (if reticle.Shape == "Static cross" then 0 else spread)
		local across = 2 * (gap + 2 * reticle.Size)
		ring.Size = UDim2.fromOffset(across, across)
		for _, line in lines do
			local offset = line.Dir * (gap + LINE_LENGTH * reticle.Size / 2)
			line.Frame.Position = UDim2.fromOffset(offset.X, offset.Y)
		end
	end


	function reticle.Ready(can: boolean)
		dot.BackgroundTransparency = if can then 0 else 0.65
		dotStroke.Transparency = if can then 0.4 else 0.85
	end

	reticle.Style()
	PlayerSettings.Changed:Connect(reticle.Style)
	return reticle
end


function GunCrosshair.Offset(): Vector2
	return Vector2.new(PlayerSettings.Get("CrosshairOffsetX"), PlayerSettings.Get("CrosshairOffsetY"))
end



function GunCrosshair.Middle(): Vector2
	local camera = workspace.CurrentCamera
	local at = camera:WorldToViewportPoint(camera.CFrame.Position + camera.CFrame.LookVector * 50)
	return Vector2.new(at.X, at.Y)
end



function GunCrosshair.MousePoint(): Vector2
	local camera = workspace.CurrentCamera
	local character = LocalPlayer.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	local firstPerson = head and (camera.CFrame.Position - head.Position).Magnitude < 1.2
	if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter or firstPerson then return GunCrosshair.Middle() end
	return UserInputService:GetMouseLocation()
end



function GunCrosshair.TouchCentred(): boolean
	local camera = workspace.CurrentCamera
	return LocalPlayer:GetAttribute("TouchAim") == true or (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1.5
end

local gui = Instance.new("ScreenGui")
gui.Name = "Crosshair"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Enabled = false
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local reticle = GunCrosshair.NewReticle(gui)




local hitGui = Instance.new("ScreenGui")
hitGui.Name = "HitMarker"
hitGui.IgnoreGuiInset = true
hitGui.ResetOnSpawn = false
hitGui.DisplayOrder = 11
hitGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
local hitCentre = Instance.new("Frame")
hitCentre.BackgroundTransparency = 1
hitCentre.Size = UDim2.fromOffset(0, 0)
hitCentre.Parent = hitGui
local hitLines = {}
for _, angle in { 45, 135, 225, 315 } do
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.Rotation = angle
	line.Visible = false

	line.Parent = hitCentre
	table.insert(hitLines, { Frame = line, Angle = math.rad(angle) })
end

local reach = Instance.new("Frame")
reach.Name = "SilentAim"
reach.AnchorPoint = Vector2.new(0.5, 0.5)
reach.BackgroundTransparency = 1
reach.Visible = false
Instance.new("UICorner", reach).CornerRadius = UDim.new(1, 0)
local reachStroke = Instance.new("UIStroke")
reachStroke.Color = Color3.new(1, 1, 1)
reachStroke.Thickness = 1.5
reachStroke.Transparency = 0.35
reachStroke.Parent = reach
reach.Parent = hitGui


local notReady = Instance.new("Frame")
notReady.Name = "NotReady"
notReady.AnchorPoint = Vector2.new(0.5, 0.5)
notReady.BackgroundTransparency = 0.4
notReady.BorderSizePixel = 0
notReady.Visible = false
Instance.new("UICorner", notReady).CornerRadius = UDim.new(1, 0)
local notReadyStroke = Instance.new("UIStroke")
notReadyStroke.Transparency = 0.8
notReadyStroke.Parent = notReady
notReady.Parent = hitGui
local function StyleNotReady()
	local across = math.max(2, math.round(LINE_THICKNESS * PlayerSettings.Get("CrosshairSize"))) + 1
	notReady.Size = UDim2.fromOffset(across, across)
	notReady.BackgroundColor3 = PlayerSettings.Colour("CrosshairColour")
end
StyleNotReady()
PlayerSettings.Changed:Connect(StyleNotReady)

local dot = Instance.new("Frame")
dot.Name = "Dot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Visible = false
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
local dotStroke = Instance.new("UIStroke")
dotStroke.Transparency = 0.5
dotStroke.Parent = dot
dot.Parent = hitGui
local ready = true
local HIT_WHITE = Color3.fromRGB(240, 240, 240)
local HIT_RED = Color3.fromRGB(225, 55, 50)
local hitStart, hitTime, hitKill = 0, 0, false
local aimingSights = false
local lastPosition: Vector2? = nil

local spreadDegrees = 0
local shownGap = 0
local kick = 0

local shown = false
local pointer = false
local held = false
local function Refresh()
	gui.Enabled = shown and not pointer and not aimingSights and not LocalPlayer:GetAttribute("HudCovered")
		and not LocalPlayer:GetAttribute("MenuList")
	gui:SetAttribute("Wanted", gui.Enabled)
	dot.Visible = held and not shown and not LocalPlayer:GetAttribute("HudCovered") and not LocalPlayer:GetAttribute("MenuList")
	UserInputService.MouseIconEnabled = pointer or not (shown or held)
end
LocalPlayer:GetAttributeChangedSignal("HudCovered"):Connect(Refresh)
LocalPlayer:GetAttributeChangedSignal("MenuList"):Connect(Refresh)



local GuiService = game:GetService("GuiService")
local function OverButton(): boolean
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then return false end
	if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then return LocalPlayer:GetAttribute("MouseFree") == true end
	if LocalPlayer:GetAttribute("MenuOpen") or LocalPlayer:GetAttribute("PromptsCovered") then return true end
	local at = UserInputService:GetMouseLocation()
	local inset = GuiService:GetGuiInset()
	if at.Y < inset.Y then return true end
	for _, object in LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(at.X - inset.X, at.Y - inset.Y) do
		if object:IsA("GuiButton") or object:IsA("TextBox") then
			local screen = object:FindFirstAncestorOfClass("ScreenGui")
			if screen and screen.Name ~= "ProximityPrompts" then return true end
		end
	end
	return false
end


local function Held(): boolean
	local camera = workspace.CurrentCamera
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
		and (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1.5 and not LocalPlayer:GetAttribute("MouseFree")
		and (UserInputService:GetMouseLocation() - camera.ViewportSize / 2).Magnitude < 4
end


function GunCrosshair.Pointing(): boolean
	return pointer
end

function GunCrosshair.Show(visible: boolean)
	shown, pointer = visible, false
	if not visible then aimingSights = false end
	Refresh()
	kick = 0
end

function GunCrosshair.Shown(): boolean
	return shown
end


function GunCrosshair.SetAimingDownSights(aiming: boolean)
	aimingSights = aiming
	Refresh()
end

function GunCrosshair.DownSights(): boolean
	return aimingSights
end

function GunCrosshair.SetSpread(degrees: number)
	spreadDegrees = degrees
end

function GunCrosshair.SetReady(can: boolean)
	if ready == can then return end
	ready = can
	reticle.Ready(can)
end

function GunCrosshair.Kick()
	kick = 4
end


function GunCrosshair.Hit(headshot: boolean, downed: boolean?)
	hitStart, hitKill = os.clock(), downed == true
	hitTime = if hitKill then 0.55 else 0.25
	local colour = if headshot or hitKill then HIT_RED else HIT_WHITE
	local thick = if hitKill then 3 else 2
	for _, line in hitLines do
		line.Frame.BackgroundColor3 = colour
		line.Frame.Size = UDim2.fromOffset(thick, if hitKill then 11 else 7)
	end
end




local hint = UIStyle.Label("", 16, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 64),
	Size = UDim2.fromOffset(500, 20),
	TextColor3 = Color3.fromRGB(240, 100, 95), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1 })
local hintOutline = hint:FindFirstChildOfClass("UIStroke")
local OUTLINE_CLEAR = if hintOutline then hintOutline.Transparency else 1
local hintGui = Instance.new("ScreenGui")
hintGui.Name = "GunHint"
hintGui.IgnoreGuiInset = true
hintGui.ResetOnSpawn = false
hintGui.DisplayOrder = 10
hintGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
hint.Parent = hintGui
TvSize.Grow(hint, TvSize.Hud)
local hintUntil = 0

function GunCrosshair.Hint(text: string)
	hint.Text = text
	hintUntil = os.clock() + 1.4
end



local TAP_TIME = 1
GunCrosshair.LastTouch = nil :: Vector2?
GunCrosshair.ScreenPosition = nil :: Vector2?
function GunCrosshair.Tap(position: Vector2?)
	GunCrosshair.ScreenPosition = position
	if not position then return end
	task.delay(TAP_TIME, function()
		if GunCrosshair.ScreenPosition == position then GunCrosshair.ScreenPosition = nil end
	end)
end


local function Drawn(): Vector2
	local position
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		position = GunCrosshair.MousePoint()
	else
		local tap = UserInputService.PreferredInput == Enum.PreferredInput.Touch and not GunCrosshair.TouchCentred() and GunCrosshair.ScreenPosition
		position = if tap then tap + GuiService:GetGuiInset() else GunCrosshair.Middle()
	end
	return position + GunCrosshair.Offset()
end

function GunCrosshair.AimPixel(): Vector2
	return if aimingSights then GunCrosshair.Middle() else Drawn()
end

RunService.RenderStepped:Connect(function(dt)
	local hintLeft = hintUntil - os.clock()
	local fade = if hintLeft <= 0 then 1 elseif hintLeft < 0.3 then 1 - hintLeft / 0.3 else 0
	hint.TextTransparency = fade
	if hintOutline then hintOutline.Transparency = OUTLINE_CLEAR + fade * (1 - OUTLINE_CLEAR) end
	local over = shown and OverButton()
	local hold = Held()
	if over ~= pointer or hold ~= held then
		pointer, held = over, hold
		Refresh()
	end
	if dot.Visible then
		local middle = GunCrosshair.Middle()
		dot.Position = UDim2.fromOffset(middle.X, middle.Y)
	end
	reach.Visible = shown and not pointer and LocalPlayer:GetAttribute("AdminSilentAim") == true
	local ownDot = reticle.Shape == "Dot" or reticle.Shape == "Lines + dot"
	notReady.Visible = not ready and ((gui.Enabled and not ownDot) or (shown and aimingSights and not LocalPlayer:GetAttribute("HudCovered")))
	if aimingSights then
		local middle = GunCrosshair.Middle()
		notReady.Position = UDim2.fromOffset(middle.X, middle.Y)
	end
	if not gui.Enabled and not reach.Visible then return end
	kick *= math.exp(-dt * 18)
	local camera = workspace.CurrentCamera

	local radius = math.tan(math.rad(spreadDegrees)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2
	shownGap += (radius - shownGap) * (1 - math.exp(-dt * 25))

	lastPosition = Drawn()
	reticle.Place(lastPosition, shownGap + kick)
	if not aimingSights then notReady.Position = UDim2.fromOffset(lastPosition.X, lastPosition.Y) end
	if reach.Visible then
		local at = if aimingSights then GunCrosshair.Middle() else lastPosition
		local across = 2 * PlayerSettings.Get("SilentAimRadius")
		reach.Position, reach.Size = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(across, across)
	end
end)

RunService.RenderStepped:Connect(function()
	local t = (os.clock() - hitStart) / math.max(hitTime, 0.01)
	local show = t < 1
	for _, line in hitLines do line.Frame.Visible = show end
	if not show then return end
	local at = if aimingSights or not lastPosition then GunCrosshair.Middle() else lastPosition
	hitCentre.Position = UDim2.fromOffset(at.X, at.Y)

	local pop = math.min(t * hitTime / 0.06, 1)
	local radius = (if hitKill then 11 else 8) + 3 * pop
	local fade = math.clamp((t - 0.35) / 0.65, 0, 1)
	for _, line in hitLines do
		line.Frame.Position = UDim2.fromOffset(math.sin(line.Angle) * radius, -math.cos(line.Angle) * radius)
		line.Frame.BackgroundTransparency = fade
	end
end)

return GunCrosshair
