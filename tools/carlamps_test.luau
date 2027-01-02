

local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local CarLamps = luau.load(luau.compile(fs.readFile("src/ReplicatedStorage/Client/CarLamps.luau")), { environment = { Vector3 = roblox.Vector3 }, injectGlobals = true })()
local V = roblox.Vector3.new

local wrong = 0
local function Check(what: string, got: any, want: any)
	if got ~= want then wrong += 1 end
	print(if got == want then "ok  " else "BAD ", what .. ":", got, if got == want then "" else `(wanted {want})`)
end
local function Of(more: { [string]: any }): any
	local car: any = { Engine = true, Pedal = "Gas", Speed = 30, Clock = 13, Snow = 0, Early = 0.5 }
	for key, value in more do car[key] = value end
	return CarLamps.Of(car)
end

print("-- day and night")
Check("day, driving: running lights", Of({}).Head, "Day")
Check("day, driving: nothing at the back", Of({}).Tail, "Off")
Check("day, empty: dark", Of({ Engine = false, Pedal = false }).Head, "Off")
Check("night: dipped", Of({ Clock = 22 }).Head, "Low")
Check("night: tail lights", Of({ Clock = 22 }).Tail, "Run")
Check("early morning: still dipped", Of({ Clock = 5 }).Head, "Low")
Check("night, open road: main beam", Of({ Clock = 22, Clear = true }).Head, "Main")
Check("day, open road: no main beam", Of({ Clear = true }).Head, "Day")
Check("night, parked: dark", Of({ Clock = 22, Engine = false }).Head, "Off")
Check("night, just got out: still lit", Of({ Clock = 22, Engine = false, Left = 3 }).Head, "Low")
Check("night, got out a while ago: dark", Of({ Clock = 22, Engine = false, Left = 8 }).Head, "Off")
Check("day, just got out: dark", Of({ Engine = false, Left = 1 }).Head, "Off")
Check("not every car at the same moment", CarLamps.Dark(17.8, 0) and not CarLamps.Dark(17.8, 1), true)

print("-- murk")
Check("snow by day: dipped", Of({ Snow = 0.8 }).Head, "Low")
Check("snow by day: brighter at the back", Of({ Snow = 0.8 }).Tail, "Murk")
Check("a few flakes: running lights", Of({ Snow = 0.1 }).Head, "Day")
Check("snow at night: never main beam", Of({ Clock = 22, Snow = 0.8, Clear = true }).Head, "Low")
Check("hell: dipped", Of({ Hell = true }).Head, "Low")

print("-- brakes, reverse")
Check("brake by day", Of({ Pedal = "Brake" }).Tail, "Brake")
Check("brake in snow", Of({ Pedal = "Brake", Snow = 1 }).Tail, "Brake")
Check("standing still, foot off", Of({ Pedal = "Lift", Speed = 0 }).Tail, "Brake")
Check("rolling, foot off", Of({ Pedal = "Lift", Speed = 20 }).Tail, "Off")
Check("pulling away", Of({ Pedal = "Gas", Speed = 0 }).Tail, "Off")
Check("on show: no brake lights all night", Of({ Pedal = "Lift", Speed = 0, Show = true, Clock = 22 }).Tail, "Run")
Check("reversing", Of({ Pedal = "Reverse", Speed = 5 }).Reverse, true)
Check("reversing: no brake lights", Of({ Pedal = "Reverse", Speed = 0 }).Tail, "Off")

print("-- indicators, hazards, broken lamps")
Check("left", Of({ Turn = "Left" }).TurnLeft and not Of({ Turn = "Left" }).TurnRight, true)
Check("right", Of({ Turn = "Right" }).TurnRight and not Of({ Turn = "Right" }).TurnLeft, true)
Check("nonsense: neither", Of({ Turn = "Up" }).TurnLeft or Of({ Turn = "Up" }).TurnRight, false)
Check("parked with the indicator left on: off", Of({ Engine = false, Turn = "Left" }).TurnLeft, false)
local hurt = Of({ Hurt = 0.7, Turn = "Left" })
Check("engine half gone: both flash", hurt.TurnLeft and hurt.TurnRight, true)
Check("and with nobody in it", Of({ Hurt = 0.7, Engine = false }).TurnRight, true)
Check("a scratch: no hazards", Of({ Hurt = 0.1 }).TurnLeft, false)
Check("on fire: both flash", Of({ Fire = true }).TurnLeft, true)
Check("smashed headlights", Of({ Clock = 22, NoHead = true }).Head, "Off")
Check("smashed tail lights: no brakes", Of({ Pedal = "Brake", NoTail = true }).Tail, "Off")
Check("smashed tail lights: no reverse", Of({ Pedal = "Reverse", NoTail = true }).Reverse, false)
Check("a flash starts lit", CarLamps.Flash(0), true)
Check("and goes out", CarLamps.Flash(CarLamps.BLINK * 0.8), false)

