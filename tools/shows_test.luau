



local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum

local passed, failed = 0, 0
local function Check(name, ok, more)
	if ok then passed += 1 else failed += 1 print("FAILED: " .. name .. (if more ~= nil then " (" .. tostring(more) .. ")" else "")) end
end



local game = roblox.Instance.new("DataModel")
local workspace, Storage = game:GetService("Workspace"), game:GetService("ReplicatedStorage")
local function Kid(class, name, parent) local new = roblox.Instance.new(class) new.Name = name new.Parent = parent return new end
local road = Kid("Part", "Road", Kid("Folder", "City", workspace))
road.Material = Enum.Material.Asphalt
local car = Kid("Part", "Car", workspace)
car.Size, car.CFrame, car.Material = Vector3.new(6, 4, 12), CFrame.new(40, 233, 10), Enum.Material.Metal
roblox.implementMethod("Workspace", "Raycast", function(_, from, way)
	if way.Y > -1 or from.Y + way.Y > 230 or from.Y < 230 then return nil end
	return { Position = Vector3.new(from.X, 230, from.Z), Normal = Vector3.yAxis, Material = Enum.Material.Asphalt, Instance = road }
end)
roblox.implementMethod("Workspace", "GetPartBoundsInRadius", function() return { car } end)
roblox.implementMethod("Players", "GetPlayers", function() return {} end)
local emitted = 0
roblox.implementMethod("ParticleEmitter", "Emit", function(_, count) emitted += count end)
roblox.implementMethod("Model", "ScaleTo", function() end)
local wavy = setmetatable({ noise = function(x, y, z) return math.clamp(math.sin((x or 0) * 1.7 + (y or 0) * 5.1 + (z or 0) * 3.3) * 0.5, -1, 1) end }, { __index = math })
local warned = {}
local env = { math = wavy, game = game, workspace = workspace, Instance = roblox.Instance, Enum = Enum, warn = function(...) table.insert(warned, table.concat({ ... }, " ")) end,
	RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
	Random = { new = function(seed)
		local n = seed
		local function Next() n = (n * 16807 + 11) % 2147483647 return n / 2147483647 end
		return { NextNumber = function(_, a, b) return (a or 0) + Next() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return a + math.floor(Next() * (b - a + 1)) end }
	end } }
for _, name in { "CFrame", "Vector3", "Vector2", "Color3", "UDim", "UDim2", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "NumberRange" } do env[name] = roblox[name] end

env.task = { wait = function() return 0 end, spawn = function(run, ...) run(...) end }


local ROOT = "src/ReplicatedStorage/Client/"
local function Module(path)
	return setmetatable({ Path = path }, { __index = function(self, key)
		if key == "Parent" then return Module(string.match(path, "^(.*)/[^/]+$") or "") end
		return Module(if path == "" then key else path .. "/" .. key)
	end })
end
local loaded = {}
local function Load(module)
	local path = module.Path
	if loaded[path] == nil then
		local file = ROOT .. path .. ".luau"
		if not fs.isFile(file) then file = ROOT .. path .. "/init.luau" end
		local own = table.clone(env)
		own.script, own.require = Module(path), Load
		setmetatable(own, { __index = getfenv() })
		loaded[path] = luau.load((string.gsub(fs.readFile(file), "\r\n", "\n")), { debugName = file, environment = own })()
	end
	return loaded[path]
end
local function Of(path) return Load(Module("BanShow/" .. path)) end

local posed, square = 0, true
loaded["BanShow/Arm"] = { new = function(part)
	return { Mesh = part, Hand = 24, Upper = 60, Fore = 60, Ring = CFrame.new(), AddClaws = function() end, Hide = function() end,
		Pose = function(_, shoulder, palm, way, face)
			posed += 1
			if shoulder ~= shoulder or palm ~= palm or math.abs(way:Dot(face)) > 0.02 then square = false end
		end }
end }
local Plans, Film, Kit = Of("Plans"), Of("Film"), Of("Kit")
local Zeus, Deep, First = Plans.Zeus, Plans.Sea, Plans.Heaven
local KINDS = { Heaven = { Of("Stage"), Of("Air") }, Zeus = { Of("Zeus/Stage"), Of("Zeus/Air") }, Sea = { Of("Deep/Stage"), Of("Deep/Air") } }



