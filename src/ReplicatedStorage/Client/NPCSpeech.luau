--!strict


local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local TopStack = require(script.Parent:WaitForChild("TopStack"))

local NPCSpeech = {}

local FORWARD = 2
local OWN_LOWER = 4.4
local OWN_NEARER = 2.5
local LOWER = 0.6
local NEARER, MOST = 0.25, 4
local SEEN_NEARER, SEEN_MOST = 0.5, 14
local LOOK = 0.25

local ROBLOX_ABOVE = 1
local LINE, ROOM, LETTERS = 18, 22, 34
local GAP = 4

local said: { [BasePart]: number } = {}
local answers: { [BasePart]: boolean } = {}



local function Place(model: Model, head: BasePart, root: BasePart): CFrame
	local up = root.CFrame:PointToObjectSpace(head.Position).Y
	if model ~= Players.LocalPlayer.Character then return CFrame.new(0, up - LOWER, -FORWARD) end
	local eye = workspace.CurrentCamera.CFrame.Position
	if (eye - head.Position).Magnitude < 1.5 then return CFrame.new(-2.2, up - 1.6, -3) end
	local side = root.CFrame:PointToObjectSpace(eye) * Vector3.new(1, 0, 1)
	if not (side.Magnitude > 0.1) then return CFrame.new(0, up - OWN_LOWER, OWN_NEARER) end
	side = side.Unit * OWN_NEARER
	return CFrame.new(side.X, up - OWN_LOWER, side.Z)
end


local function Mouth(model: Model, head: BasePart): BasePart
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return head end
	local offset = Place(model, head, root)
	local old = model:FindFirstChild("SpeechAt")
	if old and old:IsA("BasePart") then
		local weld = old:FindFirstChildOfClass("Weld")
		if weld and model == Players.LocalPlayer.Character then weld.C0 = offset end
		return old
	end
	local part = Instance.new("Part")
	part.Name = "SpeechAt"
	part.Size = head.Size
	part.Transparency = 1
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Massless = true
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = root, part, offset
	weld.Parent = part
	part.Parent = model
	return part
end


function NPCSpeech.Above(part: BasePart): number
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	return part.Size.Y / 2 + ROBLOX_ABOVE + (if bubbles then bubbles.VerticalStudsOffset else 0)
end



local function Hidden(head: BasePart, tip: Vector3, tall: number): number
	local camera = workspace.CurrentCamera
	local inset = GuiService:GetGuiInset().Y
	local face, seen = camera:WorldToViewportPoint(head.Position)
	local aside = answers[head] or Players.LocalPlayer:GetAttribute("PromptsCovered")
	local low = TopStack.Fixed()
	if not seen or face.Y - inset < low then return 0 end
	if not aside then low = math.max(low, TopStack.Low(tip.X - 150, tip.X + 150)) end
	return math.max(low + GAP + tall - (tip.Y - inset), 0)
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
local function Sees(model: Model, head: BasePart): boolean
	local from = workspace.CurrentCamera.CFrame.Position
	sight.FilterDescendantsInstances = { model, Players.LocalPlayer.Character or model }
	return workspace:Raycast(from, head.Position - from, sight) == nil
end



local function HoldClear(model: Model, head: BasePart, at: number, text: string)
	local root, part = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("SpeechAt")
	local weld = part and part:FindFirstChildOfClass("Weld")
	if model == Players.LocalPlayer.Character or not weld or not root or not root:IsA("BasePart") then return end
	local rest = (weld:GetAttribute("Rest") or weld.C0) :: CFrame
	weld:SetAttribute("Rest", rest)
	local tall = ROOM + LINE * math.ceil((utf8.len(text) or #text) / LETTERS)
	local sees, looked = false, -math.huge
	local hold: RBXScriptConnection
	hold = RunService.PreRender:Connect(function()
		if said[head] ~= at or not weld.Parent then
			hold:Disconnect()
			if not said[head] then weld.C0 = rest end
			return
		end
		local spot = root.CFrame * rest
		local camera = workspace.CurrentCamera
		local off = camera.CFrame.Position - spot.Position
		local far = off.Magnitude
		if far < 0.1 then return end
		if os.clock() - looked > LOOK then sees, looked = Sees(model, head), os.clock() end
		spot += off / far * (if sees then math.min(far * SEEN_NEARER, SEEN_MOST) else math.min(far * NEARER, MOST))
		local tip = camera:WorldToViewportPoint(spot.Position + Vector3.yAxis * NPCSpeech.Above(part :: BasePart))
		local down = if tip.Z > 0 then Hidden(head, tip, tall) else 0
		if down > 0 then
			spot -= camera.CFrame.UpVector * (down * 2 * tip.Z * math.tan(math.rad(camera.FieldOfView / 2)) / camera.ViewportSize.Y)
		end
		weld.C0 = root.CFrame:ToObjectSpace(spot)
	end)
end


function NPCSpeech.Say(model: Model, text: string, answer: boolean?)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	TextChatService:DisplayBubble(Mouth(model, head), text)
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	local at = os.clock()
	said[head], answers[head] = at, answer
	HoldClear(model, head, at, text)

	local tag = head:FindFirstChild("NameTag")
	if tag and tag:IsA("BillboardGui") then tag.Enabled = false else tag = nil end
	task.delay(if bubbles then bubbles.BubbleDuration else 15, function()
		if said[head] ~= at then return end
		said[head], answers[head] = nil, nil
		if tag then (tag :: BillboardGui).Enabled = true end
	end)
end


function NPCSpeech.Heads(answering: boolean?): { BasePart }
	local heads = {}
	for head in said do
		if not answering or answers[head] then table.insert(heads, head) end
	end
	return heads
end

function NPCSpeech.Listen()
	local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("NPCSay") :: RemoteEvent
	remote.OnClientEvent:Connect(function(model: Model?, text: string)
		if model then NPCSpeech.Say(model, text) end
	end)
end

return NPCSpeech
