--!strict



local ToySums = require(script.Parent:WaitForChild("ToySums"))

local GearSums = {}

export type Gear = {
	Name: string,
	Again: number,
	Range: number,
	Icon: number,
	Auto: boolean?,
	Modes: { string }?,
}
GearSums.Gears = {
	Sword = { Name = "Sword", Again = 0.3, Range = 9, Icon = 125013769 },
	Bubbles = { Name = "Bubble blower", Again = 0.4, Range = 45, Icon = 3155382167, Auto = true },
	Carpet = { Name = "Magic carpet", Again = 1.5, Range = 10, Icon = 96001873093703 },
	Coil = { Name = "Gravity coil", Again = 1, Range = 0, Icon = 16688968 },
	Bomb = { Name = "Bomb", Again = 1.2, Range = 90, Icon = 11563251 },
	Mine = { Name = "Trip mine", Again = 0.8, Range = 14, Icon = 11999247 },
	Banana = { Name = "Banana", Again = 0.6, Range = 40, Icon = 29100449 },
	Paint = { Name = "Paintball gun", Again = 0.13, Range = 300, Icon = 47532, Auto = true },
	Superball = { Name = "Superball", Again = 0.6, Range = 200, Icon = 47613 },
	Slingshot = { Name = "Slingshot", Again = 0.35, Range = 300, Icon = 33382537, Auto = true },
	Trowel = { Name = "Trowel", Again = 2.5, Range = 24, Icon = 47582 },
	Ice = { Name = "Ice ray", Again = 1, Range = 120, Icon = 26013203 },
	Potion = { Name = "Potion", Again = 1.5, Range = 30, Icon = 78730532, Modes = { "Giant", "Tiny", "Swap", "Dance" } },
	Hook = { Name = "Grapple", Again = 0.4, Range = 220, Icon = 30393548 },
	Hammer = { Name = "Joke hammer", Again = 0.9, Range = 12, Icon = 10468797 },
} :: { [string]: Gear }
GearSums.Order = { "Sword", "Bubbles", "Carpet", "Coil", "Bomb", "Mine", "Banana", "Paint", "Superball", "Slingshot", "Trowel", "Ice", "Potion", "Hook", "Hammer" }
for kind, gear in GearSums.Gears do ToySums.Toys[kind] = gear end


GearSums.LASTS = { Bubble = 8, Ride = 40, Ice = 6, Flat = 5, Giant = 30, Tiny = 30, Swap = 60, Dance = 12, Mine = 120, Banana = 120, Wall = 20, Splat = 45, Swing = 20, Fuse = 4 }

GearSums.MOST = { Mine = 6, Banana = 12, Wall = 3, Ball = 10, Held = 12, Carpet = 3 }



GearSums.LUNGE = 0.55

function GearSums.Cut(since: number, last: string?): string
	return if since <= GearSums.LUNGE and last == "Slash" then "Lunge" else "Slash"
end




export type Ball = { Speed: number, Up: number, Drop: number, Bounce: number, Bounces: number, Lasts: number, Wide: number, Force: number }
GearSums.BALLS = {
	Superball = { Speed = 95, Up = 8, Drop = 90, Bounce = 0.86, Bounces = 14, Lasts = 9, Wide = 2, Force = 62 },
	Slingshot = { Speed = 190, Up = 4, Drop = 60, Bounce = 0.55, Bounces = 3, Lasts = 4, Wide = 0.7, Force = 40 },
	Bomb = { Speed = 58, Up = 26, Drop = 120, Bounce = 0.38, Bounces = 5, Lasts = 4, Wide = 1.6, Force = 0 },
	Banana = { Speed = 45, Up = 20, Drop = 120, Bounce = 0, Bounces = 0, Lasts = 5, Wide = 0.8, Force = 0 },
	Paint = { Speed = 230, Up = 0, Drop = 22, Bounce = 0, Bounces = 0, Lasts = 2, Wide = 0.5, Force = 0 },
} :: { [string]: Ball }

function GearSums.Where(ball: Ball, from: Vector3, velocity: Vector3, t: number): Vector3
	return from + velocity * t - Vector3.new(0, ball.Drop * t * t / 2, 0)
end
function GearSums.Going(ball: Ball, velocity: Vector3, t: number): Vector3
	return velocity - Vector3.new(0, ball.Drop * t, 0)
end

function GearSums.Bounced(ball: Ball, velocity: Vector3, normal: Vector3): Vector3?
	local into = velocity:Dot(normal)
	local off = (velocity - normal * 2 * into) * ball.Bounce
	if ball.Bounce <= 0 or off.Magnitude < 7 or (normal.Y > 0.7 and math.abs(off.Y) < 5) then return nil end
	return off
end

function GearSums.Ticks(left: number): number
	if not (left > 0) then return 14 end
	return math.clamp(9 / (left + 0.4), 2, 14)
end



GearSums.BUBBLE = { Rise = 7, High = 15, Drift = 5, Steer = 24, Top = 60, Wide = 2.4, Home = 34, Down = 15 }
GearSums.ICE = { Slow = 0.55, Push = 26, Most = 48, Back = 0.6 }


function GearSums.Float(at: Vector3, start: number, wind: Vector3): Vector3
	local bubble = GearSums.BUBBLE
	local left = start + bubble.High - at.Y
	return wind * bubble.Drift + Vector3.new(0, math.clamp(left, -1, 1) * bubble.Rise, 0)
end

function GearSums.Way(said: Vector3?): Vector3
	if not said or not (said.Magnitude < 1e4) then return Vector3.zero end
	return if said.Magnitude > 1 then said.Unit else said
end

function GearSums.Slid(velocity: Vector3, dt: number): Vector3
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	if not (flat.Magnitude < 1e4) or flat.Magnitude < 0.4 then return Vector3.zero end
	return flat * GearSums.ICE.Slow ^ dt
end
function GearSums.Shoved(velocity: Vector3, push: Vector3): Vector3
	local flat = velocity + Vector3.new(push.X, 0, push.Z)
	if not (flat.Magnitude < 1e4) then return Vector3.zero end
	return if flat.Magnitude > GearSums.ICE.Most then flat.Unit * GearSums.ICE.Most else flat
end



GearSums.CARPET = { Speed = 62, Pull = 1.7, High = 160, Low = 3.2, Wide = 4.2, Seats = 4 }



GearSums.BRICK = Vector3.new(4, 1.2, 1)
GearSums.ROWS, GearSums.ACROSS, GearSums.LAID = 5, 4, 0.07

function GearSums.Bricks(): { Vector3 }
	local list, size = {}, GearSums.BRICK
	for row = 1, GearSums.ROWS do
		for i = 1, GearSums.ACROSS do
			local along = (i - (GearSums.ACROSS + 1) / 2) * size.X + (if row % 2 == 0 then size.X / 4 else -size.X / 4)
			table.insert(list, Vector3.new(along, (row - 0.5) * size.Y, 0))
		end
	end
	return list
end



GearSums.SIZES = { Giant = 2.2, Tiny = 0.45 }

return GearSums