local function Order(plan, name, order)
	for i = 2, #order do Check(name .. ": " .. order[i - 1] .. " before " .. order[i], plan.At[order[i - 1]] < plan.At[order[i]]) end
end
Order(Zeus, "lightning", { "Still", "Static", "Wind", "Lift", "Veil", "Eye", "God", "Hush", "Strike", "Stand", "Crumble", "Gone", "Home" })
Order(Deep, "sea", { "Seep", "Fog", "Hide", "Horn", "Dark", "Fingers", "Close", "Pull", "Sink", "Swell", "Burst", "Second", "Hold", "Gasp", "Down", "Swirl", "Still", "Home" })
Check("the lightning is 9 to 13 seconds", Zeus.Length >= 9 and Zeus.Length <= 13, Zeus.Length)
Check("the sea is 25 to 32", Deep.Length >= 25 and Deep.Length <= 32, Deep.Length)
for name, plan in Plans do
	Check(name .. ": they're gone before the sky comes back", plan.Under < plan.At.Home and plan.At.Home < plan.Length)
	Check(name .. ": the first seconds are small things only", plan.Quake(-plan.Lead + 1, 1) < 0.05)
end
Check("silence before the strike", Zeus.Flash(Zeus.At.Strike - 0.05, 1) == 0 and Zeus.Static(Zeus.At.Strike - 0.1) < 0.01 and Zeus.God(Zeus.At.Strike - 0.2) < 0.01 and Zeus.Shaft(Zeus.At.Strike - 0.1) < 0.01)
Check("the last one struck still stands a moment", Zeus.StrikeAt(Zeus.MOST) + 0.7 < Zeus.At.Crumble)
for i = 1, Zeus.MOST do
	Check("whole until then", Zeus.Crumble(Zeus.At.Crumble - 0.01, i, 1) == 0)
	for n = 1, 6 do Check("and nothing left when they're kicked", Zeus.Crumble(Zeus.Under, i, n) >= 1, Zeus.Crumble(Zeus.Under, i, n)) end
	Check("not burnt before it hits", not Zeus.Charred(Zeus.StrikeAt(i), i) and Zeus.Charred(Zeus.StrikeAt(i) + 0.1, i))
end


local function Flashes(name, level, length)
	local ups, rising = {}, false
	local last = level(0)
	for i = 1, length * 120 do
		local now = level(i / 120)
		if now > last + 0.004 and not rising then rising = true table.insert(ups, i / 120) elseif now < last then rising = false end
		last = now
	end
	local most = 0
	for i, at in ups do
		local count = 0
		for k = i, #ups do if ups[k] < at + 1 then count += 1 end end
		most = math.max(most, count)
	end
	Check(name .. ": never more than three flashes in a second", most <= 3, most)
end
for count = 1, Zeus.MOST do Flashes("lightning on " .. count, function(t) return Zeus.Flash(t, count) end, Zeus.Length) end
Flashes("sea", Deep.Glow, Deep.Length)


for count = 1, Deep.MOST do
	local last, lastHand, far, handFar, bad = {}, {}, 0, 0, false
	for i = 0, Deep.Length * 60 do
		local t = i / 60
		if math.abs(t - Deep.At.Sink) < 0.02 then last, lastHand = {}, {} continue end
		for index = 1, count do
			local at = Deep.Body(t, index, count).Position
			if at ~= at then bad = true end
			if last[index] then far = math.max(far, (at - last[index]).Magnitude) end
			last[index] = at
		end
		for _, side in { 1, -1 } do
			local palm, way, face = Deep.Hand(side, t, count)
			if palm then
				if palm ~= palm or math.abs(way.Magnitude - 1) > 0.01 or math.abs(face.Magnitude - 1) > 0.01 or math.abs(way:Dot(face)) > 0.01 then bad = true end
				if lastHand[side] then handFar = math.max(handFar, (palm - lastHand[side]).Magnitude) end
			end
			lastHand[side] = palm
		end
	end
	Check("sea, " .. count .. ": every hand is square and nothing NaN", not bad)
	Check("sea, " .. count .. ": bodies never jump", far < 4, far)
	Check("sea, " .. count .. ": nor do hands", handFar < 6.5, handFar)
	for index = 1, count do
		local off = 0
		for i = 0, 100 do
			local t = Deep.At.Close + 0.05 + (Deep.Under - Deep.At.Close - 0.1) * i / 100
			if math.abs(t - Deep.At.Sink) < 0.05 then continue end
			local palm = Deep.Hand(if index == 1 then 1 else -1, t, count)
			off = math.max(off, if palm then (palm - Deep.Body(t, index, count).Position).Magnitude else 99)
		end
		Check("sea, " .. count .. ": the fist never lets go of " .. index, off < 12, off)
	end
