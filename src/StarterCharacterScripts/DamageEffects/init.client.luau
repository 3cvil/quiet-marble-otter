
local Players = game:GetService("Players")
local StarterGUI = game:GetService("StarterGui")




local Player = Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local Camera = workspace.CurrentCamera



Camera.FieldOfView = 70

StarterGUI:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)

local lastDeadTime = 0


local function DeathEffects(enableMode: boolean)
	StarterGUI:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not enableMode)
end

local function HealthChanged()
	local currentHealth = Humanoid.Health
		
	if currentHealth <= 0 then
		DeathEffects(true)
		
		lastDeadTime = time()
		
		return
	end
	
	if time() - lastDeadTime <= Players.RespawnTime then
		return
	end
	
	DeathEffects(false)
end


Humanoid:GetPropertyChangedSignal("Health"):Connect(HealthChanged)