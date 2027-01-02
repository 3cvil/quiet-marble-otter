--!strict



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ScreenGrade = require(script.Parent:WaitForChild("ScreenGrade"))

local GOLD = Color3.fromRGB(255, 205, 90)
local NOTE = "rbxassetid://91088156791160"
local STREET: ScreenGrade.Look = { Tint = Color3.fromRGB(255, 222, 150), Brightness = 0.05, Saturation = 0.1 }
local WIDE = 50
local FALL, SLOWEST, DRAG = 26, 5.5, 2.2
local LIES = 3.2

local Celebrate = {}

local function Tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, delay: number?)
	TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0), goal):Play()
end

local function Part(size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Size, part.Parent = size, parent
	return part
end


local function Standing(): (Vector3?, RaycastParams?)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or humanoid.SeatPart then return nil, nil end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	return root.Position, params
end

function Celebrate.Ring()
	local at, params = Standing()
	if not at or GuiService.ReducedMotionEnabled then return end
	local ground = workspace:Raycast(at, Vector3.new(0, -12, 0), params)
	if not ground then return end
	local part = Part(Vector3.new(WIDE, 0.05, WIDE), workspace.CurrentCamera)
	part.Name, part.Transparency = "Ring", 1
	part.CFrame = CFrame.new(ground.Position + ground.Normal * 0.12) * CFrame.fromRotationBetweenVectors(Vector3.yAxis, ground.Normal)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.CanvasSize = Enum.NormalId.Top, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(1000, 1000)
	gui.LightInfluence, gui.Brightness, gui.Parent = 0, 2, part
	for i = 0, 1 do
		local ring = Instance.new("Frame")
		ring.BackgroundTransparency, ring.AnchorPoint = 1, Vector2.new(0.5, 0.5)
		ring.Size, ring.Position, ring.Parent = UDim2.fromScale(0.03, 0.03), UDim2.fromScale(0.5, 0.5), gui
		local round, line = Instance.new("UICorner"), Instance.new("UIStroke")
		round.CornerRadius, round.Parent = UDim.new(1, 0), ring
		line.Color, line.Thickness, line.Parent = GOLD, 16 - i * 10, ring
		Tween(ring, 1.1, { Size = UDim2.fromScale(0.96 - i * 0.25, 0.96 - i * 0.25) }, Enum.EasingStyle.Quart, i * 0.12)
		Tween(line, 1.1, { Transparency = 1, Thickness = 1 }, nil, i * 0.12)
	end
	task.delay(1.4, part.Destroy, part)
end

type Note = { Part: Part, At: Vector3, Move: Vector3, Yaw: number, Spin: number, Start: number, Down: boolean }

function Celebrate.Cash()
	local from, params = Standing()
	if not from or GuiService.ReducedMotionEnabled then return end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Notes", workspace.CurrentCamera
	local notes: { Note } = {}
	for i = 1, if UserInputService.TouchEnabled then 20 else 34 do
		local part = Part(Vector3.new(0.95, 0.02, 0.41), folder)
		part.Color, part.Material = Color3.fromRGB(214, 216, 196), Enum.Material.SmoothPlastic
		for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
			local decal = Instance.new("Decal")
			decal.Texture, decal.Face, decal.Parent = NOTE, face, part
		end
		local yaw, out = math.random() * 2 * math.pi, 13 * (0.4 + math.random())
		notes[i] = { Part = part, At = from - Vector3.yAxis, Move = Vector3.new(math.cos(yaw) * out, 17 * (0.6 + math.random() * 0.6), math.sin(yaw) * out),
			Yaw = yaw, Spin = 3 + math.random() * 5, Start = math.random() * 6, Down = false }
	end
	local began = os.clock()
	local moving: RBXScriptConnection
	moving = RunService.PreRender:Connect(function(dt)
		local t = os.clock() - began
		dt = math.min(dt, 0.05)
		local parts, places = {}, {}
		for _, note in notes do
			if note.Down then continue end
			local slow = math.exp(-DRAG * dt)
			note.Move = Vector3.new(note.Move.X * slow, math.max(note.Move.Y - FALL * dt, -SLOWEST), note.Move.Z * slow)
			local step = note.Move * dt
			if t > 0.6 then step += Vector3.new(math.sin(t * 3 + note.Start), 0, math.cos(t * 2.4 + note.Start)) * 1.6 * dt end
			local hit = workspace:Raycast(note.At, step * 1.05, params)
			if hit and hit.Normal.Y > 0.5 then
				note.Down, note.At = true, hit.Position + hit.Normal * 0.03
				table.insert(places, CFrame.new(note.At) * CFrame.fromRotationBetweenVectors(Vector3.yAxis, hit.Normal) * CFrame.Angles(0, note.Yaw, 0))
			else
				if hit then
					note.Move = Vector3.new(0, math.min(note.Move.Y, 0), 0)
				else
					note.At += step
				end
				table.insert(places, CFrame.new(note.At) * CFrame.Angles(math.sin(t * note.Spin + note.Start) * 1.1, note.Yaw + t * note.Spin * 0.4, math.cos(t * note.Spin * 0.8 + note.Start) * 1.1))
			end
			table.insert(parts, note.Part)
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
		if t < LIES then return end
		moving:Disconnect()
		for _, note in notes do
			Tween(note.Part, 0.5, { Transparency = 1 })
			for _, decal in note.Part:GetChildren() do Tween(decal, 0.5, { Transparency = 1 }) end
		end
		task.delay(0.6, folder.Destroy, folder)
	end)
end


function Celebrate.Gold(gui: ScreenGui)
	if GuiService.ReducedMotionEnabled then return end
	ScreenGrade.Pulse("Gold", STREET, 1, 0.25, 1.3)
	for _, edge in { { 0, 0.5, 0.13, 1, 0 }, { 1, 0.5, 0.13, 1, 180 }, { 0.5, 0, 1, 0.16, 90 }, { 0.5, 1, 1, 0.16, 270 } } do
		local light = Instance.new("Frame")
		light.Name, light.BorderSizePixel, light.Active = "Edge", 0, false
		light.BackgroundColor3, light.BackgroundTransparency, light.AnchorPoint = GOLD, 1, Vector2.new(edge[1], edge[2])
		light.Position, light.Size = UDim2.fromScale(edge[1], edge[2]), UDim2.fromScale(edge[3], edge[4])
		local fade = Instance.new("UIGradient")
		fade.Rotation, fade.Parent = edge[5], light
		fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.4, 0.75), NumberSequenceKeypoint.new(1, 1) })
		light.Parent = gui
		Tween(light, 0.2, { BackgroundTransparency = 0 })
		Tween(light, 1.1, { BackgroundTransparency = 1 }, nil, 0.45)
		task.delay(1.7, light.Destroy, light)
	end
end

return Celebrate
