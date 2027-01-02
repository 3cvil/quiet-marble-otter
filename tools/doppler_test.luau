


local fs, luau, roblox = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local NAN = 0 / 0
local failed = 0
local function Check(name: string, ok: boolean, seen: any?)
	if not ok then failed += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if seen == nil then "" else "   " .. tostring(seen)))
end
local function Read(path: string): string return (string.gsub(fs.readFile(path), "\r\n", "\n")) end

local root = { Position = Vector3.new(0, 3, 0), AssemblyLinearVelocity = Vector3.zero }
local camera = { CFrame = CFrame.new(0, 8, 12) }
local sound = { DopplerScale = 1 }
local Doppler = luau.load(Read("src/ReplicatedStorage/Client/Doppler.luau"), { debugName = "Doppler", environment = {
	Vector3 = Vector3, math = math, table = table, workspace = { CurrentCamera = camera },
	game = { GetService = function(_, name)
		return if name == "SoundService" then sound else { LocalPlayer = { Character = { FindFirstChild = function() return root end } } }
	end },
} })()
Check("Roblox's own is off, so the two don't add up", sound.DopplerScale == 0)


local AWAY = Vector3.new(0, 0, -100)
local function Shift(car: any, you: any): number return Doppler.Shift(Doppler.Closing(AWAY, car, Vector3.zero, you)) end
local still, near, far = Vector3.zero, Vector3.new(0, 0, 60), Vector3.new(0, 0, -60)
Check("closing: higher", Shift(near, still) > 1.05 and Shift(near, still) < 1.08, Shift(near, still))
Check("parting: lower", Shift(far, still) < 0.95 and Shift(far, still) > 0.92, Shift(far, still))
Check("you driving at a parked car is the same as it driving at you", math.abs(Shift(still, far) - Shift(near, still)) < 1e-6)
Check("both ways at once: more", Shift(near, far) > Shift(near, still))
Check("both moving the same way: none", Shift(near, near) == 1 and Shift(far, far) == 1)
Check("across you: none", Shift(Vector3.new(80, 0, 0), still) == 1)
Check("100 studs a second is plain to hear and still music", Shift(near * (100 / 60), still) >= 1.06 and Shift(near * 5, still) <= 1.1 and Shift(far * 5, still) >= 0.9)
Check("sitting on it: none", Doppler.Closing(Vector3.zero, near, Vector3.zero, still) == 0)
for name, bad in { ["not a number"] = Vector3.new(NAN, 0, 0), endless = Vector3.new(0, 0, math.huge), teleport = Vector3.new(0, 0, 50000) } do
	Check(`a broken speed, {name}: none`, Shift(bad, still) == 1 and Shift(still, bad) == 1)
	Check(`a broken place, {name}: never more than the most`, math.abs(Doppler.Shift(Doppler.Closing(bad, near, Vector3.zero, still)) - 1) <= 0.1)
end
Check("a broken sum: none", Doppler.Shift(NAN) == 1 and Doppler.Shift(math.huge) == 1 and Doppler.Shift(-math.huge) == 1)


local function Pass(speed: number, fps: number, spoil: ((number) -> boolean)?): (number, number, number, number)
	local dt, bend = 1 / fps, Doppler.New()
	local high, low, jump, out, last = 1, 1, 0, 0, 1
	for frame = 0, math.round(220 / speed * fps) do
		local part = { Position = Vector3.new(12, 3, 110 - speed * frame * dt), AssemblyLinearVelocity = if spoil and spoil(frame) then Vector3.zero else Vector3.new(0, 0, -speed) }
		local now = Doppler.Step(bend, part, dt)
		high, low, jump = math.max(high, now), math.min(low, now), math.max(jump, math.abs(now - last) / dt)
		out += (now - 1) * dt
		last = now
	end
	return high, low, jump, out
end
root.AssemblyLinearVelocity = Vector3.zero
for _, fps in { 20, 60, 144 } do
	local high, low, jump, out = Pass(60, fps)
	Check(`{fps} frames a second: up, then down`, high > 1.05 and low < 0.95, `{high} {low}`)
	Check(`{fps} frames a second: it slides, it doesn't step`, jump < 1.2, jump)
	Check(`{fps} frames a second: the song is hardly out of place after`, math.abs(out) < 0.5, out)
end
local clean, dirty = { Pass(60, 60) }, { Pass(60, 60, function(frame) return frame % 23 == 0 end) }
Check("a speed lost now and then isn't heard", math.abs(clean[1] - dirty[1]) < 0.01 and math.abs(clean[2] - dirty[2]) < 0.01, `{dirty[1]} {dirty[2]}`)


do
	root.AssemblyLinearVelocity = Vector3.zero
	local bend, high, low = Doppler.New(), 1, 1
	for frame = 0, 240 do
		local jump = if frame == 100 then 51 else 0
		local now = Doppler.Moved(bend, { Position = Vector3.new(12, 3, 124 - 62 * frame / 60 + jump), AssemblyLinearVelocity = Vector3.zero } :: any, 1 / 60)
		high, low = math.max(high, now), math.min(low, now)
	end
	Check("moved by hand: up, then down all the same", high > 1.05 and high < 1.08 and low < 0.95 and low > 0.92, `{high} {low}`)
end


local bend = Doppler.New()
local mine = { Position = Vector3.new(4, 3, 0), AssemblyLinearVelocity = Vector3.new(60, 0, 0) }
root.AssemblyLinearVelocity = mine.AssemblyLinearVelocity
for i = 1, 60 do
	camera.CFrame = CFrame.new(math.cos(i / 4) * 14, 8, math.sin(i / 4) * 14)
	Doppler.Step(bend, mine, 1 / 60)
end
Check("your own car: none, wherever you look", bend.Now == 1)
root.AssemblyLinearVelocity = Vector3.zero
Doppler.Step(bend, mine, 1 / 60)
Check("jumping out: it isn't sudden", math.abs(bend.Now - 1) < 0.02, bend.Now)
for _ = 1, 60 do Doppler.Step(bend, mine, 1 / 60) end
Check("jumping out: then it's going away from you", bend.Now < 0.95, bend.Now)
Check("and the clock leaves it alone till it's over", not Doppler.Calm(bend))
mine.AssemblyLinearVelocity = Vector3.zero
for _ = 1, 90 do Doppler.Step(bend, mine, 1 / 60) end
Check("it stops: as it is, and back in step", Doppler.Calm(bend) and Doppler.Step(bend, mine, 1 / 60) == 1)

local radio = Read("src/StarterPlayerScripts/RadioClient.client.luau")
Check("the radio only bends cars", select(2, string.gsub(radio, "Doppler%.New%(%)", "")) == 1 and string.find(radio, "output.Bend = output.Bend or Doppler.New()", 1, true) ~= nil)
Check("the radio leaves a bent song alone", string.find(radio, "bend and not Doppler.Calm(bend) then PASS_DRIFT else DRIFT", 1, true) ~= nil)

print(if failed == 0 then "doppler ok" else failed .. " failed")
if failed > 0 then error(failed .. " failed", 0) end
