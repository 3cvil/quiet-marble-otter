--!strict



local BlastSums = {}

export type Size = {
	Ball: number,
	Ring: number,
	Range: number,
	Time: number,
	Balls: { number },
	Shake: { number },
	Near: number,
	Flash: number,
	Light: { number },
	Streaks: number,
	Sparks: number,
	Scorch: number,
	Second: number?,
	Tower: boolean?,
	Loud: number, Pitch: number, Heard: number,
	Fire: { Flames: number, Puddles: number, Smoke: number, Climb: number }?,

}

BlastSums.Sizes = {
	Round = { Ball = 3.4, Ring = 11, Range = 500, Time = 0.55, Balls = { 2, 1, 0 }, Shake = { 45, 2.4 }, Near = 0, Flash = 0.25, Light = { 9, 3 },
		Streaks = 0, Sparks = 3, Scorch = 0, Loud = 0.75, Pitch = 1.3, Heard = 700 },
	Bike = { Ball = 7.5, Ring = 26, Range = 900, Time = 0.8, Balls = { 2, 2, 1 }, Shake = { 100, 4 }, Near = 16, Flash = 0.5, Light = { 16, 7 },
		Streaks = 5, Sparks = 8, Scorch = 13, Second = 0.42, Loud = 0.85, Pitch = 1.12, Heard = 1200,
		Fire = { Flames = 4.6, Puddles = 1, Smoke = 9, Climb = 8 } },
	Car = { Ball = 12, Ring = 44, Range = 1200, Time = 1, Balls = { 3, 3, 2 }, Shake = { 160, 6 }, Near = 26, Flash = 0.8, Light = { 24, 10 },
		Streaks = 9, Sparks = 14, Scorch = 24, Second = 0.52, Loud = 1, Pitch = 0.92, Heard = 1600,
		Fire = { Flames = 8.5, Puddles = 3, Smoke = 16, Climb = 14 } },
	Boat = { Ball = 14, Ring = 48, Range = 1200, Time = 1.05, Balls = { 3, 3, 2 }, Shake = { 160, 6 }, Near = 26, Flash = 0.8, Light = { 24, 10 },
		Streaks = 10, Sparks = 10, Scorch = 0, Second = 0.6, Loud = 1, Pitch = 0.88, Heard = 1600,
		Fire = { Flames = 9, Puddles = 0, Smoke = 17, Climb = 10 } },
	Rocket = { Ball = 10, Ring = 48, Range = 1200, Time = 0.85, Balls = { 3, 2, 2 }, Shake = { 160, 6 }, Near = 28, Flash = 0.8, Light = { 22, 9 },
		Streaks = 6, Sparks = 14, Scorch = 20, Loud = 1.05, Pitch = 1, Heard = 1800 },
	Bomb = { Ball = 26, Ring = 110, Range = 2400, Time = 1.6, Balls = { 4, 4, 3 }, Shake = { 420, 7 }, Near = 70, Flash = 1, Light = { 34, 16 },
		Streaks = 14, Sparks = 14, Scorch = 55, Tower = true, Loud = 1.3, Pitch = 0.72, Heard = 3500,
		Fire = { Flames = 9, Puddles = 3, Smoke = 34, Climb = 16 } },
	Nuke = { Ball = 95, Ring = 620, Range = 12000, Time = 4.5, Balls = { 5, 4, 4 }, Shake = { 3500, 8 }, Near = 400, Flash = 1, Light = { 60, 30 },
		Streaks = 0, Sparks = 0, Scorch = 220, Tower = true, Loud = 1.6, Pitch = 0.5, Heard = 12000,
		Fire = { Flames = 14, Puddles = 3, Smoke = 120, Climb = 38 } },
} :: { [string]: Size }

BlastSums.Beats = { 0, 0.07, 0.2 }
BlastSums.Wind = Vector3.new(2.6, 0, 1.1)

