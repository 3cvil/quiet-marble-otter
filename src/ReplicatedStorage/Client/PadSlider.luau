

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local KeyMenu = require(script.Parent:WaitForChild("KeyMenu"))

local REPEAT_EVERY = 0.12
local PadSlider = {}


function PadSlider.Stick(key: Enum.KeyCode): Vector2
	for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if state.KeyCode == key and state.Position.Magnitude > 0.25 then return Vector2.new(state.Position.X, state.Position.Y) end
	end
	return Vector2.zero
end

local function Push(): number
	local function Down(pad: Enum.KeyCode, key: Enum.KeyCode): boolean
		return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, pad)
			or ((KeyMenu.On() or (RunService:IsStudio() and workspace:GetAttribute("StudioPad") == true)) and UserInputService:IsKeyDown(key))
	end
	if Down(Enum.KeyCode.DPadLeft, Enum.KeyCode.Left) then return -1 end
	if Down(Enum.KeyCode.DPadRight, Enum.KeyCode.Right) then return 1 end
	local x = PadSlider.Stick(Enum.KeyCode.Thumbstick1).X
	return if math.abs(x) > 0.5 then math.sign(x) else 0
end

function PadSlider.Watch(hit: GuiButton, nudge: (number) -> (), rest: (() -> ())?)
	hit.NextSelectionLeft, hit.NextSelectionRight = hit, hit
	hit.SelectionGained:Connect(function()
		local nextAt, moving = 0, false
		while GuiService.SelectedObject == hit and hit.Parent do
			local push = Push()
			if push == 0 then
				nextAt = 0
				if moving and rest then rest() end
				moving = false
			elseif os.clock() >= nextAt then
				nextAt = os.clock() + REPEAT_EVERY
				moving = true
				nudge(push)
			end
			RunService.RenderStepped:Wait()
		end
		if moving and rest and hit.Parent then rest() end
	end)
end

return PadSlider
