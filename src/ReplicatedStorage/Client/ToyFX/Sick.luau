--!strict


local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Base = require(script.Parent:WaitForChild("Base"))
local ScreenGrade = require(script.Parent.Parent:WaitForChild("ScreenGrade"))

local Sick = {}

local COUGHS = { 9116461594, 9116461348, 9116461355, 9116461801 }
local LONG = 1.7
local ILL: ScreenGrade.Look = { Tint = Color3.fromRGB(206, 226, 176), Saturation = -0.45, Contrast = 0.08, Blur = 2 }
local SWIMS: ScreenGrade.Look = { Blur = 9 }
local LOOK = 0.2


function Sick.Wait(dose: number, health: number, luck: number): number
	return (6.5 - 2.5 * dose - 2 * (1 - math.clamp(health, 0, 1))) * (0.75 + 0.5 * luck)
end

local due: { [Model]: number } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
local shown = 0
local started = false

local function Cough(character: Model, own: boolean)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	Base.Say(COUGHS[math.random(#COUGHS)], head, { Loud = if own then 0.7 else 0.9, Near = 9, Heard = 120, Speed = 0.94 + math.random() * 0.14, Lasts = LONG })
	if own and not GuiService.ReducedMotionEnabled then ScreenGrade.Pulse("Cough", SWIMS, 1, 0.08, 0.9) end
end

function Sick.Start()
	if started then return end
	started = true
	local looked = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local me = Players.LocalPlayer.Character
		if now - looked >= LOOK then
			looked = now
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local dose = character and character:GetAttribute("Radiation")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not character or type(dose) ~= "number" or not humanoid or humanoid.Health <= 0 then continue end
				local wait = Sick.Wait(dose, humanoid.Health / humanoid.MaxHealth, math.random())
				if not due[character] then due[character] = now + 1 + wait * 0.4 end
				if now >= due[character] then
					due[character] = now + wait
					Cough(character, character == me)
				end
			end
		end
		local dose = me and me:GetAttribute("Radiation")
		local humanoid = me and me:FindFirstChildOfClass("Humanoid")
		local want = if type(dose) == "number" and humanoid then 0.45 + 0.55 * (1 - humanoid.Health / humanoid.MaxHealth) else 0
		want = math.round(want * 20) / 20
		if want ~= shown then
			shown = want
			ScreenGrade.Set("Sick", ILL, want, 1)
		end
	end)
end

return Sick
