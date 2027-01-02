

local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local VehiclePrompt = {}

local busy = false
function VehiclePrompt.Use(prompt: ProximityPrompt, held: () -> boolean)
	if busy then return end
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if not (humanoid and humanoid.SeatPart) then return end
	busy = true
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	local start = os.clock()

	while held() and os.clock() - start < 2 and (humanoid.SeatPart or prompt:GetAttribute("VehicleKey")) do task.wait() end
	if held() and prompt.Parent and not humanoid.SeatPart and not prompt:GetAttribute("VehicleKey") then
		local used, holding = false, false
		local connections = {
			prompt.Triggered:Connect(function() used = true end),
			prompt.PromptButtonHoldBegan:Connect(function() holding = true end),
			prompt.PromptButtonHoldEnded:Connect(function() holding = false end),
		}

		local tried = 0
		while held() and not used and prompt.Parent and os.clock() - start < 14 do
			if not holding and os.clock() - tried > 0.1 then
				tried = os.clock()
				prompt:InputHoldBegin()
			end
			task.wait()
		end
		prompt:InputHoldEnd()
		for _, connection in connections do connection:Disconnect() end
	end
	busy = false
end

return VehiclePrompt
