

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarMeet")
local panel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ActivityPanel")).New("CarMeet")
local SpawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")

local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 190, 60)
local REV_HIGH, REV_UP, REV_DOWN = 2.1, 6, 2.5

local style, crowd, judged, revUntil = 0, 0, 0, 0
local wants = ""
local stepping: RBXScriptConnection?


local function OtherBays(shown: boolean)
	local board = workspace.City.Activities:FindFirstChild("Car Meet")
	for _, prompt in if board then board:GetDescendants() else {} do
		if prompt.Name == "Show" and prompt:IsA("ProximityPrompt") then
			local mine = not shown and prompt.ActionText == "Leave" and Players.LocalPlayer:DistanceFromCharacter(prompt.Parent.Position) < 12
			prompt.MaxActivationDistance = if shown or mine then 9 else 0
		end
	end
end

local function Step()
	local left = math.max(math.ceil(judged - workspace:GetServerTimeNow()), 0)
	local rev = revUntil - os.clock()
	panel.Top.TextColor3 = if rev > 0 then GOLD else WHITE
	if rev > 0 then
		panel.Top.Text = ("Rev your engine  %d"):format(math.ceil(rev))
		panel.Bottom.Text = "Keep tapping the gas"
	else
		panel.Top.Text = ("Judging in %d:%02d"):format(left // 60, left % 60)
		panel.Bottom.Text = ("%d points. Theme: %s"):format(style + crowd, wants:lower())
	end
end

remote.OnClientEvent:Connect(function(action, a, b, c, d)
	if action == "Points" then
		style, crowd, judged, wants = a, b, c, d
		panel.Show(true)
		if not stepping then
			stepping = RunService.Heartbeat:Connect(Step)
			OtherBays(false)
		end
	elseif action == "Rev" then
		revUntil = os.clock() + a
	elseif action == "End" then
		if stepping then stepping:Disconnect() end
		stepping, revUntil = nil, 0
		panel.Show(false)
		OtherBays(true)
	end
end)



local function Watch(car: Instance)
	local running = false
	local function Rev()
		if running or not car:GetAttribute("OnShow") or car:GetAttribute("Pedal") ~= "Gas" then return end
		local engine = car:FindFirstChild("EngineLoopPlayer", true)
		if not engine or not engine:IsA("Sound") then return end
		if engine:GetAttribute("Mixed") then return end
		running = true
		local sound = engine:Clone()
		sound.Name, sound.Looped, sound.Volume = "MeetRev", true, engine.Volume * 1.3
		sound.Parent = engine.Parent
		local idle = engine:GetAttribute("StockSpeed") or engine.PlaybackSpeed
		local pitch = 1
		sound.PlaybackSpeed = idle
		sound:Play()
		repeat
			local dt = RunService.Heartbeat:Wait()
			local gas = car:GetAttribute("Pedal") == "Gas"
			pitch = math.clamp(pitch + dt * (if gas then REV_UP else -REV_DOWN), 1, REV_HIGH)
			sound.PlaybackSpeed = idle * pitch
		until not sound.Parent or not car:GetAttribute("OnShow") or (pitch <= 1 and not gas)
		sound:Destroy()
		running = false
	end
	car:GetAttributeChangedSignal("Pedal"):Connect(Rev)
end
SpawnedCars.ChildAdded:Connect(Watch)
for _, car in SpawnedCars:GetChildren() do Watch(car) end


game:GetService("ProximityPromptService").PromptShown:Connect(function(prompt)
	if prompt.Name ~= "MeetVote" then return end
	local car = prompt:FindFirstAncestorOfClass("Model")
	while car and car.Parent ~= SpawnedCars do car = car:FindFirstAncestorOfClass("Model") end
	if car and car:GetAttribute("Owner") == Players.LocalPlayer.UserId then prompt.Enabled = false end
end)
