
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local INFO = require(ReplicatedStorage:WaitForChild("ActivityConfig")).Stunts
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Stunt")
local panel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ActivityPanel")).New("Stunts")

local SHOW_TRICK = 1.6

local trick = UIStyle.Make("TextLabel", { Name = "Trick", LayoutOrder = 3, Size = UDim2.fromOffset(420, 34),
	BackgroundTransparency = 1, FontFace = UIStyle.Current().Bold, TextSize = 26, TextColor3 = Color3.fromRGB(255, 190, 60), Text = "", Parent = panel.Holder })
UIStyle.Outline(trick)
local beep = UIStyle.Make("Sound", { Name = "StuntBeep", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45, Parent = SoundService })

local ends, total, trickAt = 0, 0, 0
local stepping: RBXScriptConnection?

local function Step()
	local left = math.max(math.ceil(ends - os.clock()), 0)
	panel.Top.Text = ("%d:%02d   %d points"):format(left // 60, left % 60, total)
	local aim = "You have gold"
	for _, name in { "Gold", "Silver", "Bronze" } do
		if total < INFO[name].Score then aim = ("%s needs %d"):format(name, INFO[name].Score) end
	end
	panel.Bottom.Text = aim
	if os.clock() - trickAt > SHOW_TRICK then trick.Text = "" end
end

remote.OnClientEvent:Connect(function(action, a, points, now)
	if action == "Start" then
		ends, total, trick.Text = os.clock() + a, 0, ""
		panel.Show(true)
		if not stepping then stepping = RunService.Heartbeat:Connect(Step) end
	elseif action == "Trick" then
		total, trickAt = now, os.clock()
		trick.Text = if points > 0 then ("%s  +%d"):format(a, points) else a
		if points > 0 then
			beep.PlaybackSpeed = if points >= 400 then 0.95 else 0.75
			beep:Play()
		end
	elseif action == "End" then
		if stepping then stepping:Disconnect() end
		stepping = nil
		panel.Show(false)
	end
end)
