


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local NPCActs = luau.load(fs.readFile("src/ReplicatedStorage/Client/NPCActs.luau"), {
	debugName = "NPCActs", environment = { CFrame = CFrame, Vector3 = Vector3 },
})()

local function Box(x0, x1, y0, y1, z0, z1)
	return { x0, y0, z0, x1, y1, z1 }
end
local SHOPS = {
	Clerk = {
		Top = 0.6, Till = Vector3.new(-2.3, 1.1, -1.78), Turn = 12, Fore = 0.05,
		Solid = {
			Counter = Box(-4.6, 3.4, -2.7, 0.4, -2.7, -0.9), Top = Box(-4.6, 3.4, 0.4, 0.6, -2.9, -0.7), Return = Box(-4.7, -2.6, -2.7, 0.6, -0.9, 1.5),
			Till = Box(-2.98, -1.62, 0.6, 1.4, -2.37, -1.25), Screen = Box(-2.25, -1.6, 1.4, 2.15, -2, -1.73),
			ShelfLow = Box(-3.3, 4.1, -0.5, -0.3, 0.6, 1.5), Shelf = Box(-3.3, 4.1, 1.1, 1.3, 0.6, 1.5), ShelfHigh = Box(-3.3, 4.1, 2.7, 2.9, 0.6, 1.5),
		},
	},
	Mo = {
		Top = -0.18, Turn = 180, OneHand = true, Room = 0.75,
		Solid = { Counter = Box(-7.98, 6.2, -2.99, -0.37, -3.71, -1.35), Top = Box(-8.11, 6.64, -0.59, -0.18, -4.07, -0.6), Wall = Box(-8, 6, -3, 6, 3.57, 4) },
	},
	Hollis = {
		Top = -0.25, Turn = 180, OneHand = true, Room = 0.75,
		Solid = { Counter = Box(-6, 6, -3.05, -0.55, -3.7, -1.5), Top = Box(-6.3, 6.3, -0.55, -0.25, -4, -1.2), Till = Box(-5.05, -3.75, -0.25, 0.45, -2.95, -1.85), Wall = Box(-12, 12, -3, 10, 6.4, 7) },
	},
	Jeoffrey = { Top = -9, Turn = 180, OneHand = true, Room = -1.4, Solid = { Wall = Box(-5, 5, -2, 6, 0.65, 2) } },
	Homeless = { Top = -9, Turn = 4, Solid = { Wall = Box(-5, 5, -2, 6, 0.65, 2) } },
}
local STAND = { Right = CFrame.identity, Left = CFrame.identity, RightLeg = CFrame.identity, LeftLeg = CFrame.identity }
local function Lean(degrees) return CFrame.Angles(math.rad(degrees), 0, 0) end
local SIT = { Right = Lean(25), Left = Lean(25), RightLeg = Lean(90), LeftLeg = Lean(90) }
local HANG = { Right = Vector3.new(4, 0, 3), Left = Vector3.new(3, 0, 3), Body = Vector3.zero, Head = Vector3.zero }
local SLUMP = { Right = Vector3.zero, Left = Vector3.zero, Body = Vector3.new(-2, 0, 1), Head = Vector3.new(-20, 6, 4) }


local function Depth(arm, space, box, from)
	local px, py, pz, a, b, c, d, e, f, g, h, i = (if space then space:Inverse() * arm else arm):GetComponents()
	if px ~= px then return px end
	local x0, y0, z0, x1, y1, z1 = box[1], box[2], box[3], box[4], box[5], box[6]
	if px + 1.3 < x0 or px - 1.3 > x1 or py + 1.3 < y0 or py - 1.3 > y1 or pz + 1.3 < z0 or pz - 1.3 > z1 then return 0 end
	local worst = 0
	for x = -0.5, 0.5, 0.25 do
		for z = -0.5, 0.5, 0.25 do
			for y = -1, from, 0.25 do
				local X, Y, Z = px + a * x + b * y + c * z, py + d * x + e * y + f * z, pz + g * x + h * y + i * z
				worst = math.max(worst, math.min(X - x0, x1 - X, Y - y0, y1 - Y, Z - z0, z1 - Z))
			end
		end
	end
	return worst
