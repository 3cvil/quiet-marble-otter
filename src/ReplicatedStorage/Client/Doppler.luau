--!strict





local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

SoundService.DopplerScale = 0

local Doppler = {}

Doppler.SOUND = 1000
Doppler.MOST = 0.1
local BROKEN = 1000
local LOOK_EVERY = 0.07
local FOLLOW = 7
local CALM = 0.004
local WITH_YOU = 80

export type Bend = { Now: number, Closing: { number }, Since: number, Last: Vector3? }


function Doppler.Closing(at: Vector3, velocity: Vector3, ears: Vector3, moving: Vector3): number
	local line = at - ears
	local away = line.Magnitude
	if not (away > 1) then return 0 end
	local closing = (moving - velocity):Dot(line / away)
	return if math.abs(closing) < BROKEN then closing else 0
end

function Doppler.Shift(closing: number): number
	if not (math.abs(closing) < BROKEN) then return 1 end
	return math.clamp(Doppler.SOUND / (Doppler.SOUND - closing), 1 - Doppler.MOST, 1 + Doppler.MOST)
end

local function Ears(): (Vector3, Vector3)
	local camera = workspace.CurrentCamera.CFrame.Position
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - camera).Magnitude > WITH_YOU then return camera, Vector3.zero end
	return root.Position, root.AssemblyLinearVelocity
end

function Doppler.New(): Bend
	return { Now = 1, Closing = { 0, 0, 0 }, Since = LOOK_EVERY }
end


function Doppler.Step(bend: Bend, part: BasePart, dt: number, velocity: Vector3?): number
	bend.Since += dt
	if bend.Since >= LOOK_EVERY then
		bend.Since = 0
		local ears, moving = Ears()
		table.remove(bend.Closing, 1)
		table.insert(bend.Closing, Doppler.Closing(part.Position, velocity or part.AssemblyLinearVelocity, ears, moving))
	end
	local a, b, c = bend.Closing[1], bend.Closing[2], bend.Closing[3]
	local want = Doppler.Shift(math.max(math.min(a, b), math.min(math.max(a, b), c)))
	bend.Now += (want - bend.Now) * (1 - math.exp(-dt * FOLLOW))
	return if Doppler.Calm(bend) then 1 else bend.Now
end


function Doppler.Moved(bend: Bend, part: BasePart, dt: number): number
	local at, last = part.Position, bend.Last or part.Position
	bend.Last = at
	return Doppler.Step(bend, part, dt, if dt > 0 then (at - last) / dt else Vector3.zero)
end

function Doppler.Calm(bend: Bend): boolean
	return math.abs(bend.Now - 1) < CALM
end

return Doppler
