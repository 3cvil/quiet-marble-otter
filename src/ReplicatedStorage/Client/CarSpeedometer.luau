



local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CarCharacter = require(script.Parent.CarCharacter)
local CarState = require(script.Parent.CarState)
local TvSize = require(script.Parent.TvSize)

return function(module: ModuleScript)
	local scripts = module.Parent.Parent
	local Constants = require(scripts.Constants)
	local Units = require(scripts.UnitConverter)
	local chassis = scripts.Parent.Chassis :: BasePart

	local gui: any = nil
	local update: any = nil

	local Speedometer = {}

	function Speedometer:enable()
		if gui then return end
		gui = module.SpeedometerGui:Clone()
		gui.Parent = Players.LocalPlayer.PlayerGui
		local speedometer = gui.Speedometer
		local label = speedometer.SpeedFrame.SpeedLabel
		local function Fit()
			local small = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) < Constants.UI_SMALL_SCREEN_THRESHOLD
			speedometer.UIScale.Scale = if small then Constants.UI_SMALL_SCREEN_SCALE else TvSize.Hud()
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)
		Fit()
		local shown, geared = nil, 0
		local unit = speedometer.SpeedFrame:FindFirstChild("MPHLabel")
		local car = scripts.Parent.Parent
		local gears = CarCharacter.For(car).Gears > 1
		update = RunService.Heartbeat:Connect(function()
			local gear = if gears and CarState.Car == car then CarState.Gear else 0
			if gear ~= geared and unit then
				geared = gear
				unit.Text = if gear == 0 then "MPH" elseif gear < 0 then "MPH  R" else "MPH  " .. gear
			end
			local mph = math.round(Units.studsPerSecondToMilesPerHour(chassis.AssemblyLinearVelocity.Magnitude))
			if mph == shown then return end
			shown = mph
			label.Text = tostring(mph)
		end)
	end

	function Speedometer:disable()
		if not gui then return end
		update:Disconnect()
		gui:Destroy()
		gui = nil
	end

	return Speedometer
end