end
local CHEST, HEAD = Box(-1, 1, -1, 1, -0.5, 0.5), Box(-0.6, 0.6, -0.62, 0.62, -0.6, 0.6)

local SCENES = {
	{ "Clerk", { { "Robbed", 7.5 }, { "Done", 12 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Robbed", 0.3 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Robbed", 3.3 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Cower", 3 }, { "Empty", 2.6 }, { "Cower", 2 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Robbed", 2.6 }, { "Gun", 2 }, { "Tuck", 0.9 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Gun", 1 }, { "Duck", 2 }, { "Rest", 1.2 } } },

	{ "Clerk", { { "Gun", 1 }, { "Duck", 4 }, { "Rest", 2 }, { "Robbed", 3 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Gun", 1 }, { "Tuck", 0.9 }, { "Rest", 5 }, { "Robbed", 3 }, { "Rest", 1.2 } } },
	{ "Clerk", { { "Robbed", 3.3 }, { "Rest", 1 }, { "Robbed", 3 }, { "Rest", 1.2 } } },
	{ "Mo", { { "Gun", 1.3 }, { "Aim", 0.5 }, { "Twirl", 1.15 }, { "Rest", 1.2 } } },
	{ "Mo", { { "Duck", 2 }, { "Rest", 1.2 } } },
	{ "Hollis", { { "Gun", 1.3 }, { "Aim", 0.5 }, { "Twirl", 1.15 }, { "Rest", 1.2 } } },
	{ "Jeoffrey", { { "Gun", 1.3 }, { "Aim", 0.5 }, { "Twirl", 1.15 }, { "Rest", 1.2 } } },
	{ "Jeoffrey", { { "Duck", 2 }, { "Rest", 1.2 } } },
	{ "Homeless", { { "Held", 2 }, { "Paid", 3.4 }, { "Rest", 1.2 } } },
	{ "Homeless", { { "Held", 2 }, { "Nothing", 3.2 }, { "Rest", 1.2 } } },
	{ "Homeless", { { "Held", 0.4 }, { "Again", 2.8 }, { "Rest", 1.2 } } },
}
local TARGETS = {
	Clerk = { Vector3.new(0, 0, -7), Vector3.new(6, 0, -7), Vector3.new(-7, 0, -6) },
	Mo = { Vector3.new(0, 0, -8), Vector3.new(16, 0, -10), Vector3.new(-5, 0, -7), Vector3.new(12, -0.5, -2) },
	Hollis = { Vector3.new(0, 0, -8), Vector3.new(9, 0, -30), Vector3.new(-9, 0, -20), Vector3.new(8, 0, -3) },
	Jeoffrey = { Vector3.new(0, 0, -6), Vector3.new(7, 0, -7), Vector3.new(-8, 0, -5) },
	Homeless = { Vector3.new(0, 1.5, -4), Vector3.new(3, 1.5, -3) },
}

local GIVE, PASSING, PASS_TIME = 0.22, 0.42, 0.25
local stills = {}
local bad, fastest = {}, 0

local function Parts(cf) return { cf:GetComponents() } end
local function Run(scene, target, style, rate, record)
	local shop = SHOPS[scene[1]]
	local sitting = scene[1] == "Homeless"
	local context = { Target = target, Top = shop.Top, Till = shop.Till, Turn = shop.Turn, OneHand = shop.OneHand, Fore = shop.Fore, Room = shop.Room }
	local player = NPCActs.New(if sitting then SLUMP else HANG, if sitting then SIT else STAND, style)
	local rests = if sitting then SIT else STAND
	local last = nil
	local since = {}
	for index, part in scene[2] do
		local t, shot = 0, 0.27
		while t < part[2] do
			if part[1] == "Gun" and t >= shot then
				NPCActs.Kick(player)
				shot += 0.25
			end
			local frame = NPCActs.Step(player, part[1], t, 1 / rate, context)
			local what = `{scene[1]} {part[1]}`
			local function Note(arm, name, depth)
				if depth ~= depth then error(what .. ": not a number") end
				local key = `{what}: {arm} in {name}`
				since[key] = if depth > GIVE then (since[key] or 0) + 1 / rate else 0
				if (depth > PASSING or since[key] > PASS_TIME) and depth > (bad[key] and bad[key][1] or 0) then bad[key] = { depth, t, style, target } end
			end
			for arm, cf in { right = frame.RightArm, left = frame.LeftArm } do
				Note(arm, "body", Depth(cf, frame.Torso, CHEST, -0.2))
				Note(arm, "head", Depth(cf, frame.HeadAt, HEAD, 0.6))
				for name, box in shop.Solid do Note(arm, name, Depth(cf, nil, box, 1)) end
			end
			if part[1] ~= "Rest" or index == #scene[2] then
				for name, box in shop.Solid do Note("head", name, Depth(frame.HeadAt, nil, box, 0.6) - 0.1) end
			end

			local hand = frame.RightArm * Vector3.new(0, -1, 0)
			if last and rate == 60 then
				local speed = (hand - last).Magnitude * rate
				if part[1] ~= "Gun" and speed > fastest then fastest = speed end
				if speed > 90 then error(`{what}: the hand jumps at {t}`) end
			end
			last = hand
			if record then
				for _, at in record[part[1]] or {} do
					if t <= at and at < t + 1 / rate then
						local function Leg(side, turn)
							return Parts(frame.Torso * CFrame.new(side, -1, 0) * turn * (if side == 1 then rests.RightLeg else rests.LeftLeg) * CFrame.new(-0.5 * side, -1, 0))
						end
						table.insert(stills, { Name = `{part[1]} {at}`, Shop = scene[1], Torso = Parts(frame.Torso), Head = Parts(frame.HeadAt), Right = Parts(frame.RightArm), Left = Parts(frame.LeftArm),
							RightLeg = Leg(1, frame.RightLeg), LeftLeg = Leg(-1, frame.LeftLeg),
							Gun = frame.Gun and Parts(frame.Gun), Bag = frame.Bag and Parts(frame.Bag), Cash = frame.Cash and Parts(frame.Cash) })
					end
				end
			end
			t += 1 / rate
		end
	end
	local rest = NPCActs.Finish(player)
	local home = if sitting then Vector3.new(3, 0, 3) else HANG.Right
	if (rest.Right - home).Magnitude > 9 or (rest.Left - home).Magnitude > 9 then error(`{scene[1]}: arms didn't come back: {rest.Right} {rest.Left}`) end
end


if process.args[1] == "stills" then
	local want = {
		Robbed = { 0.08, 0.2, 0.35, 0.9, 1.45, 1.8, 2.5, 2.85, 3.2 }, Done = { 0.2, 0.4, 1.2, 2.6, 9 }, Gun = { 0.05, 0.1, 0.15, 0.2, 0.27, 0.3, 0.6 },
		Twirl = { 0.15, 0.35, 0.6, 0.8 }, Held = { 0.1, 0.5, 1.5 }, Paid = { 0.4, 1, 3 }, Nothing = { 0.4, 1.4 }, Empty = { 0.15, 0.6 },
	}
	for _, i in { 1, 5, 7, 9, 10 } do Run(SCENES[i], TARGETS[SCENES[i][1]][1], 0, 60, want) end
	fs.writeFile(process.args[2], serde.encode("json", stills))
	return
end
for _, scene in SCENES do
	for _, target in TARGETS[scene[1]] do
		for style = 0, 3 do Run(scene, target, style, if style == 3 then 15 else 60) end
	end
end
local lines = {}
for key, value in bad do table.insert(lines, `{key}: {string.format("%.2f", value[1])} studs at {string.format("%.2f", value[2])} s (style {value[3]}, target {value[4]})`) end
table.sort(lines)
if #lines > 0 then
	print(table.concat(lines, "\n"))
	error(`{#lines} clips`)
end
print(`ok: {#SCENES} scenes, fastest hand {math.round(fastest)} studs a second`)