local function Smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function BlastSums.For(vehicle: { Bike: boolean?, Boat: boolean? }): string
	return if vehicle.Boat then "Boat" elseif vehicle.Bike then "Bike" else "Car"
end




function BlastSums.Detail(distance: number, size: Size, quality: number): (number, number)
	local far = distance / (size.Ball / 12)
	local tier = if far < 110 * quality then 1 elseif far < 320 then 2 else 3
	return tier, quality * (if tier == 1 then 1 elseif tier == 2 then 0.7 else 0.5)
end


function BlastSums.Most(quality: number): number
	return if quality < 1 then 320 else 850
end


export type Ledger = { Most: number, Lots: { { Until: number, Count: number } }, At: number?, All: number? }
function BlastSums.Out(ledger: Ledger, now: number): number
	if ledger.At == now then return ledger.All or 0 end
	local out = 0
	for i = #ledger.Lots, 1, -1 do
		local lot = ledger.Lots[i]
		if lot.Until <= now then
			ledger.Lots[i] = ledger.Lots[#ledger.Lots]
			ledger.Lots[#ledger.Lots] = nil
		else
			out += lot.Count
		end
	end
	ledger.At, ledger.All = now, out
	return out
end
function BlastSums.Take(ledger: Ledger, now: number, want: number, seconds: number): number
	local room = ledger.Most - BlastSums.Out(ledger, now)
	local count = math.min(math.ceil(want * math.clamp(room / (ledger.Most * 0.5), 0, 1)), math.max(room, 0))
	if count <= 0 then return 0 end
	table.insert(ledger.Lots, { Until = now + seconds, Count = count })
	ledger.All = (ledger.All or 0) + count
	return count
end


function BlastSums.Share(wanted: number, most: number): number
	return if wanted <= most * 0.5 then 1 else most * 0.5 / wanted
end



BlastSums.FLASH_GAP = 1.2

function BlastSums.MayFlash(size: Size, since: number, last: Size?): boolean
	return since >= BlastSums.FLASH_GAP or (last ~= nil and last.Near <= 0 and size.Near > 0)
end

BlastSums.FRESH = 2
function BlastSums.Age(since: number): number
	return if since <= BlastSums.FRESH then 0 else since
end



function BlastSums.Light(size: Size, t: number, white: boolean): number
	local peak, ball = size.Light[1], size.Light[2]
	local s = t / size.Time
	local light = ball * Smooth(t / 0.1) * math.exp(-math.max(s - 0.12, 0) / 0.55)
	if white then light += (peak - ball) * math.min(t / 0.02, 1) * math.exp(-math.max(t - 0.05, 0) / 0.07) end
	if size.Second and t > size.Second then
		local after = t - size.Second
		light += ball * 0.45 * Smooth(after / 0.12) * math.exp(-math.max(after - 0.12, 0) / 0.35)
	end
	return light
end


function BlastSums.Glare(size: Size, distance: number, facing: number): number
	local near = math.clamp(1 - distance / (size.Ball * 8), 0, 1)
	return size.Flash * near * near * (if facing > 0 then 0.45 + 0.55 * facing else 0.45)
end



BlastSums.SOUND = 1225
function BlastSums.Delay(distance: number): number
	return math.max(distance, 0) / BlastSums.SOUND
end


function BlastSums.Mix(size: Size, distance: number): { Crack: number, Boom: number, Bits: number, Roll: number }
	local d = distance / (size.Heard / 1600)
	return {
		Crack = math.clamp(1 - d / 260, 0, 1),
		Boom = 0.35 + 0.65 * math.clamp(1 - (d - 60) / 500, 0, 1),
		Bits = math.clamp(1 - d / 150, 0, 1),
		Roll = 0.25 + 0.75 * Smooth((d - 50) / 260),
	}
end

function BlastSums.Ears(size: Size, distance: number): number
	if size.Near <= 0 then return 0 end
	return math.clamp(1.25 * (1 - distance / size.Near), 0, 1)
end

BlastSums.SHAKES = 0.95
local MOST_SHAKE = 8
function BlastSums.Shake(size: Size, distance: number): number
	return size.Shake[2] * math.clamp(1 - distance / size.Shake[1], 0, 1) ^ 2
end
function BlastSums.Shaking(jolts: { { At: number, Amount: number } }, now: number): number
	local all = 0
	for i = #jolts, 1, -1 do
		local t = (now - jolts[i].At) / BlastSums.SHAKES
		if t >= 1 then table.remove(jolts, i) elseif t >= 0 then all += jolts[i].Amount * (1 - t) ^ 2 end
	end
	return math.min(all, MOST_SHAKE)
end





export type Smoke = { Rate: number, Size: number, Clear: number, Shade: number, Life: number, Rise: number }
local SMOKE = {
	{ At = 0, Rate = 12, Size = 1.4, Clear = 0.4, Shade = 236, Life = 1.4, Rise = 3.2 },
	{ At = 0.35, Rate = 16, Size = 2.3, Clear = 0.28, Shade = 178, Life = 2, Rise = 4.5 },
	{ At = 0.7, Rate = 18, Size = 3.8, Clear = 0.1, Shade = 80, Life = 2.9, Rise = 7 },
	{ At = 1, Rate = 22, Size = 5.6, Clear = 0.04, Shade = 40, Life = 3.6, Rise = 9 },
}
function BlastSums.Smoke(hurt: number, speed: number): Smoke
	hurt = if hurt == hurt then math.clamp(hurt, 0, 1) else 0
	local i = 1
	while i < #SMOKE - 1 and hurt > SMOKE[i + 1].At do i += 1 end
	local a, b = SMOKE[i], SMOKE[i + 1]
	local t = (hurt - a.At) / (b.At - a.At)
	local look: any = {}
	for name, from in a do look[name] = from + ((b :: any)[name] - from) * t end
	look.Rate += math.min(speed, 90) * 0.06 * (1 + 2 * hurt)
	return look
end



function BlastSums.Flames(t: number, life: number): number
	return Smooth(t / 0.6) * (1 - 0.35 * Smooth(t / (life * 0.5))) * (1 - Smooth((t / life - 0.5) / 0.4))
end
function BlastSums.Column(t: number, life: number): number
	return Smooth((t - 0.3) / 1.2) * (1 - 0.7 * Smooth((t / life - 0.2) / 0.55)) * (1 - Smooth((t / life - 0.75) / 0.2))
end



BlastSums.BY_DAY = 0.22
function BlastSums.FireLight(hour: number): number
	local dark = 1 - math.clamp((6 - math.abs(hour - 12)) / 1.2, 0, 1)
	return BlastSums.BY_DAY + (1 - BlastSums.BY_DAY) * dark
end



BlastSums.GRAVITY = 90


function BlastSums.Throw(i: number, count: number, force: number, roll: () -> number): Vector3
	local turn = (i + roll() * 0.8) / count * math.pi * 2
	local up = 0.45 + roll() * 0.75
	local fast = force * (0.55 + roll() * 0.6)
	return Vector3.new(math.cos(turn), up * 1.2, math.sin(turn)).Unit * fast
end


function BlastSums.Fly(at: Vector3, velocity: Vector3, dt: number, drag: number): (Vector3, Vector3)
	local after = (velocity - Vector3.yAxis * BlastSums.GRAVITY * dt) * math.exp(-drag * dt)
	return at + (velocity + after) / 2 * dt, after
end


function BlastSums.Bounce(velocity: Vector3, normal: Vector3, keep: number): (Vector3, boolean)
	local into = velocity:Dot(normal)
	if into >= 0 then return velocity, false end
	local along = velocity - normal * into
	local out = -into * keep
	return along * 0.6 + normal * out, out < 6 and normal.Y > 0.6
end

return BlastSums
