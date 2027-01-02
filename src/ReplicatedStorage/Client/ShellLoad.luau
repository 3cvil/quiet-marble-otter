

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))

local ShellLoad = {}



export type Count = { Left: number?, At: number? }
local TRUST = 1

function ShellLoad.Left(count: Count, shown: number, now: number): number
	return if count.Left and count.At and now - count.At < TRUST then count.Left else shown
end

function ShellLoad.Add(count: Count, shown: number, now: number, by: number)
	count.Left, count.At = math.max(ShellLoad.Left(count, shown, now) + by, 0), now
end
function ShellLoad.Forget(count: Count)
	count.Left, count.At = nil, nil
end


function ShellLoad.Tube(tool: Instance): boolean
	return AmmoTypes.ShellFed(tool) and not string.find((tool:GetAttribute("SaveId") or tool.Name), "^Double Barrel")
end


local UNDER = 0.1
function ShellLoad.Port(tool: Instance, rest: Vector3): Vector3
	local handle, eject = tool:FindFirstChild("Handle"), tool:FindFirstChild("CasingEject")
	if not (handle and eject) then return rest end
	local at = (handle :: BasePart).CFrame:PointToObjectSpace((eject :: BasePart).Position)
	return Vector3.new(rest.X + UNDER, rest.Y, at.Z)
end




local FETCHED, TAKEN, LINED, HOME, LEAVE = 0.34, 0.4, 0.72, 0.82, 0.88
ShellLoad.LEAVE = LEAVE
local function Smooth(u: number): number return u * u * (3 - 2 * u) end
function ShellLoad.Hand(share: number, rounds: Vector3, port: Vector3, out: Vector3): Vector3
	share %= 1
	if share < FETCHED then share += 1 end
	if share < TAKEN then return rounds end
	if share < LINED then return rounds:Lerp(port + out, Smooth((share - TAKEN) / (LINED - TAKEN))) end
	if share < HOME then return port + out * (1 - Smooth((share - LINED) / (HOME - LINED))) end
	return if share < LEAVE then port else port:Lerp(rounds, Smooth((share - LEAVE) / (1 + FETCHED - LEAVE)))
end

function ShellLoad.Carrying(share: number): boolean
	share %= 1
	return share > (FETCHED + TAKEN) / 2 and share < HOME
end

function ShellLoad.Pushed(share: number): number
	return Smooth(math.clamp((share % 1 - LINED) / (HOME - LINED), 0, 1))
end

function ShellLoad.Nudge(share: number): number
	local u = (share % 1 - LINED) / (1 - LINED)
	return if u > 0 then math.sin(math.pi * u) ^ 2 else 0
end





export type Hold = { Up: number, UpSpeed: number, Hand: number, HandSpeed: number, Share: number, More: boolean, Late: number, Going: boolean }
local LIFT, REACH = 16, 24
local LATE = 0.3
local function Settle(at: number, speed: number, target: number, quick: number, dt: number): (number, number)
	local off = at - target
	local pull, fade = (speed + quick * off) * dt, math.exp(-quick * dt)
	return target + (off + pull) * fade, (speed - quick * pull) * fade
end


function ShellLoad.Step(hold: Hold?, share: number?, left: number, seconds: number, done: number, dt: number): Hold?
	local now = hold
	if share and (left > 1 or share < done) then
		now = now or { Up = 0, UpSpeed = 0, Hand = 0, HandSpeed = 0, Share = share, More = false, Late = 0, Going = true }
		now.Share, now.More, now.Late, now.Going = share, left > 1, 0, true
	elseif now and now.Going then
		now.Late += dt
		now.Going = not share and now.More and now.Late < LATE
		if now.Going then now.Share += dt / seconds end
	end
	if not now then return nil end
	local target = if now.Going then 1 else 0
	now.Up, now.UpSpeed = Settle(now.Up, now.UpSpeed, target, LIFT, dt)
	now.Hand, now.HandSpeed = Settle(now.Hand, now.HandSpeed, target, REACH, dt)
	return if now.Going or now.Up > 0.001 or now.Hand > 0.001 then now else nil
end

return ShellLoad
