

local roblox = require("@lune/roblox")
local fake = require("./fakebody")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local V = Vector3.new
local GUNS = {}
for _, gun in require("./idle_guns") do
	local made: any = { Name = gun.Name, Attributes = {}, Parts = {} }
	for key, value in gun.Attributes do made.Attributes[key] = if type(value) == "table" then V(value[1], value[2], value[3]) else value end
	for _, part in gun.Parts do
		table.insert(made.Parts, { Name = part[1], Size = V(table.unpack(part[2])), At = CFrame.new(table.unpack(part[3])), Seen = part[4] })
	end
	GUNS[gun.Name] = made
end
local DT = 1 / 30
local wrong = {}
local function Check(ok: boolean, say: string, key: string)
	if ok or wrong[key] then return end
	wrong[key] = true
	print("WRONG: " .. say)
end


do
	local acts = fake.Stage().Module("IdleActs")
	for count = 2, 11 do
		for seed = 1, 200 do
			local last, seen = nil, {}
			for turn = 0, 400 do
				local pick = acts.Pick(seed * 7919, turn, count)
				assert(pick >= 1 and pick <= count and pick % 1 == 0, "a pick is one of them")
				assert(pick ~= last, `the same one twice running: {count} of them, player {seed}, turn {turn}`)
				last, seen[pick] = pick, true
			end
			for i = 1, count do assert(seen[i], "every one comes up") end
		end
	end

	local going, now, last, count = acts.New(), 0, nil, 0
	local all = { acts.Empty, acts.EmptyFor(false, false, false), acts.EmptyFor(true, false, false), acts.EmptyFor(false, true, true) }
	local was = nil
	for step = 1, 200000 do
		now += 0.1
		local act = acts.Step(going, 55, now, 0, 1, function() return all[1 + step // 170 % #all] end)
		if act and act ~= was then
			assert(act ~= last, "the same one twice running")
			last = act
			count += 1
		end
		was = act
	end
	assert(count > 1000, "one about every 14 seconds")
	local function Has(list, name) for _, act in list do if act.Name == name then return true end end return false end
	assert(Has(acts.EmptyFor(true, false, false), "Watch") and not Has(acts.EmptyFor(false, true, false), "Watch"), "no looking at a watch he hasn't got")
	assert(Has(acts.EmptyFor(false, true, false), "Rub") and not Has(acts.EmptyFor(true, false, false), "Rub"), "no cold hands without snow")
	assert(not Has(acts.EmptyFor(true, true, true), "Folded"), "no folding arms over heavy armour")
	assert(#acts.EmptyFor(false, false, true) >= 3, "enough left in armour")
	for _, list in { acts.Empty, acts.Pistol, acts.Rifle } do
		for _, act in list do
			assert(act.Length + acts.LATE < acts.EVERY, act.Name .. " is over before the next")
			local at = 0
			for _, key in act.Keys do assert(key.At > at and key.At < act.Length, act.Name .. "'s keys are in order") at = key.At end

			for _, key in act.Keys do for part, pose in key.Pose or {} do
				if part == "RightArm" or part == "LeftArm" then
					assert(if type(pose) == "table" then pose.Hand.Y < 0.7 else pose.X < 90, act.Name .. " puts a hand up")
				end
			end end
		end
	end
	print("Picking: all good")
end


local function Set(gun: string?, width: number, armour: boolean?): (any, any, any, any)
	local stage = fake.Stage()
	local body = fake.Body(width, 1)
	local player = stage.Join(body, 77)
	local tool = gun and fake.Gun(GUNS[gun], body)
	if armour then body:SetAttribute("HeavyArmour", true) end
	return stage, body, tool, player
end

local function Only(stage: any, index: () -> number): { any }
	local acts, seen = stage.Module("IdleActs"), {}
	for _, name in { "GunFor", "EmptyFor" } do
		local real = acts[name]
		acts[name] = function(...)
			table.clear(seen)
			for i, act in real(...) do seen[i] = act end
			return { seen[index()] }
		end
	end
	return seen
end
local function Going(stage: any): (any, number) return stage.Act, stage.ActAt or 0 end
local function Watch(stage: any)
	local acts = stage.Module("IdleActs")
	local step = acts.Step
	acts.Step = function(...)
		stage.Act, stage.ActAt = step(...)
		return stage.Act, stage.ActAt
	end
end
local function Until(stage: any, want: (any, number) -> boolean, most: number): boolean
	for _ = 1, most / DT do
		stage.Step(DT)
		if stage.First then stage.Draw(DT) end
		if want(Going(stage)) then return true end
	end
	return false
end


local STOCK = 0.25
local CHEEK = 0.12
local function Boxes(body: any, tool: any): (number, number)
	local head, chest = { body.Head.CFrame, V(1.2, 1.1, 1.2) }, { body.Torso.CFrame, body.Torso.Size - V(0.1, 0.1, 0.1) }
	local inHead, inChest = 0, 0
	for _, part in tool.Kids do
		if part.ClassName ~= "Part" or part.Transparency >= 1 then continue end
		inHead = math.max(inHead, fake.Overlap({ part.CFrame, part.Size }, head))
		inChest = math.max(inChest, fake.Overlap({ part.CFrame, part.Size }, chest))
	end
	return inHead, inChest
end
local function End(arm: any): any return arm.CFrame * V(0, -arm.Size.Y / 2, 0) end
local tried = 0
for name, gun in GUNS do
	for _, case in { { 1 }, { 0.85 }, { 1.25 }, { 1, true } } do
		local stage, body, tool = Set(name, case[1], case[2])
		local index = 1
		local list = Only(stage, function() return index end)
		Watch(stage)
		for _ = 1, 40 do stage.Step(DT) end
		local head, chest = Boxes(body, tool)
		local grip = tool.Handle.CFrame * tool:GetAttribute("RightHand")
		local reach = (End(body["Right Arm"]) - grip).Magnitude
		repeat
			assert(Until(stage, function(act) return act ~= nil end, 60), `{name}: nothing to do with it (number {index})`)
			local act = stage.Act
			while stage.Act do
				local inHead, inChest = Boxes(body, tool)
				Check(inHead <= head + CHEEK, `{name} {act.Name}, build {case[1]}: {inHead} into the head at {stage.ActAt}`, act.Name .. "inHe")
				Check(inChest <= chest + STOCK, `{name} {act.Name}, build {case[1]}: {inChest} into the chest at {stage.ActAt}, {chest} usually`, act.Name .. "inCh")
				local far = (End(body["Right Arm"]) - tool.Handle.CFrame * tool:GetAttribute("RightHand")).Magnitude
				Check(far <= reach + 0.45, `{name} {act.Name}, build {case[1]}: the hand is {far} from the grip at {stage.ActAt}, {reach} usually`, act.Name .. "far ")
				stage.Step(DT)
			end
			tried += 1
			index += 1
		until index > #list
	end
end
print(`Guns: {tried} looked over, none through a head or a chest, the hand always on the grip`)


for _, width in { 0.85, 1, 1.25 } do
	local stage, body = Set(nil, width)
	stage.Snow = 1
	local index = 1
	local list = Only(stage, function() return index end)
	Watch(stage)
	repeat
		assert(Until(stage, function(act, t) return act ~= nil and t > act.Length * 0.42 end, 60), "nothing to do")
		local act = stage.Act
		local right, left = body["Right Arm"], body["Left Arm"]
		local size = V(right.Size.X * 0.8, right.Size.Y, right.Size.Z * 0.8)
		if table.find({ "Knuckles", "Rub", "Clasped", "Folded" }, act.Name) then
			Check(fake.Overlap({ right.CFrame, right.Size }, { left.CFrame, left.Size }) > 0.02, `{act.Name}, build {width}: the hands don't meet`, act.Name .. "fake")
		end
		if act.Name == "Dust" then
			local gap = -body.Torso.CFrame:PointToObjectSpace(End(right)).Z - body.Torso.Size.Z / 2 - right.Size.Z / 2
			Check(gap < 0.2, `Dust, build {width}: {gap} short of the jacket`, act.Name .. "gap ")
		end
		local sunk = fake.Overlap({ right.CFrame, size }, { body.Head.CFrame, V(1.2, 1.1, 1.2) })
		Check(sunk < 0.06, `{act.Name}, build {width}: an arm {sunk} in the face`, act.Name .. "sunk")
		Until(stage, function(now) return now == nil end, 20)
		index += 1
	until index > #list
end
print("Empty hands: all good")


local function Same(a: any, b: any): boolean return (a.Position - b.Position).Magnitude < 0.02 and a.LookVector:Dot(b.LookVector) > 0.9999 end
local EMPTY_ENDS: { [string]: (any, any, any) -> () } = {
	walking = function(_, body) body.HumanoidRootPart.AssemblyLinearVelocity = V(0, 0, -8) end,
	crouching = function(_, body) body:SetAttribute("Crouching", true) end,
	["hands up"] = function(_, body) body:SetAttribute("HandsUp", true) end,
	carrying = function(_, body) body:SetAttribute("Carrying", true) end,
	downed = function(_, body) body:SetAttribute("Downed", true) end,
	["being hit"] = function(_, body) body.Humanoid.Health -= 10 end,
	["being shot at"] = function(stage, body) body:SetAttribute("UnderFireAt", stage.Now) end,
	sitting = function(_, body) body.Humanoid.SeatPart = body.Torso end,
	["an emote"] = function(_, body) body.Humanoid.Animator.Tracks = { { Priority = { Value = 2 } } } end,
	["a menu"] = function(_, _, player) player:SetAttribute("InMenu", true) end,
}
for name, ends in EMPTY_ENDS do
	local stage, body, _, player = Set(nil, 1)
	Watch(stage)
	assert(Until(stage, function(act, t) return act ~= nil and t > 1 end, 60), "nothing to do")
	ends(stage, body, player)
	Until(stage, function() return false end, 0.3)
	assert(stage.Act == nil, name .. " doesn't end it")
end
local GUN_ENDS: { [string]: (any, any, any, any) -> () } = {
	aiming = function(stage, _, tool) stage.Aim = true tool:SetAttribute("ADS", true) end,
	reloading = function(stage, _, tool) tool:SetAttribute("LocalReloadEnd", stage.Now + 1.6) end,
	racking = function(stage, _, tool) tool:SetAttribute("LocalRackEnd", stage.Now + 0.4) end,
	sprinting = function(_, body) body.HumanoidRootPart.AssemblyLinearVelocity = V(0, 0, -26) end,
	["being hit"] = function(_, body) body.Humanoid.Health -= 10 end,
	["a menu"] = function(_, _, _, player) player:SetAttribute("InMenu", true) end,
	["hands up"] = function(_, body) body:SetAttribute("HandsUp", true) end,
	["switching the light"] = function(_, _, tool) tool:SetAttribute("RailOff", true) end,
	["robbing a clerk"] = function(_, body) body:SetAttribute("TestRobbing", true) end,
	["putting it away"] = function(stage, _, tool)
		tool.Parent = nil
		stage.Step(DT)
		assert(next(stage.Module("IdleActs").Up) == nil, "a gun put away is still waiting for a shot")
		stage.Act = nil
	end,
}
for name, ends in GUN_ENDS do
	local stage, body, tool, player = Set("M4A1", 1)
	Watch(stage)
	assert(Until(stage, function(act, t) return act ~= nil and t > 1.2 end, 60), "nothing to do")
	ends(stage, body, tool, player)
	Until(stage, function() return false end, 0.25)
	assert(stage.Act == nil and next(stage.Module("IdleActs").Up) == nil, name .. " doesn't end it")
end

for _, case in { "seen", "Transparency", "LocalTransparencyModifier" } do
	local stage, body = Set(nil, 1)
	local phone = nil
	for i, act in stage.Module("IdleActs").Empty do if act.Name == "Phone" then phone = i end end
	Only(stage, function() return phone end)
	Watch(stage)
	if case ~= "seen" then body["Right Arm"][case] = 1 end
	assert(Until(stage, function(act, t) return act ~= nil and t > 3 end, 60), "nothing to do")
	assert((body.Parent:FindFirstChild("IdlePhone") ~= nil) == (case == "seen"), "the phone: " .. case)
	if case == "seen" then
		body["Right Arm"].Transparency = 1
		stage.Step(DT)
		assert(body.Parent:FindFirstChild("IdlePhone") == nil, "a hidden body's phone is still there")
	end
end
print("Ending: all good")



for _, name in { "M4A1", "Glock 17" } do
	for _, first in { false, true } do
		local stage, body, tool = Set(name, 1)
		stage.First = first
		local acts = stage.Module("IdleActs")
		Watch(stage)
		local steps = 0
		repeat
			stage.Step(DT)
			if first then stage.Draw(DT) end
			steps += 1
			assert(steps < 60 / DT, "nothing to do")
		until stage.Act and stage.ActAt > 1.5

		local plain, plainBody, plainTool = Set(name, 1)
		plain.First = first
		plain.Module("IdleActs").GunFor = function() return {} end
		for _ = 1, steps do
			plain.Step(DT)
			if first then plain.Draw(DT) end
		end
		local moved = (tool.Handle.CFrame.Position - plainTool.Handle.CFrame.Position).Magnitude
		acts.Raise(tool)
		fake.Settle(body)
		fake.Settle(plainBody)
		assert(Same(tool.Handle.CFrame, plainTool.Handle.CFrame), `{name}: a shot leaves from the wrong place`)
		assert(next(acts.Up) == nil and acts.Open[tool] == nil, "something is left over")
		if first then
			local checked = 0
			for i, part in stage.Camera.Viewmodel.Kids do
				local other = plain.Camera.Viewmodel.Kids[i]
				if part.ClassName ~= "Part" or string.find(part.Name, "Arm") or part.Name == "Magazine" or part.Name == "Slide" then continue end
				local gap = (part.CFrame.Position - other.CFrame.Position).Magnitude
				assert(gap < 0.06, `{name}: the gun on the screen isn't back up ({part.Name} {gap})`)
				checked += 1
			end
			assert(checked > 3, "no gun on the screen")
		end
		assert(not Until(stage, function(act) return act ~= nil end, acts.GUN_WAIT - 1), "straight back to fiddling with it")
		print(`{name}{if first then " on your screen" else ""}: {moved} away, back up at once`)
	end
end



local CLEAR = 0.22

local GLANCE = 2.5
local function Over(at: any, size: any, way: any): boolean
	local first, last = 0, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local from, along, half = at[axis], way[axis], size[axis] / 2
		if math.abs(along) < 1e-6 then
			if math.abs(from) > half then return false end
		else
			local a, b = (-half - from) / along, (half - from) / along
			first, last = math.max(first, math.min(a, b)), math.min(last, math.max(a, b))
		end
	end
	return first < last
end
for name, gun in GUNS do
	local stage, _, tool = Set(name, 1)
	stage.First = true
	local index = 1
	local list = Only(stage, function() return index end)
	Watch(stage)
	local function Nearest(): number
		local eye, near = stage.Camera.CFrame.Position, math.huge
		for _, part in stage.Camera.Viewmodel.Kids do
			if part.ClassName ~= "Part" or part.Transparency >= 1 or string.find(part.Name, "Arm") then continue end
			local at, half = part.CFrame:PointToObjectSpace(eye), part.Size / 2
			local out = V(math.max(math.abs(at.X) - half.X, 0), math.max(math.abs(at.Y) - half.Y, 0), math.max(math.abs(at.Z) - half.Z, 0))
			near = math.min(near, out.Magnitude)
		end
		return near
	end
	local function InTheWay(): boolean
		local eye = stage.Camera.CFrame
		for _, part in stage.Camera.Viewmodel.Kids do
			if part.ClassName == "Part" and part.Transparency < 1 and Over(part.CFrame:PointToObjectSpace(eye.Position), part.Size, part.CFrame:VectorToObjectSpace(eye.LookVector)) then return true end
		end
		return false
	end
	for _ = 1, 40 do stage.Step(DT) stage.Draw(DT) end
	local usual = Nearest()
	repeat
		assert(Until(stage, function(act) return act ~= nil end, 60), "nothing to do")
		local act, over = stage.Act, 0
		local looking = act.Name == "Magazine" or act.Name == "Chamber" or act.Name == "Look"
		while stage.Act do
			local near = Nearest()
			if InTheWay() then over += DT end
			Check(looking or over <= GLANCE, `{name} {act.Name}: over the middle of the screen for {over} seconds by {stage.ActAt}`, act.Name .. "over")
			Check(near >= math.min(usual, CLEAR), `{name} {act.Name}: {near} from the camera at {stage.ActAt}, {usual} usually`, act.Name .. "near")
			stage.Step(DT)
			stage.Draw(DT)
		end
		index += 1
	until index > #list
end
print("On your screen: all good")


do
	local told = {}
	for screen = 1, 2 do
		local stage = fake.Stage()
		local mine, theirs = fake.Body(1, 1), fake.Body(1, 1)

		stage.Join(if screen == 1 then mine else theirs, if screen == 1 then 501 else 502)
		stage.Join(if screen == 1 then theirs else mine, if screen == 1 then 502 else 501)
		fake.Gun(GUNS["M4A1"], theirs)
		told[screen] = {}
		for step = 1, 90 / DT do
			stage.Step(DT)
			if step % 15 == 0 then table.insert(told[screen], { mine["Right Arm"].CFrame.Position - mine.Torso.CFrame.Position, theirs["Right Arm"].CFrame.Position - theirs.Torso.CFrame.Position }) end
		end
	end
	local most = 0
	for i, a in told[1] do for who = 1, 2 do most = math.max(most, (a[who] - told[2][i][who]).Magnitude) end end
	assert(most < 0.25, `two screens show different things: {most} apart`)
	print(`Two screens: never more than {most} apart`)
end
assert(next(wrong) == nil, "see above")
print("Idle acts: all good")
