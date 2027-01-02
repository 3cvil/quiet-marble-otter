--!strict



local ToySums = {}

export type Toy = {
	Name: string,
	Again: number,
	Range: number,
	Map: boolean?,
	View: boolean?,
	Scope: boolean?,
	Icon: number?,
}
ToySums.Toys = {
	RPG = { Name = "RPG", Again = 2.6, Range = 1500, Scope = true, Icon = 105887600502862 },
	Lightning = { Name = "Lightning gun", Again = 0.14, Range = 320, Icon = 5182306665 },
	Slap = { Name = "Slap hand", Again = 0.9, Range = 16, Icon = 124913906678192 },
	Airstrike = { Name = "Airstrike", Again = 14, Range = 4000, View = true, Icon = 17843380055 },
	Laser = { Name = "Space laser", Again = 16, Range = 1500, Map = true, Icon = 114176872336891 },
	Nuke = { Name = "Nuke", Again = 120, Range = 4000, View = true, Icon = 86603437329443 },
	Tank = { Name = "Tank", Again = 2.4, Range = 1500 },
} :: { [string]: Toy }
ToySums.Order = { "RPG", "Lightning", "Slap", "Airstrike", "Laser", "Nuke", "Tank" }

function ToySums.Picture(kind: string): string
	local toy = ToySums.Toys[kind]
	return if toy and toy.Icon then ("rbxthumb://type=Asset&id=%.0f&w=150&h=150"):format(toy.Icon) else ""
end

local function Smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
ToySums.Smooth = Smooth



ToySums.ROCKET = { Speed = 230, Drop = 9, Lasts = 7 }
ToySums.SHELL = { Speed = 420, Drop = 14, Lasts = 4 }
export type Flight = { Speed: number, Drop: number, Lasts: number }

function ToySums.Where(flight: Flight, from: Vector3, way: Vector3, t: number): Vector3
	return from + way * flight.Speed * t - Vector3.new(0, flight.Drop * t * t / 2, 0)
end

function ToySums.Lead(flight: Flight, from: Vector3, at: Vector3): Vector3?
	local off = at - from
	if not (1 < off.Magnitude) then return nil end
	local way = off
	for _ = 1, 5 do
		local t = math.min(way.Magnitude / flight.Speed, flight.Lasts)
		way = off + Vector3.new(0, flight.Drop * t * t / 2, 0)
	end
	return way.Unit
end



ToySums.SCOPE = { Size = 1.1, At = Vector3.new(-0.53, 1, -0.65), Eye = Vector3.new(-0.53, 1.04, -0.155) }



ToySums.THROW = 165


function ToySums.Push(off: Vector3, reach: number, force: number): Vector3?
	local far = off.Magnitude
	if not (far <= reach) then return nil end
	local flat = Vector3.new(off.X, 0, off.Z)
	local way = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
	local share = 1 - 0.65 * far / reach
	return ToySums.Capped((way * 0.8 + Vector3.new(0, 0.75, 0)) * force * share)
end
function ToySums.Capped(velocity: Vector3): Vector3
	if not (velocity.Magnitude <= math.huge) then return Vector3.zero end
	return if velocity.Magnitude > ToySums.THROW then velocity.Unit * ToySums.THROW else velocity
end




ToySums.JUMP, ToySums.JUMPS = 36, 4
ToySums.SHOCK = 1.2
ToySums.SCORCH = 0.4
ToySums.CATCH = 13


function ToySums.Chain(at: Vector3, list: { Vector3 }): { number }
	local hit: { number }, used: { [number]: boolean }, last, reach = {}, {}, at, ToySums.CATCH
	for _ = 1, ToySums.JUMPS do
		local best: number?, near = nil, reach
		for i, spot in list do
			local far = (spot - last).Magnitude
			if not used[i] and far <= near then best, near = i, far end
		end
		if not best then break end
		used[best] = true
		table.insert(hit, best)
		last, reach = list[best], ToySums.JUMP
	end
	return hit
end



ToySums.LOCK, ToySums.BURN = 1.8, 7
ToySums.DRAG = 46
function ToySums.Follow(from: Vector3, to: Vector3, dt: number): Vector3
	local off = to - from
	local step = ToySums.DRAG * math.clamp(dt, 0, 0.25)
	return if off.Magnitude <= step then to else from + off.Unit * step
end



ToySums.FRONT = 300
ToySums.WRECKS, ToySums.BREAKS, ToySums.SHATTERS = 180, 380, 620
ToySums.THROWS = 520
ToySums.KILLS, ToySums.POISONS = 380, 1000

function ToySums.Dose(far: number): number?
	if not (far < ToySums.POISONS) then return nil end
	return 1 - math.clamp((far - ToySums.KILLS) / (ToySums.POISONS - ToySums.KILLS), 0, 1)
end

function ToySums.Dying(far: number): number?
	local dose = ToySums.Dose(far)
	return if dose then 70 - 45 * dose else nil
end
ToySums.AFTER = 45
ToySums.WAILS = 8

function ToySums.FrontAt(distance: number): number
	return math.max(distance, 0) / ToySums.FRONT
end

function ToySums.Doom(t: number): number
	if not (t >= 0) then return 0 end
	return Smooth(t / 1.5) * (1 - Smooth((t - ToySums.AFTER * 0.62) / (ToySums.AFTER * 0.38)))
end




ToySums.TANK = { Top = 46, Back = 20, Pull = 26, Turn = 0.95, Turret = 1.5, Up = math.rad(18), Down = math.rad(-7), Wide = 12.7, Long = 29, Tall = 7.4, Ring = 7.6, Gun = 25.4 }

return ToySums
