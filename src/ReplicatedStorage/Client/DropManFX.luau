--!strict



local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DropManFX = {}

local PASSES = 0.6
local LATE = 1

type Go = { Root: BasePart, From: CFrame, To: CFrame, Began: number, Lasts: number }
type Pass = { Weld: Weld, Torso: BasePart, From: CFrame, To: CFrame, Began: number }
local going: { [Instance]: Go } = {}
local passing: { [Instance]: Pass } = {}
local stepping: RBXScriptConnection? = nil

local function Smooth(t: number): number return t * t * (3 - 2 * t) end

local function Step()
	local now = os.clock()
	for model, go in going do
		local t = math.clamp((now - go.Began) / go.Lasts, 0, 1)
		go.Root.CFrame = go.From:Lerp(go.To, t)
		if t >= 1 or not model:IsDescendantOf(workspace) then going[model] = nil end
	end
	for box, pass in passing do
		local t = math.clamp((now - pass.Began) / PASSES, 0, 1)
		pass.Weld.C0 = pass.Torso.CFrame:ToObjectSpace(pass.From):Lerp(pass.To, Smooth(t))
		if t >= 1 or not box:IsDescendantOf(workspace) then passing[box] = nil end
	end
	if next(going) == nil and next(passing) == nil and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end
local function Wake()
	if not stepping then stepping = RunService.PreSimulation:Connect(Step) end
end

local function News(at: any): boolean return type(at) == "number" and workspace:GetServerTimeNow() - at < LATE end

local function Moved(model: Instance)
	local root = model:FindFirstChild("HumanoidRootPart")
	local to, lasts = model:GetAttribute("MoveTo"), model:GetAttribute("MoveFor")
	if not root or not root:IsA("BasePart") or typeof(to) ~= "CFrame" or type(lasts) ~= "number" or not News(model:GetAttribute("MoveAt")) then return end
	going[model] = { Root = root, From = root.CFrame, To = to, Began = os.clock(), Lasts = lasts }
	Wake()
end

local function Boxed(box: Instance)
	local weld = box:FindFirstChildOfClass("Weld")
	local from = box:GetAttribute("From")
	if not weld or not weld.Part0 or typeof(from) ~= "CFrame" or not News(box:GetAttribute("At")) then return end
	passing[box] = { Weld = weld, Torso = weld.Part0, From = from, To = weld.C0, Began = os.clock() }
	Wake()
	Step()
end

function DropManFX.Start()
	local function Man(model: Instance)
		if model:IsDescendantOf(workspace) then model:GetAttributeChangedSignal("MoveAt"):Connect(function() Moved(model) end) end
	end
	local tags: { [string]: (thing: Instance) -> () } = { DropMan = Man, DropBox = Boxed }
	for tag, act in tags do
		CollectionService:GetInstanceAddedSignal(tag):Connect(act)
		for _, thing in CollectionService:GetTagged(tag) do act(thing) end
	end
end

return DropManFX
