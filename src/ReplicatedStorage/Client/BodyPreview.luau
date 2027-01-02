--!strict






local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local BodyShape = require(ReplicatedStorage:WaitForChild("BodyShape"))
local Options = require(ReplicatedStorage:WaitForChild("CharacterOptions"))
local Outfits = require(ReplicatedStorage:WaitForChild("Outfits"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Wearables = require(ReplicatedStorage:WaitForChild("Wearables"))

local FIELD_OF_VIEW = 30
local SWING, SWING_SPEED = 0.6, 0.9
local STICK_SPEED = 3



type Shot = { X: number, Y: number, Wide: number, High: number, Front: number? }
local HEAD: Shot = { X = 0, Y = 4.6, Wide = 2.6, High = 3.2 }
local HAIR: Shot = { X = 0, Y = 4.6, Wide = 2.1, High = 3.2 }
local CHEST: Shot = { X = 0, Y = 3.2, Wide = 4.3, High = 4.2 }
local BODY: Shot = { X = 0, Y = 2.75, Wide = 4.4, High = 6.8 }
local SHOTS: { [string]: Shot } = {
	Hat = HEAD, Mask = HEAD, Ear = HEAD, Audio = HEAD, Glasses = HEAD, Grill = HEAD, Hair = HAIR, HairColour = HAIR, FacialHair = HAIR, Face = HEAD,
	Shirt = CHEST, Neck = CHEST, Vest = CHEST, Bag = CHEST, Belt = CHEST,
	Shoes = { X = 0, Y = 0.9, Wide = 3, High = 2.6 },
	Watch = { X = -1.5, Y = 2.4, Wide = 1.8, High = 2, Front = -1 },
}

local FIELDS = {}
for key in Options.Fields do table.insert(FIELDS, key) end
table.sort(FIELDS)
local function Key(look): string
	local parts = {}
	for _, key in FIELDS do table.insert(parts, tostring(look[key])) end
	return table.concat(parts, "|")
end

local function Make(look): Model
	local model = Players:CreateHumanoidModelFromDescriptionAsync(BodyShape.Description(look), Enum.HumanoidRigType.R6)
	for _, object in model:GetDescendants() do
		if object:IsA("LuaSourceContainer") then object:Destroy() end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType, humanoid.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	(model:FindFirstChild("HumanoidRootPart") :: BasePart).Anchored = true
	return model
end

local function Dress(model: Model, look: any)
	Wearables.Dress(model, Outfits.WearableItems(look), (Options.Get("Head", look.Head, true) :: any).Scale)
	BodyShape.Fit(model, look)
end

local BodyPreview = { Make = Make, Dress = Dress }

export type Preview = { View: ViewportFrame, Show: (look: any, slot: string?) -> (), Clear: () -> () }

function BodyPreview.new(props: { [string]: any }): Preview
	local view: ViewportFrame = UIStyle.Make("ViewportFrame", { BackgroundColor3 = Color3.fromRGB(56, 60, 66), BorderSizePixel = 0,
		Ambient = Color3.fromRGB(150, 150, 155), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.5, -0.7, -1), Active = true },
		{ UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, UIStyle.Current().Row.Corner) }) })
	view:SetAttribute("KeepColour", true)
	for key, value in props do (view :: any)[key] = value end
	local camera = UIStyle.Make("Camera", { FieldOfView = FIELD_OF_VIEW, Parent = view })
	view.CurrentCamera = camera
	local world = UIStyle.Make("WorldModel", { Parent = view })

	local wanted: any = nil
	local built: string? = nil
	local body: any = nil
	local building = false
	local tall = 1
	local shot, front = BODY, 0
	local clock, spin = 0, 0
	local turned: number? = nil
	local dragFrom: number? = nil
	local step: RBXScriptConnection? = nil

	local function Angle(): number return turned or front + math.sin(clock * SWING_SPEED) * SWING end
	local function Aim()
		local size = view.AbsoluteSize
		local shape = if size.X > 0 and size.Y > 0 then size.X / size.Y else 1
		local high = math.max(shot.High, shot.Wide / shape)
		local away = high / 2 / math.tan(math.rad(FIELD_OF_VIEW / 2)) + 1
		local down = if shot.Y == HEAD.Y then (high - shot.High) * 0.42 else 0
		local at = Vector3.new(shot.X, shot.Y - down, 0) * tall
		camera.CFrame = CFrame.lookAt(at - Vector3.new(0, 0, away * tall), at)
	end
	local function Turn()
		local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then root.CFrame = CFrame.new(shot.X * tall, 3 * tall, 0) * CFrame.Angles(0, Angle(), 0) * CFrame.new(-shot.X * tall, 0, 0) end
	end
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(Aim)


	local function Build()
		if building then return end
		building = true
		local failed = 0
		while wanted and wanted.Key ~= built do
			local want = wanted
			local ok, made = pcall(Make, want.Look)
			if not ok then
				failed += 1
				if failed >= 3 then
					warn("Preview failed:", made)
					break
				end
				task.wait(1)
				continue
			end
			local model = made :: Model
			if not wanted then
				model:Destroy()
				break
			end
			local shown, problem = pcall(function()
				model.Parent = world
				Dress(model, want.Look)
			end)
			if not shown then warn("Preview failed:", problem) end
			if body then body:Destroy() end
			body, built = model, want.Key
			tall = model:GetScale()
			Aim()
			Turn()
		end
		building = false
	end

	view.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragFrom = input.Position.X end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not wanted then return end
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			spin = if math.abs(input.Position.X) > 0.25 then input.Position.X else 0
		elseif dragFrom and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			turned = Angle() + (input.Position.X - dragFrom) * 0.012
			dragFrom = input.Position.X
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragFrom = nil end
	end)

	local preview = { View = view }
	function preview.Show(look: any, slot: string?)
		local item = if slot then Outfits.Get(look[slot]) else nil
		local suit = item and item.Suit
		local newShot = if suit then BODY else SHOTS[slot or ""] or BODY
		local newFront = if item and item.Field == "BackAccessory" and not suit then math.pi else newShot.Front or 0
		if newShot ~= shot or newFront ~= front then shot, front, turned, clock = newShot, newFront, nil, 0 end
		wanted = { Look = table.clone(look), Key = Key(look) }
		Aim()
		step = step or RunService.PreRender:Connect(function(dt)
			clock += dt
			if spin ~= 0 then turned = Angle() + spin * STICK_SPEED * dt end
			Turn()
		end)
		task.spawn(Build)
	end
	function preview.Clear()
		wanted, built, turned, dragFrom, spin, clock = nil, nil, nil, nil, 0, 0
		shot, front = BODY, 0
		if step then step:Disconnect() end
		step = nil
		if body then body:Destroy() end
		body = nil
	end
	return preview
end

return BodyPreview