end
for _, at in Deep.Slams do Check("a slam is through the surface", Deep.Body(at - 0.25, 1, 1).Y > 3 and Deep.Body(at + 0.15, 1, 1).Y < -3, Deep.Body(at + 0.15, 1, 1).Y) end
Check("held under", Deep.Body(20, 1, 1).Y < -25 and Deep.Body(22.2, 1, 1).Y > 8 and Deep.Body(Deep.Under, 1, 1).Y < -60)



for name, kind in KINDS do
	local plan, air = Plans[name], kind[2]
	local _, share0, box0, quiet0 = air.At(-plan.Lead, 1, 0)
	local _, share1, box1, quiet1 = air.At(plan.Length, 1, 0)
	Check(name .. ": the sky is all the city's at both ends", share0 == 0 and share1 == 0 and box0 == nil and box1 == nil and quiet0 == 0 and quiet1 == 0)
	local boxed, hidden, step, was = true, true, 0, 0
	local lastBox, before
	for i = -plan.Lead * 60, plan.Length * 60 do
		local look, share, box = air.At(i / 60, 1, 0)
		step = math.max(step, math.abs(share - was))
		was = share
		if box and share < 0.999 then boxed = false end
		if box ~= lastBox and not (look.Haze > 7.5 or before and before.Haze > 7.5) then hidden = false end
		lastBox, before = box, look
		for _, value in look do if value ~= value then hidden = false end end
	end
	Check(name .. ": another box only while the sky is all the show's", boxed)
	Check(name .. ": and it changes where the air hides it", hidden)
	Check(name .. ": it comes and goes without a step", step < 0.06, step)
end



local function Copy(parent, index, at)
	local model = Kid("Model", "Taken" .. index, parent)
	for name, rest in { Torso = false, Head = CFrame.new(0, 1.5, 0), ["Left Arm"] = CFrame.new(-1.5, 0, 0), ["Right Arm"] = CFrame.new(1.5, 0, 0), ["Left Leg"] = CFrame.new(-0.5, -2, 0), ["Right Leg"] = CFrame.new(0.5, -2, 0) } do
		local part = Kid("Part", name, model)
		part.Size, part.CFrame = Vector3.new(1, 2, 1), at
		if rest then part:SetAttribute("Rest", rest) end
	end
	Kid("Shirt", "Shirt", model)
	model:SetAttribute("Index", index)
	model:SetAttribute("UserId", index)
	model:SetAttribute("Home", at)
	return model
end
local HOME, SPOT, WATER = CFrame.new(3, 233, 5) * CFrame.Angles(0, 1, 0), CFrame.new(20, 230, 20), CFrame.new(-1800, 204, 60)

local store = Kid("Folder", "BanShow", Storage)
local mesh = Kid("MeshPart", "Arm", store)
mesh.Size = Vector3.new(1, 5, 1)
local function Budget(folder)
	local beams, guis, parts, alive = 0, 0, 0, 0
	for _, thing in folder:GetDescendants() do
		if thing:IsA("Beam") and thing.Enabled then beams += 1
		elseif (thing:IsA("SurfaceGui") or thing:IsA("BillboardGui")) and thing.Enabled then guis += 1
		elseif thing:IsA("BasePart") and thing.Transparency < 1 then parts += 1
		elseif thing:IsA("ParticleEmitter") and thing.Enabled then alive += thing.Rate * (thing.Lifetime.Min + thing.Lifetime.Max) / 2 end
	end
	return beams, guis, parts, alive
