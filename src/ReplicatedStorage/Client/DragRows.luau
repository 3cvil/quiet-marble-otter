





local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))

local DragRows = {}

local EDGE, SPEED = 26, 420
local SLIDE = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GRIP = 34
local GRIP_TOUCH = 44

local HELD = Color3.fromRGB(58, 58, 64)

local function Back(box: GuiObject): Frame
	local back = Instance.new("Frame")
	back.Name, back.ZIndex, back.Size, back.BackgroundColor3, back.BorderSizePixel = "Held", 0, UDim2.fromScale(1, 1), HELD, 0
	back:SetAttribute("KeepColour", true)
	local corner = box:FindFirstChildOfClass("UICorner")
	if corner then corner:Clone().Parent = back end
	back.Parent = box
	return back
end

type Row = { Key: string, Box: GuiObject }


function DragRows.Grip(box: GuiObject, touch: boolean): TextButton
	local grip = Instance.new("TextButton")
	grip.Name, grip.Text, grip.BackgroundTransparency, grip.AutoButtonColor = "Grip", "", 1, false
	grip.AnchorPoint, grip.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	grip.Size, grip.ZIndex = UDim2.new(0, if touch then GRIP_TOUCH else GRIP, 1, 0), 2
	for i = 0, 5 do
		local dot = Instance.new("Frame")
		dot.Name, dot.BorderSizePixel, dot.BackgroundColor3, dot.ZIndex = "Dot", 0, Color3.new(1, 1, 1), 2
		dot.Position, dot.Size = UDim2.new(0.5, (i % 2) * 7 - 5, 0.5, (i // 2) * 7 - 9), UDim2.fromOffset(4, 4)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = dot
		dot.Parent = grip
	end
	grip.Parent = box
	return grip
end

function DragRows.New(list: ScrollingFrame, pitch: number, moved: (string, number) -> ())
	local rows: { Row } = {}
	local held: { Row: Row, Touch: InputObject?, Y: number, Grab: number, From: number, Back: Frame }?
	local links: { RBXScriptConnection } = {}

	local function Lay(now: boolean?)
		for i, row in rows do
			if held and held.Row == row then continue end
			local goal = UDim2.fromOffset(0, (i - 1) * pitch)
			if now or GuiService.ReducedMotionEnabled then row.Box.Position = goal else TweenService:Create(row.Box, SLIDE, { Position = goal }):Play() end
		end
	end
	local function Shift(row: Row, to: number)
		table.remove(rows, table.find(rows, row) :: number)
		table.insert(rows, to, row)
		Lay()
	end
	local function LetGo()
		local was = held
		if not was then return end
		held = nil
		list.ScrollingEnabled = true
		was.Row.Box.ZIndex = 1
		was.Back:Destroy()
		DragCursor.Grab(list, false)
		Lay()
		local at = table.find(rows, was.Row) :: number
		if at ~= was.From then moved(was.Row.Key, at) end
	end

	table.insert(links, UserInputService.InputChanged:Connect(function(input)
		if held and (input == held.Touch or not held.Touch and input.UserInputType == Enum.UserInputType.MouseMovement) then held.Y = input.Position.Y end
	end))
	table.insert(links, UserInputService.InputEnded:Connect(function(input)
		if held and (input == held.Touch or not held.Touch and input.UserInputType == Enum.UserInputType.MouseButton1) then LetGo() end
	end))
	table.insert(links, RunService.RenderStepped:Connect(function(dt)
		local now = held
		if not now then return end
		local inside, height, times = now.Y - list.AbsolutePosition.Y, list.AbsoluteSize.Y, TvSize.Inside(list)
		local push = if inside < EDGE then -1 elseif inside > height - EDGE then 1 else 0
		if push ~= 0 then
			list.CanvasPosition = Vector2.new(0, math.clamp(list.CanvasPosition.Y + push * SPEED * dt, 0, math.max(0, #rows * pitch * times - height)))
		end
		local y = math.clamp((inside - now.Grab + list.CanvasPosition.Y) / times, 0, (#rows - 1) * pitch)
		now.Row.Box.Position = UDim2.fromOffset(0, y)
		local to = math.round(y / pitch) + 1
		if rows[to] ~= now.Row then Shift(now.Row, to) end
	end))

	return {
		Add = function(key: string, box: GuiObject, grip: GuiButton?)
			local row = { Key = key, Box = box }
			table.insert(rows, row)
			list.CanvasSize = UDim2.fromOffset(0, #rows * pitch)
			Lay(true)
			if not grip then return end
			grip.InputBegan:Connect(function(input)
				if input.UserInputState ~= Enum.UserInputState.Begin then return end
				local finger = input.UserInputType == Enum.UserInputType.Touch
				if held or not (finger or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
				list.ScrollingEnabled = false
				held = { Row = row, Touch = if finger then input else nil, Y = input.Position.Y, Grab = input.Position.Y - box.AbsolutePosition.Y, From = table.find(rows, row) :: number, Back = Back(box) }
				box.ZIndex = 3
				DragCursor.Grab(list, true)
			end)
			grip.Activated:Connect(function(input)
				if held or input.UserInputType.Name:sub(1, 7) ~= "Gamepad" then return end
				local at = table.find(rows, row) :: number
				local to = if at == 1 then #rows else at - 1
				if to == at then return end
				Shift(row, to)
				moved(key, to)
			end)
			if not UserInputService.TouchEnabled then DragCursor.Watch(grip) end
		end,
		Clear = function()
			LetGo()
			for _, link in links do link:Disconnect() end
			table.clear(links)
			DragCursor.Clear(list)
		end,
	}
end

return DragRows
