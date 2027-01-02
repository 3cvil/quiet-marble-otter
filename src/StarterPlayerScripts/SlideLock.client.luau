


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))

local LocalPlayer = Players.LocalPlayer

local TRAVEL = 0.22
local CYCLE = 0.09
local OPENED, HELD = 0.18, 0.6
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local IdleActs = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("IdleActs"))
local LAST = 0.5
local LET_GO = 1
local RANGE = 120
local DRAWN = 0.4
local LEVER_SWING = math.rad(55)

local Tracked = {}

local function IsLocal(tool: Tool): boolean
	return LocalPlayer.Character ~= nil and tool.Parent == LocalPlayer.Character
end

local function Track(tool: Instance)
	if not tool:IsA("Tool") or Tracked[tool] then return end
	if tool:IsDescendantOf(ReplicatedStorage) then return end
	local entry = { ShotAt = 0, Cycle = CYCLE, Last = false, Shown = -1, OutAt = os.clock(), Worked = GunTiming.Cycle(tool) ~= nil, Kind = GunTiming.RackKind(tool) }
	Tracked[tool] = entry

	local function Shot()
		local now = os.clock()
		local ammo = tool:FindFirstChild("Ammo")
		entry.Cycle = math.clamp(0.9 * (now - entry.ShotAt), 0.03, CYCLE)
		entry.Last = IsLocal(tool) and ammo ~= nil and ammo:IsA("IntValue") and ammo.Value <= 1 and not GunTiming.NoChamber(tool)
		entry.ShotAt = now
	end
	local links = {}
	entry.Links = links
	links[1] = tool.AncestryChanged:Connect(function() if tool:IsDescendantOf(workspace) then entry.OutAt = os.clock() end end)
	links[2] = tool:GetAttributeChangedSignal("ShotCount"):Connect(function() if not IsLocal(tool) then Shot() end end)
	links[3] = tool:GetAttributeChangedSignal("LocalShot"):Connect(Shot)


	local function Racked(mine: boolean)
		local ends = tool:GetAttribute(if mine then "LocalRackEnd" else "RackEnd")
		local ammo = tool:FindFirstChild("Ammo", true)
		if IsLocal(tool) ~= mine or type(ends) ~= "number" then return end
		if entry.Worked and os.clock() - entry.ShotAt < 0.6 then return end
		if os.clock() - entry.OutAt < DRAWN then return end
		if tool:GetAttribute("Chambered") ~= true or (ammo and ammo:IsA("IntValue") and ammo.Value < 1) then return end
		task.delay(math.max(0, ends - workspace:GetServerTimeNow() - GunTiming.RACK * (1 - GunTiming.Marks[entry.Kind].Back)), function()
			if tool.Parent and tool:IsDescendantOf(workspace) then GunFX.EjectCasing(tool, true) end
		end)
	end
	links[4] = tool:GetAttributeChangedSignal("RackEnd"):Connect(function() Racked(false) end)
	links[5] = tool:GetAttributeChangedSignal("LocalRackEnd"):Connect(function() Racked(true) end)
end


local function FindMotor(tool: Tool, entry): Motor6D?
	if entry.Motor then return entry.Motor end
	if entry.NoSlide then return nil end
	local handle = tool:FindFirstChild("Handle")
	local motor = handle and handle:FindFirstChild("Slide")
	if not (motor and motor:IsA("Motor6D")) then
		entry.NoSlide = handle ~= nil
		return nil
	end
	if not motor.Part1 then return nil end

	entry.Motor, entry.BaseC0 = motor, motor.C0

	entry.Riders = {}
	for _, part in tool:GetDescendants() do
		if not (part:IsA("BasePart") and string.find(part.Name, "Iron Sight")) then continue end
		for _, weld in part:GetJoints() do
			if weld:IsA("Weld") and (weld.Part0 == handle or weld.Part1 == handle) then
				table.insert(entry.Riders, { weld, if weld.Part0 == handle then "C0" else "C1", if weld.Part0 == handle then weld.C0 else weld.C1 })
			end
		end
	end
	return motor
end


local function Opening(tool: Tool, entry): number

	local open = if tool:GetAttribute("SlideLocked") and not entry.Worked then 1 else 0
	local since = os.clock() - entry.ShotAt
	if not entry.Worked then
		if entry.Last and since < LAST then return 1 end
		local u = since / entry.Cycle
		if u < 1 then open = math.max(open, if u < OPENED then u / OPENED elseif u < HELD then 1 else (1 - u) / (1 - HELD)) end
	end
	local clock = GunTiming.RackClock(tool, IsLocal(tool))
	if clock and clock >= 0 and clock < LET_GO and since > clock then
		local share = clock / GunTiming.RACK
		local pulled = GunTiming.SlideOpen(share, entry.Kind)

		open = if share > GunTiming.Marks[entry.Kind].Release then pulled else math.max(open, pulled)
	end
	return math.max(open, IdleActs.Open[tool] or 0)
end

local function Move(entry, handle: Instance, open: number)
	entry.Shown = open
	entry.Motor.C0 = entry.BaseC0 * CFrame.new(entry.Back * TRAVEL * open)
	local moved = entry.BaseC0:VectorToWorldSpace(entry.Back) * TRAVEL * open
	for _, rider in entry.Riders do rider[1][rider[2]] = rider[3] + moved end

	local lever = handle:FindFirstChild("Lever")
	if lever and lever:IsA("Motor6D") then
		entry.LeverC0 = entry.LeverC0 or lever.C0
		lever.C0 = entry.LeverC0 * CFrame.Angles(0, -LEVER_SWING * open, 0)
	end
end



local function Forget(tool: Instance)
	local entry = Tracked[tool]
	if not entry then return end
	Tracked[tool] = nil
	for _, link in entry.Links do link:Disconnect() end
	local handle = tool:FindFirstChild("Handle")
	if handle and entry.Shown > 0 then Move(entry, handle, 0) end
end


RunService:BindToRenderStep("SlideLock", Enum.RenderPriority.Camera.Value + 2, function()
	local camera = workspace.CurrentCamera
	for tool, entry in Tracked do
		if not tool:IsDescendantOf(workspace) then continue end
		local motor = FindMotor(tool, entry)
		if not motor then continue end
		local handle = motor.Part0
		if not handle or (handle.Position - camera.CFrame.Position).Magnitude > RANGE then continue end
		local open = Opening(tool, entry)
		if math.abs(open - entry.Shown) < 0.01 then continue end
		if not entry.Back then
			local muzzle = tool:FindFirstChild("Muzzle")
			if not (muzzle and muzzle:IsA("BasePart")) then continue end

			local toSlide = (motor.Part1.Position - muzzle.Position).Unit
			local best, back = -1, -muzzle.CFrame.LookVector
			for _, axis in { muzzle.CFrame.LookVector, muzzle.CFrame.RightVector, muzzle.CFrame.UpVector } do
				local dot = axis:Dot(toSlide)
				if math.abs(dot) > best then best, back = math.abs(dot), axis * math.sign(dot) end
			end
			entry.Back = (handle.CFrame * entry.BaseC0):VectorToObjectSpace(back).Unit
		end
		Move(entry, handle, open)
	end
end)

for _, tool in CollectionService:GetTagged("Gun") do Track(tool) end
CollectionService:GetInstanceAddedSignal("Gun"):Connect(Track)
CollectionService:GetInstanceRemovedSignal("Gun"):Connect(Forget)