end
for name, kind in KINDS do
	local plan = Plans[name]
	for _, low in { false, true } do
		for count = 1, math.min(plan.MOST, 3) do
			Kit.Got = if low or count > 1 then setmetatable({}, { __index = function() return true end }) else {}
			local holder = Kid("Folder", "Server", workspace)
			local stage = kind[1].new(workspace, SPOT, low, WATER)
			for i = 1, count do stage:Take(Copy(holder, i, HOME * CFrame.new(6 * i, 0, 0))) end
			local ok, problem = pcall(function()
				local most = { 0, 0, 0, 0 }
				for i = -plan.Lead * 30, plan.Length * 30 do
					stage:Draw(i / 30, CFrame.new(60, 240, 40), if i % 200 > 100 then 1 else 0, stage.Bodies[1].Torso)
					if i % 5 == 0 then
						local now = { Budget(stage.Folder) }
						for n = 1, 4 do most[n] = math.max(most[n], now[n]) end
					end
				end
				if low then
					Check(name .. " on a phone: never more than 600 bits of smoke and spark", most[4] < 600, most[4])
					Check(name .. " on a phone: few enough pictures and parts to draw", most[2] + most[3] < 90, most[2] .. " pictures, " .. most[3] .. " parts, " .. most[1] .. " beams")
				end
			end)
			Check(("%s, %d taken%s: draws every second of it"):format(name, count, if low then ", phone" else ""), ok, problem)
			local fine, why = pcall(function()
				local late = kind[1].new(workspace, SPOT, low, WATER)
				late:Take(Copy(holder, 9, HOME))
				late:Draw(plan.Length * 0.6, CFrame.new(60, 240, 40), 0, nil)
				late:Destroy()
			end)
			Check(name .. ": begun in the middle", fine, why)
			local touch = true
			for _, part in stage.Folder:GetDescendants() do
				if part:IsA("BasePart") and (part.CanCollide or part.CanQuery or part.CanTouch or not part.Anchored) then touch = false end
			end
			Check(name .. ": nothing in it can be touched or hit", touch)
			stage:Destroy()
			holder:Destroy()
			local left = 0
			for _, kid in workspace:GetChildren() do if kid.Name == "BanStage" then left += 1 end end
			Check(name .. ": and nothing is left of it", left == 0, left)
		end
	end
end
Check("the hands are posed, and square", posed > 1000 and square, posed)
local kinds = {}
for _, text in warned do kinds[text] = (kinds[text] or 0) + 1 end
for text, times in kinds do Check("a missing piece is said once, and the show goes on without", times == 1 and string.find(text, "missing", 1, true) ~= nil, text) end
Check("(the pieces are missing here)", next(kinds) ~= nil)



local ONE = { Heaven = function(t) return (if t < First.Hide then HOME else SPOT * First.Body(t, 1, 1)) end,
	Zeus = function(t) return (if t < Zeus.At.Veil then HOME else SPOT * CFrame.new(0, 3, 0)) * Zeus.Body(t, 1) end,
	Sea = function(t) return if t < Deep.At.Hide then HOME elseif Deep.InWater(t) then WATER * Deep.Body(t, 1, 1) else SPOT * CFrame.new(0, 3, 0) * Deep.Body(t, 1, 1) end }
