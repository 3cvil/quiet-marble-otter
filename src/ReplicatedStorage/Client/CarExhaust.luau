


local SoundService = game:GetService("SoundService")

local PlayerSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("PlayerSettings"))

local CarExhaust = {}

local POPS = { 138924952728704, 140562715692021, 112720519011313 }
local CRACKLE = 117693659451634
local AT_ONCE = 4

type Pipe = { Pops: { Sound }, Next: number, Crackle: Sound?, Flame: ParticleEmitter?, Flash: PointLight?, Lit: number }
local pipes: { [Attachment]: Pipe } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any

local function Sounds(tip: Attachment, id: number, near: number): Sound
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId = "ExhaustPop", "rbxassetid://" .. id
	sound.RollOffMinDistance, sound.RollOffMaxDistance = near, 400
	sound.SoundGroup = SoundService:FindFirstChild("CarEngines")
	sound.Parent = tip
	return sound
end

local function PipeOf(tip: Attachment): Pipe
	local pipe = pipes[tip]
	if not pipe then
		pipe = { Pops = {}, Next = 1, Flame = tip:FindFirstChildOfClass("ParticleEmitter"), Flash = tip:FindFirstChildOfClass("PointLight"), Lit = 0 }
		for i = 1, AT_ONCE do pipe.Pops[i] = Sounds(tip, POPS[(i - 1) % #POPS + 1], 10) end
		pipes[tip] = pipe
	end
	return pipe
end


function CarExhaust.Pop(tip: Attachment?, strength: number)
	if not tip or not tip.Parent then return end
	local pipe = PipeOf(tip)
	local sound = pipe.Pops[pipe.Next]
	pipe.Next = pipe.Next % #pipe.Pops + 1
	local loud = strength > 1.5
	sound.Volume = 1.1 * strength * (0.8 + math.random() * 0.35)
	sound.PlaybackSpeed = 0.85 + math.random() * 0.35
	sound.RollOffMinDistance = if loud then 20 else 10
	sound.TimePosition = 0
	sound:Play()
	if not loud or not pipe.Flame or not pipe.Flash then return end
	if PlayerSettings.Get("Particles") > 0 then pipe.Flame:Emit(math.random(5, 9)) end
	pipe.Flash.Enabled = true
	pipe.Lit += 1
	local lit = pipe.Lit
	task.delay(0.07, function()
		if pipe.Lit == lit and pipe.Flash then pipe.Flash.Enabled = false end
	end)
end

function CarExhaust.Crackle(tip: Attachment?)
	if not tip or not tip.Parent then return end
	local pipe = PipeOf(tip)
	local sound = pipe.Crackle or Sounds(tip, CRACKLE, 18)
	pipe.Crackle = sound
	sound.Volume, sound.PlaybackSpeed, sound.TimePosition = 1.6, 0.9 + math.random() * 0.2, 0
	sound:Play()
end


function CarExhaust.Change(car: Model, chassis: BasePart, revs: number)
	local kind = car:GetAttribute("Exhaust")
	if car:GetAttribute("Electric") or revs < 0.55 then return end
	local tip = chassis:FindFirstChild("ExhaustTip") :: Attachment?
	if kind == "Straight" then
		CarExhaust.Pop(tip, 1.6)
	elseif kind == "Sport" and math.random() < 0.5 then
		CarExhaust.Pop(tip, 0.7)
	end
end

return CarExhaust
