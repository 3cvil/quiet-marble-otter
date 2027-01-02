

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local OPEN_RANGE = 7
local ACTIVE_RANGE = 120
local SPEED = 5

local doors = {}


local function Track(door)
	if not door:IsA("Model") or doors[door] then return end
	if not door.PrimaryPart then
		local connection
		connection = door:GetPropertyChangedSignal("PrimaryPart"):Connect(function()
			if door.PrimaryPart then connection:Disconnect() Track(door) end
		end)
		return
	end
	doors[door] = { closed = door:GetPivot(), angle = math.rad(door:GetAttribute("OpenAngle") or 85), open = 0 }
end
for _, door in CollectionService:GetTagged("StoreDoor") do Track(door) end
CollectionService:GetInstanceAddedSignal("StoreDoor"):Connect(Track)
CollectionService:GetInstanceRemovedSignal("StoreDoor"):Connect(function(door) doors[door] = nil end)

local roots = {}
RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	table.clear(roots)
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then table.insert(roots, root.Position) end
	end
	local eye = camera.CFrame.Position
	for door, state in doors do
		local hinge = state.closed.Position
		if (hinge - eye).Magnitude > ACTIVE_RANGE and state.open == 0 then continue end
		local want = 0
		for _, position in roots do
			if (position - hinge).Magnitude < OPEN_RANGE then want = 1 break end
		end
		if state.open ~= want then
			local step = SPEED * dt
			state.open = if want > state.open then math.min(want, state.open + step) else math.max(want, state.open - step)
			local eased = state.open * state.open * (3 - 2 * state.open)
			door:PivotTo(state.closed * CFrame.Angles(0, state.angle * eased, 0))
		end
	end
end)