local OWN = CFrame.lookAt(Vector3.new(3, 235, 5), Vector3.new(3, 235, 20))
for name, where in ONE do
	local plan, shots = Plans[name], Film.Shots[name]
	Check(name .. ": filmed from the first moment to the last", shots[1].From == -plan.Lead and shots[#shots].To == plan.Length, shots[#shots].To)
	for i = 2, #shots do Check(name .. ": no gap between two shots", shots[i].From == shots[i - 1].To, shots[i].From) end
	local start, fov = Film.At(name, -plan.Lead, 0, { Own = OWN, Fov = 70, Home = HOME, Spot = SPOT, Water = WATER, Body = where(-plan.Lead) })
	Check(name .. ": it begins as their own view", (start.Position - OWN.Position).Magnitude < 0.01 and start.LookVector:Dot(OWN.LookVector) > 0.999 and fov == 70)
	local seen, inside, off, when, near, nearAt = true, false, nil, nil, 99, nil
	for i = -plan.Lead * 20 + 50, plan.Under * 20 do
		local t = i / 20
		local body = where(t)
		local view, wide = Film.At(name, t, 0, { Own = OWN, Fov = 70, Home = HOME, Spot = SPOT, Water = WATER, Body = body })
		local at = view:PointToObjectSpace(body.Position)
		local up, across = math.deg(math.atan2(math.abs(at.Y), -at.Z)), math.deg(math.atan2(math.abs(at.X), -at.Z))
		if (at.Z > 0 or up > wide / 2 or across > wide / 2 * 1.5) and Film.Veil(name, t) < 0.5 and not (name == "Sea" and not Film.Shot(name, t, 0).Under and body.Position.Y < (if plan.InWater(t) then WATER else SPOT).Y - 1) then seen, off = false, ("%.2f: %.0f up, %.0f across of %.0f"):format(t, up, across, wide) end
		for _, side in { 1, -1 } do
			local palm
			if name == "Heaven" then palm = plan.Hand(side, t) elseif name == "Sea" then palm = plan.Hand(side, t, 1) end
			if palm then
				local hand = (if name == "Sea" and plan.InWater(t) then WATER else SPOT) * palm
				local far = (hand - view.Position).Magnitude
				if far < near then near, nearAt = far, t end
			end
		end
	end
	Check(name .. ": they are always in the picture", seen, off)
	Check(name .. ": and it's never inside a hand", near > 13, tostring(near) .. " at " .. tostring(nearAt))
end
local cut = Film.Shot("Zeus", 6.8, Zeus.APART)
Check("the second one struck gets their own strike", cut.From == 5.98, cut.From)
Check("and it waits for it", Film.Shot("Zeus", 6.3, Zeus.APART).From == 5.3)
local dark, colour = Film.Veil("Zeus", Zeus.Under)
Check("the screen is dark as they go", dark > 0.95 and colour ~= nil, dark)
for name in ONE do Check(name .. ": and clear at the end", Film.Veil(name, Plans[name].Length) == 0) end



for name, cues in { Heaven = Of("Sounds").Cues, Zeus = Of("Zeus/Cues"), Sea = Of("Deep/Cues") } do
	local plan = Plans[name]
	local fine = nil
	for i, cue in cues do
		if not (cue.To > cue.At and cue.At >= -plan.Lead and cue.To <= plan.Length + 0.01 and cue.Volume > 0 and cue.Volume <= 10 and cue.Out > 0 and math.floor(cue.Id) == cue.Id) then fine = i end
	end
	Check(name .. ": every sound starts, stops and fits in it", fine == nil, fine)
end
local quiet = true
for _, cue in Of("Zeus/Cues") do
	if Of("Sounds").Level(cue, Zeus.At.Strike - 0.15) > 0 and cue.Id ~= 9120018411 then quiet = false end
end
Check("nothing but the far rumble in the last breath before the strike", quiet)
Check("a seed gives the same crack to everybody", Kit.Jagged(Vector3.zero, Vector3.new(0, 90, 0), 6, 0.1, 5)[3] == Kit.Jagged(Vector3.zero, Vector3.new(0, 90, 0), 6, 0.1, 5)[3])


for _, name in { "Zeus", "Deep" } do
	local air, plan = Of(name .. "/Air"), Of(name .. "/Plan")
	local sun, moved, lit = nil, 0, 0
	for i = 0, math.floor(plan.Length * 60) do
		local look, share = air.At(i / 60, 1, 0)
		if share > 0.99 then
			if look.Clock ~= sun then moved, lit = moved + 1, math.max(lit, look.Brightness) end
			sun = look.Clock
		end
	end
	Check(name .. ": the sun moves once, in the dark", moved == 1 and lit < 0.15, `{moved} {lit}`)
end

print(("shows: %d passed, %d failed"):format(passed, failed))
if failed > 0 then require("@lune/process").exit(1) end
