

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local ScreenFlow = {}

local fadeGui = Instance.new("ScreenGui")
fadeGui.Name = "ScreenFade"
fadeGui.ScreenInsets = Enum.ScreenInsets.None
fadeGui.ResetOnSpawn = false
fadeGui.DisplayOrder = 90
fadeGui.Parent = PlayerGui
local black = Instance.new("Frame")
black.BackgroundColor3 = Color3.new(0, 0, 0)
black.BorderSizePixel = 0
black.Size = UDim2.fromScale(1, 1)
black.BackgroundTransparency = 1
black.Parent = fadeGui


function ScreenFlow.Fade(on: boolean, seconds: number?)
	local tween = TweenService:Create(black, TweenInfo.new(seconds or 0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = if on then 0 else 1 })
	tween:Play()
	tween.Completed:Wait()
end
function ScreenFlow.SetBlack(on: boolean)
	black.BackgroundTransparency = if on then 0 else 1
end



local holds, hidden, keep = {}, {}, {}
local FLOW_SCREENS = { JoinCover = true, CharacterCreator = true, MainMenu = true, LoadingScreen = true, ProximityPrompts = true, Notifications = true, Announcement = true, WarningText = true }
local function HideAll()
	for _, child in PlayerGui:GetChildren() do
		if child:IsA("ScreenGui") and child.Enabled and not keep[child] and child ~= fadeGui and not FLOW_SCREENS[child.Name] then
			child.Enabled = false
			hidden[child] = true
		end
	end
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end
task.spawn(function()
	while true do
		if next(holds) then HideAll() end
		task.wait(0.5)
	end
end)

local hudBack = Instance.new("BindableEvent")
ScreenFlow.HudBack = hudBack.Event
function ScreenFlow.HoldHud(key: any, on: boolean, ownGui: ScreenGui?)
	if ownGui then keep[ownGui] = on or nil end
	holds[key] = if on then true else nil
	if on then
		HideAll()
	elseif not next(holds) then
		for gui in hidden do
			if gui.Parent and gui:GetAttribute("Wanted") ~= false then gui.Enabled = true end
		end
		hidden = {}
		hudBack:Fire()
	end
end


function ScreenFlow.Held(): boolean
	return next(holds) ~= nil
end



function ScreenFlow.TurnCamera(view: CFrame)
	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = view
	Camera.CameraType = Enum.CameraType.Custom
end



local BACK, UP = 12, 4
function ScreenFlow.BehindView(root: BasePart): CFrame?
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return nil end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	local first: CFrame? = nil
	for _, degrees in { 0, 40, -40, 70, -70 } do
		local from = root.Position - CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(look.Unit) * BACK + Vector3.new(0, UP, 0)
		local view = CFrame.lookAt(from, root.Position)
		if not workspace:Raycast(root.Position, from - root.Position, params) then return view end
		first = first or view
	end
	return first
end



function ScreenFlow.DefaultView(root: BasePart, humanoid: Humanoid): CFrame
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	Camera.CameraSubject = humanoid
	ScreenFlow.TurnCamera(CFrame.lookAt(root.Position - look * 12 + Vector3.new(0, 4, 0), root.Position))

	local thread, view = coroutine.running(), CFrame.identity
	RunService:BindToRenderStep("DefaultView", Enum.RenderPriority.Camera.Value + 1, function()
		RunService:UnbindFromRenderStep("DefaultView")
		view = Camera.CFrame - root.Position
		Camera.CameraType = Enum.CameraType.Scriptable
		task.spawn(thread)
	end)
	coroutine.yield()
	return view
end

return ScreenFlow
