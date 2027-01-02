



local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local fake = require("./fakebody")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local V = Vector3.new
local DT = 1 / 60
local GUNS = {}
for _, gun in require("./idle_guns") do
	local made: any = { Name = gun.Name, Attributes = {}, Parts = {} }
	for key, value in gun.Attributes do made.Attributes[key] = if type(value) == "table" then V(value[1], value[2], value[3]) else value end
	for _, part in gun.Parts do
		table.insert(made.Parts, { Name = part[1], Size = V(table.unpack(part[2])), At = CFrame.new(table.unpack(part[3])), Seen = part[4] })
	end
	GUNS[gun.Name] = made
end
local EYE = V(0, 4.5, 0)


do
	local rate = fake.Stage().Module("PoseRate")
	local function Look(degrees: number) rate.Look(CFrame.new(EYE) * CFrame.Angles(0, math.rad(degrees), 0), 70) end
	Look(0)
	Look(0)
	assert(not rate.Unseen(EYE + V(0, 0, -300)), "in front, however far")
	assert(not rate.Unseen(EYE + V(0, 0, 79)), "behind but near: their feet are heard")
	assert(rate.Unseen(EYE + V(0, 0, 81)), "behind and far")
	assert(not rate.Unseen(EYE + V(200, 0, 1)), "beside you")
	Look(40)
	assert(not rate.Unseen(EYE + V(0, 0, 300)), "nobody is left out while the view whips round")
	Look(41)
	assert(rate.Unseen(EYE + V(0, 0, 300)), "and then they are again")
	rate.Look(CFrame.new(EYE) * CFrame.Angles(0 / 0, 0, 0), 70)
	assert(not rate.Unseen(EYE + V(0, 0, 300)), "a broken view leaves nobody out")
	Look(0)
	Look(0)
	assert(rate.Small(EYE + V(0, 0, -230)) and not rate.Small(EYE + V(0, 0, -210)), "small from 220 studs")
	rate.Look(CFrame.new(EYE), 15)
	assert(not rate.Small(EYE + V(0, 0, -900)), "not through a scope")

	local who: any, given, times, longest = { Parent = true }, 0, 0, 0
	for _ = 1, 6000 do
		local step = rate.Step(who, DT, true)
		if step then given, times, longest = given + step, times + 1, math.max(longest, step) end
	end
	assert(math.abs(given - 100) < 0.2, `the seconds add up: {given}`)
	assert(times > 850 and times < 1400 and longest < 0.121, `{times} times in 100 seconds, {longest} at most between two`)
	rate.Step(who, DT, true)
	assert(rate.Step(who, DT, false) >= DT, "in sight: at once, with what it's owed")
	print("The rule: all good")
end




local NAMES = { "Right Shoulder", "Left Shoulder", "Neck", "Right Hip", "Left Hip" }
type Case = { Name: string, Gun: string?, Mods: string?, Away: number?, Do: (any, any, any, number) -> (), Often: boolean?, Seconds: number }
local function Play(case: Case, hidden: boolean): { { [string]: any } }
	math.randomseed(7)
	local stage = fake.Stage()
	local me, them = fake.Body(1, 1), fake.Body(1, 1)
	stage.Join(me, 1)
	stage.Join(them, 2)
	them.HumanoidRootPart.Fields.CFrame = CFrame.new(0, 3, -(case.Away or 100))
	local tool = if case.Gun then fake.Gun(GUNS[case.Gun], them) else nil
	if tool and case.Mods then tool:SetAttribute("Mods", case.Mods) end
	local function Face(degrees: number) stage.Camera.CFrame = CFrame.new(EYE) * CFrame.Angles(0, math.rad(degrees), 0) end
	Face(0)
	for _ = 1, 3 do stage.Step(DT) end
	local frames, posed = {}, 0
	local total = math.floor(case.Seconds / DT)
	for step = 1, total do
		case.Do(stage, them, tool, step * DT)
		Face(if hidden then 180 else 0)
		stage.Step(DT)
		if step > 2 and them.Torso["Right Shoulder"].Transform ~= CFrame.new() then posed += 1 end
	end
	local often = posed / (total - 2)
	if hidden and case.Often then
		assert(often > 0.99, `{case.Name}: posed in only {math.round(often * 100)}% of the frames`)
	elseif hidden then
		assert(often < 0.25 and often > 0.1, `{case.Name}: posed in {math.round(often * 100)}% of the frames`)
	end

	for step = 1, 40 do
		local turned = math.max(180 - step * 5.5, 0)
		case.Do(stage, them, tool, case.Seconds + step * DT)
		Face(if hidden then turned else 0)
		stage.Step(DT)
		if turned < 60 then
			local at = {}
			for _, name in NAMES do at[name] = them.Torso[name].Transform end
			at.Root = them.HumanoidRootPart.RootJoint.Transform
			if tool and tool.Parent == them then at.Gun = them.Torso.CFrame:ToObjectSpace(tool.Handle.CFrame) end
			table.insert(frames, at)
		end
	end
	return frames
