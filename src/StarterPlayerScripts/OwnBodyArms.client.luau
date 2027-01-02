--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IsFirstPerson = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("IsFirstPerson"))

local LocalPlayer = Players.LocalPlayer
local BEHIND = CFrame.new(0, -1.8, 4)
local NECK = CFrame.new(0, 1.5, 0)
local HIPS = { ["Left Leg"] = CFrame.new(-0.5, -2, 0), ["Right Leg"] = CFrame.new(0.5, -2, 0), Head = NECK }
local PIECES = 16

type Piece = { Part: BasePart, Limb: string, Rest: CFrame, Near: Vector3 }
local LOOK_AGAIN = 0.5
local shown: { Of: Model, Body: Model, Pieces: { Piece }, Size: number, Count: number, At: number }? = nil

local function Drop()
	if shown then shown.Body:Destroy() end
	shown = nil
end

local function Make(worn: Model, size: number)
	Drop()
	local body = worn:Clone()
	local pieces: { Piece } = {}
	for _, thing in body:GetDescendants() do
		if thing:IsA("BasePart") then
			thing.CastShadow, thing.CollisionGroup, thing.LocalTransparencyModifier = false, "Viewmodel", 0

			local weld = thing:FindFirstChild("OnLimb")
			local real = weld and worn:FindFirstChild(thing.Name)
			local from = real and real:FindFirstChild("OnLimb")
			local limb = from and from:IsA("Weld") and from.Part0
			if weld and limb then
				table.insert(pieces, { Part = thing, Limb = limb.Name, Rest = weld:GetAttribute("Rest") :: any, Near = (weld:GetAttribute("Near") or Vector3.zero) :: any })
				weld:Destroy()
				thing.Anchored = true
			end
		elseif thing:IsA("Decal") then
			thing.LocalTransparencyModifier = 0
		end
	end
	if size ~= 1 then body:ScaleTo(size) end
	body.Name = "OwnArms"
	body.Parent = workspace.CurrentCamera
	shown = { Of = worn, Body = body, Pieces = pieces, Size = size, Count = #worn:GetDescendants(), At = os.clock() }
end

local function Smaller(at: CFrame, size: number): CFrame
	return at.Rotation + at.Position * size
end


RunService:BindToRenderStep("OwnBodyArms", Enum.RenderPriority.Camera.Value + 4, function()
	local character = LocalPlayer.Character
	local worn = character and character:FindFirstChild("OwnBody")
	local camera = workspace.CurrentCamera
	if not character or not worn or not worn:IsA("Model") or not character:FindFirstChildOfClass("Tool") or not IsFirstPerson(character) then Drop() return end
	local gun = camera:FindFirstChild("Viewmodel")
	local from = gun or character
	local left: any, right: any = from:FindFirstChild("Left Arm"), from:FindFirstChild("Right Arm")
	if not left or not right then Drop() return end

	if not gun and (character:FindFirstChildOfClass("Tool") :: Tool):HasTag("Gun") then Drop() return end
	local size = if gun then left.Size.X else 1
	if shown and shown.Of == worn and os.clock() - shown.At > LOOK_AGAIN then
		shown.At = os.clock()
		if shown.Count ~= #worn:GetDescendants() or #shown.Pieces < PIECES then Drop() end
	end
	if not shown or shown.Of ~= worn or math.abs(shown.Size - size) > 0.01 then Make(worn, size) end
	if gun then left.LocalTransparencyModifier, right.LocalTransparencyModifier = 1, 1 end
	local root = camera.CFrame * Smaller(BEHIND, size)
	for _, piece in (shown :: any).Pieces do
		local arm = if piece.Limb == "Left Arm" then left elseif piece.Limb == "Right Arm" then right else nil
		if arm then

			piece.Part.CFrame = arm.CFrame * CFrame.new(0, size - arm.Size.Y / 2, 0)
				* Smaller(CFrame.new(piece.Near) * piece.Rest, size)
		else
			piece.Part.CFrame = root * Smaller((HIPS[piece.Limb] or CFrame.identity) * piece.Rest, size)
		end
	end
end)