print("-- main beam")
Check("not at a crawl", CarLamps.Main(false, 20, false, 10), false)
Check("fast and clear for a moment", CarLamps.Main(false, 45, false, 2), true)
Check("only just clear", CarLamps.Main(false, 45, false, 0.3), false)
Check("stays on while slowing a little", CarLamps.Main(true, 30, false, 0), true)
Check("dips for somebody", CarLamps.Main(true, 45, true, 10), false)
Check("a broken speed", CarLamps.Main(true, 0 / 0, false, 10), false)
local way = V(0, 0, -1)
Check("coming the other way: dazzled", CarLamps.Dazzled(V(0, 0, 0), way, V(8, 0, -80)), true)
Check("behind: not", CarLamps.Dazzled(V(0, 0, 0), way, V(0, 0, 80)), false)
Check("far off: not", CarLamps.Dazzled(V(0, 0, 0), way, V(0, 0, -300)), false)
Check("in the same place: not", CarLamps.Dazzled(V(0, 0, 0), way, V(0, 0, 0)), false)

print("-- the stalk")
local function Drive(stalk: any, steer: number, speed: number, seconds: number, sliding: boolean?): string?
	local way = nil
	for _ = 1, seconds / 0.05 do way = CarLamps.Steer(stalk, steer, speed, sliding == true, 0.05) end
	return way
end
local function New(): any return { Way = nil, Held = 0, Straight = 0 } end
Check("held over at a crawl", Drive(New(), 1, 20, 0.5), "Right")
Check("the other way", Drive(New(), -1, 20, 0.5), "Left")
Check("a twitch", Drive(New(), 1, 20, 0.15), nil)
Check("a bend at speed", Drive(New(), 1, 50, 1), nil)
Check("drifting", Drive(New(), 1, 20, 1, true), nil)
local stalk = New()
Drive(stalk, 1, 20, 0.5)
Check("straight for a moment: still on", Drive(stalk, 0, 20, 0.3), "Right")
Check("straightened up: off", Drive(stalk, 0, 20, 0.8), nil)
Drive(stalk, 1, 20, 0.5)
Check("swung the other way", Drive(stalk, -1, 20, 0.5), "Left")
Check("a broken wheel does nothing", Drive(New(), 0 / 0, 20, 1), nil)

print("-- the stalk by hand")
local function Hold(s: any, steer: number, seconds: number): string?
	local on = nil
	for _ = 1, seconds / 0.05 do on = CarLamps.Hand(s, steer, 0.05) end
	return on
end
local hand = New()
Check("turning alone doesn't", Hold(hand, 1, 1), nil)
CarLamps.Press(hand, "Left")
Check("pressed", Hold(hand, 0, 0.1), "Left")
Check("waiting at the lights", Hold(hand, 0, 30), "Left")
Check("a twitch of the wheel", Hold(hand, -1, 0.1), "Left")
Check("still on after it", Hold(hand, 0, 2), "Left")
Check("turning", Hold(hand, -1, 1), "Left")
Check("round and straight: off", Hold(hand, 0, 0.9), nil)
CarLamps.Press(hand, "Left")
CarLamps.Press(hand, "Right")
Check("the other one swaps it over", Hold(hand, 0, 0.1), "Right")
Check("swinging out first keeps it", Hold(hand, -1, 1), "Right")
CarLamps.Press(hand, "Right")
Check("pressed again: off", Hold(hand, 0, 0.1), nil)
CarLamps.Press(hand, "Right")
Check("a broken wheel leaves it", Hold(hand, 0 / 0, 1), "Right")

print(if wrong == 0 then "ok: all" else `{wrong} wrong`)
if wrong > 0 then error("carlamps_test failed") end