end
local function Nothing() end
local CASES: { Case } = {
	{ Name = "stood about", Seconds = 3, Do = Nothing },
	{ Name = "a rifle held", Gun = "M4A1", Seconds = 3, Do = Nothing },
	{ Name = "taken aim", Gun = "M4A1", Seconds = 2, Do = function(_, them, _, t) them:SetAttribute("GunAiming", t > 2.25) them:SetAttribute("AimPitch", if t > 2.25 then 0.4 else 0) end },
	{ Name = "firing as you turn", Gun = "M4A1", Seconds = 2, Do = function(_, them, tool, t) them:SetAttribute("GunAiming", true) tool:SetAttribute("ShotCount", if t > 2.25 then 1 else 0) end },
	{ Name = "put away as you turn", Gun = "M4A1", Seconds = 2, Do = function(_, _, tool, t) if t > 2.2 then tool.Parent = nil end end },
	{ Name = "a laser on it", Gun = "M4A1", Mods = "RedLaser", Seconds = 1, Do = Nothing, Often = true },
	{ Name = "a light on it", Gun = "M4A1", Mods = "Scope,WeaponLight", Seconds = 1, Do = Nothing, Often = true },
	{ Name = "near", Gun = "M4A1", Away = 60, Seconds = 1, Do = Nothing, Often = true },
}
for _, case in CASES do
	local seen, hidden = Play(case, false), Play(case, true)
	assert(#seen > 10 and #seen == #hidden)
	local function Apart(a: any, b: any): number
		local most = 0
		for name, joint in a do
			if not b[name] then return math.huge end

			for _, point in { V(0, -1.5, 0), V(0, 0, 1.5) } do most = math.max(most, (joint * point - b[name] * point).Magnitude) end
		end
		return most
	end

	local worst = 0
	for i, at in hidden do
		local nearest = math.huge
		for j = math.max(i - 6, 1), math.min(i + 6, #seen) do nearest = math.min(nearest, Apart(at, seen[j])) end
		worst = math.max(worst, nearest)
	end
	assert(worst < 0.06, `{case.Name}: {worst} studs from where they should be once you've turned round`)
	print(`{case.Name}: never more than {math.round(worst * 1000) / 1000} studs out`)
end


do
	local stage = fake.Stage()
	local me, them = fake.Body(1, 1), fake.Body(1, 1)
	stage.Join(me, 1)
	stage.Join(them, 2)
	them.HumanoidRootPart.Fields.CFrame = CFrame.new(0, 3, 100)
	local tool = fake.Gun(GUNS["M4A1"], them)
	local acts, held, tried = stage.Module("IdleActs"), nil, 0
	for step = 1, 200 do
		stage.Step(DT)
		local posed = them.Torso["Right Shoulder"].Transform ~= CFrame.new()
		if step > 100 and posed then held = them.Torso.CFrame:ToObjectSpace(tool.Handle.CFrame) end
		if held and not posed then
			acts.Raise(tool)
			fake.Settle(them)
			local at = them.Torso.CFrame:ToObjectSpace(tool.Handle.CFrame)
			assert((at.Position - held.Position).Magnitude < 0.1 and at.ZVector:Dot(held.ZVector) > 0.99, "it goes off somewhere else")
			tried += 1
		end
	end
	assert(tried > 50, "nothing was left out")
	print("A shot from behind: all good")
end


do
	local function Hold(view: number): { any }
		local stage = fake.Stage()
		local me, them = fake.Body(1, 1), fake.Body(1, 1)
		stage.Join(me, 1)
		stage.Join(them, 2)
		them.HumanoidRootPart.Fields.CFrame = CFrame.new(0, 3, -260)
		local tool = fake.Gun(GUNS["M4A1"], them)
		stage.Camera.FieldOfView = view
		local list = {}
		for step = 1, 240 do
			them:SetAttribute("GunAiming", step > 120)
			stage.Step(DT)
			table.insert(list, them.Torso.CFrame:ToObjectSpace(tool.Handle.CFrame).Position)
		end
		return list
	end
	local whole, rough = Hold(20), Hold(70)
	local worst, last = 0, (whole[240] - rough[240]).Magnitude
	for i, at in whole do worst = math.max(worst, (at - rough[i]).Magnitude) end
	assert(worst > 0, "nothing was saved")
	assert(worst < 1.2 and last < 0.02, `{worst} studs behind as it comes up, {last} at rest`)
	print(`Far off: {math.round(worst * 100) / 100} studs behind for a fifteenth of a second as it comes up, {math.round(last * 1000) / 1000} at rest`)
end


do
	local stage = fake.Stage()
	local me, them = fake.Body(1, 1), fake.Body(1, 1)
	stage.Join(me, 1)
	stage.Join(them, 2)
	local BodyPoses = stage.Module("BodyPoses")
	for _ = 1, 10 do stage.Step(DT) end
	assert(BodyPoses.Calm(them), "nothing going on")
	for _, what in { "Crouching", "HandsUp", "MeleeBlocking" } do
		them:SetAttribute(what, true)
		stage.Step(DT)
		assert(not BodyPoses.Calm(them), what .. " is missed")
		them:SetAttribute(what, nil)
		stage.Step(DT)
		assert(BodyPoses.Calm(them), what .. " never ends")
	end
	assert(next(them.AttributeHeard.Runs), "nobody's listening")
	them.Parent = nil
	table.remove(stage.Players, 2)
	stage.Step(DT)
	assert(next(them.AttributeHeard.Runs) == nil, "still listening to somebody who's gone")

	stage = fake.Stage()
	local GunSpread = stage.Module("GunSpread")
	GunSpread.Window = function(character) return if character.Humanoid.SeatPart then 1 else nil end
	me, them = fake.Body(1, 1), fake.Body(1, 1)
	stage.Join(me, 1)
	stage.Join(them, 2)
	fake.Gun(GUNS["M4A1"], them)
	them:SetAttribute("HeadLook", roblox.Vector2.new(0, 0))
	for _ = 1, 30 do stage.Step(DT) end
	assert(not them:GetAttribute("LeaningOut"), "on foot")
	them.Humanoid.SeatPart = fake.Part("Seat", Vector3.one)
	for _ = 1, 60 do stage.Step(DT) end
	assert(them:GetAttribute("LeaningOut"), "never leans out of the window")
	them.Humanoid.SeatPart = nil
	stage.Step(DT)
	assert(not them:GetAttribute("LeaningOut"), "still leaning out after getting out of the car")
	print("Busy, and out of a seat: all good")
end


do
	local source = string.gsub(fs.readFile("src/ReplicatedStorage/GunMods.luau"), "\r\n", "\n")
	local nothing: any = setmetatable({}, { __index = function(self) return self end, __call = function(self) return self end })
	local GunMods = luau.load(source, { debugName = "GunMods", environment = { game = nothing, script = nothing, require = function() return nothing end,
		Vector3 = Vector3, CFrame = CFrame, Color3 = nothing, Enum = nothing, Instance = nothing } })()
	local tool = fake.New("Tool", "M4A1")
	assert(next(GunMods.Kit(tool)) == nil and GunMods.AimSpeed(tool) == 1)
	tool:SetAttribute("Mods", "Scope,Suppressor")
	local kit = GunMods.Kit(tool)
	assert(kit.Scope and kit.Suppressor and GunMods.AimSpeed(tool) == 0.9 and GunMods.IsSuppressed(tool), "parts just fitted")
	assert(GunMods.Kit(tool) == kit and table.isfrozen(kit), "kept, and nobody can change it")
	local own = GunMods.Fitted(tool)
	own.Scope = nil
	assert(GunMods.Kit(tool).Scope, "Fitted is the caller's own")
	tool:SetAttribute("Mods", "Suppressor")
	assert(not GunMods.Kit(tool).Scope and GunMods.AimSpeed(tool) == 1 and GunMods.FittedBySlot(tool).Optic == nil, "a scope taken off")
	tool.Name = "Scrap Pistol"
	assert(next(GunMods.Kit(tool)) == nil, "nothing fits on that one")
	print("Parts: all good")
end
print("Pose rate: all good")
