


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local V = Vector3.new

local source = string.gsub(fs.readFile("src/ReplicatedStorage/Client/HackPose.luau"), "\r\n", "\n")
local Pose = luau.load(source, { debugName = "HackPose", environment = { CFrame = CFrame, Vector3 = Vector3 } })()

local problems = 0
local function Check(good, what)
	if not good then
		problems += 1
		print("BAD  " .. what)
	end
end



local seen = {}
for seed = 1, 60 do
	local plan = Pose.Plan(seed * 37.7)
	local left, right, leftAt, rightAt, last, fastest = 0, 0, 0, 0, 0, 0
	for i = 0, 240 do
		local t = i / 100
		local yaw = Pose.Look(plan, t)
		if yaw > left then left, leftAt = yaw, t end
		if yaw < right then right, rightAt = yaw, t end
		if i > 0 then fastest = math.max(fastest, math.abs(yaw - last) * 100) end
		last = yaw
	end
	Check(left > 45 and left < 85, `look left: {left}`)
	Check(right < -45 and right > -95, `look right: {right}`)
	Check(leftAt < rightAt, "left before right")
	Check(fastest < 1300, `the head snaps round: {fastest} degrees a second`)
	Check(math.abs((Pose.Look(plan, 2.45))) < 12, "the head comes back")

	local held = 0
	for i = 0, 240 do if (Pose.Look(plan, i / 100)) > left * 0.75 then held += 0.01 end end
	Check(held > 0.2, `held left {held}`)
	local first = Pose.View(plan, 0)
	Check(first == 0 and (Pose.View(plan, 3)) == 0 and select(2, Pose.View(plan, 3)) == 0, "the view comes back")
	local most = 0
	for i = 0, 300 do most = math.max(most, math.abs((Pose.View(plan, i / 100)))) end
	Check(math.deg(most) > 15 and math.deg(most) < 45, `the view goes less far: {math.deg(most)}`)
	seen[math.floor(left * 10)] = true
end
local kinds = 0
for _ in seen do kinds += 1 end
Check(kinds > 15, "every look round is the same")
do
	local plan = Pose.Plan(5)
	local _, down = Pose.View(plan, 2.1, 0, math.rad(-40))
	Check(math.deg(down) < -15 and math.deg(down) > -30, `tips to the slot: {math.deg(down)}`)
	Check(select(2, Pose.View(plan, Pose.OPEN + 0.2, 0, math.rad(-40))) == 0, "and back up")
end



local function Box(x, y, z, sx, sy, sz, tilt) return { CFrame.new(x, y, z) * CFrame.Angles(math.rad(tilt or 0), 0, 0), V(sx, sy, sz) } end
local ATM = {
	Body = Box(0, 0, 0, 3.4, 5.6, 2.2), Hood = Box(0, 2.45, -1.5, 3.6, 0.35, 1.2), SideL = Box(-1.75, 1.3, -1.5, 0.2, 2.2, 1.1),
	SideR = Box(1.75, 1.3, -1.5, 0.2, 2.2, 1.1), Shelf = Box(0, 0.05, -1.5, 2.6, 0.15, 0.9, 10), Keypad = Box(-0.4, 0.15, -1.5, 1.1, 0.08, 0.6, 10),
}
local SLOT = CFrame.new(0.75, 0.35, -1.17) * CFrame.Angles(0, math.pi, 0)


local function Depth(part, size, box)
	local worst = 0
	local seenFrom = box[1]:ToObjectSpace(part)
	if seenFrom.Position.Magnitude > (size.Magnitude + box[2].Magnitude) / 2 then return 0 end
	for i = 0, 4 do for j = 0, 4 do for k = 0, 4 do
		if i % 4 ~= 0 and j % 4 ~= 0 and k % 4 ~= 0 then continue end
		local p = seenFrom * (V(i / 4 - 0.5, j / 4 - 0.5, k / 4 - 0.5) * size)
		local h = box[2] / 2
		local inside = math.min(h.X - math.abs(p.X), h.Y - math.abs(p.Y), h.Z - math.abs(p.Z))
		worst = math.max(worst, inside)
	end end end
	return worst
end

local BODIES = {
	slim = { 1, 0.88 }, standard = { 1, 1 }, broad = { 1, 1.14 }, small = { 0.92, 1 }, tall = { 1.08, 1 },
	["small and slim"] = { 0.92, 0.88 }, ["tall and broad"] = { 1.08, 1.14 },
	["smallest, slimmest"] = { 0.86, 0.8 }, ["tallest, broadest"] = { 1.16, 1.24 },
}
local report = {}
for name, shape in BODIES do
	for floorName, floor in { ["on the pavement"] = 2.74, ["on a step"] = 3.4 } do
		for _, off in { V(0, 0, 0), V(0.12, 0, 0.1) } do
			local size, wide = shape[1], shape[2]
			local body = { Size = size, Wide = wide }
			local stand = Pose.Stand(body, V(3, 0, -6)) + off
			local root = CFrame.new(stand.X, -floor + 3 * size, stand.Z) * CFrame.Angles(0, math.pi, 0)
			local slot = root:ToObjectSpace(SLOT)
			local reach = Pose.Reach(body, slot, root:ToObjectSpace(ATM.Body[1]), ATM.Body[2] / 2)
			local who = `{name}, {floorName}`
			local must = floor < 3 and (off.X == 0 or wide > 0.85)
			if not reach.Ok then
				Check(not must, `{who}: can't reach the slot ({reach.Ready[3]}, {reach.In[3]})`)
				if off.X == 0 then print(`     {who}: no card, look round and device only`) end
				continue
			end
			Check(reach.In[2] <= 33 and math.abs(reach.In[1]) <= 30, who .. ": bends too far")
			local plan = Pose.Plan(size * 100 + wide)
			local context = { Body = body, Slot = slot, Reach = reach, Plan = plan }
			local arm, chestSize = V(wide, 2, wide) * size, V(2 * wide, 2, 1) * size
			local deepest = { Chest = 0, ATM = 0, Device = 0, Hand = 0, Slide = 0 }
			local before, jump = nil, 0
			for i = 0, 180 do
				local t = i / 40
				local pose = Pose.At(context, t)
				local chest = root * pose.Chest
				local device = chest * pose.Device
				if t > 0.4 and t < 3.2 and i % 8 == 0 then
					for part, box in ATM do
						deepest.Device = math.max(deepest.Device, Depth(device, Pose.DEVICE, box))
						deepest.ATM = math.max(deepest.ATM, Depth(chest, chestSize, box), Depth(chest * pose.Right, arm, box))
						if pose.LeftWeight == 1 then deepest.Hand = math.max(deepest.Hand, Depth(chest * pose.Left, arm, box)) end
					end
					deepest.Device = math.max(deepest.Device, Depth(device, Pose.DEVICE, { chest, chestSize }))

					for _, side in { "Right", "Left" } do
						if side == "Right" or pose.LeftWeight == 1 then
							deepest.Chest = math.max(deepest.Chest, Depth(chest * pose[side] * CFrame.new(0, -0.8 * size, 0), arm * V(0.4, 0.2, 0.4), { chest, chestSize }))
							local shoulder = pose[side] * (V((if side == "Right" then -0.5 else 0.5) * wide, 0.5, 0) * size)
							deepest.Slide = math.max(deepest.Slide, (shoulder - V((if side == "Right" then 1 else -1) * wide, 0.5, 0) * size).Magnitude / size)
						end
					end
				end
				if pose.Card then
					local card = root * pose.Card
					if before then jump = math.max(jump, (card.Position - before).Magnitude) end
					before = card.Position

					if t < Pose.CLICK then
						local hand = chest * pose.Left
						local at = hand:PointToObjectSpace((card * CFrame.new(0, 0, Pose.CARD.Z / 2 - 0.05)).Position)
						local gap = math.max(math.abs(at.X) - arm.X / 2, math.abs(at.Y) - arm.Y / 2, math.abs(at.Z) - arm.Z / 2)
						Check(gap < 0.08, `{who}: the hand is {gap} off the card at {t}`)
					end
					local tip = SLOT:PointToObjectSpace((card * CFrame.new(0, 0, -Pose.CARD.Z / 2)).Position)
					if t >= Pose.CLICK then
						Check(pose.In and math.abs(tip.Z + Pose.HOME) < 0.02 and math.abs(tip.X) < 0.02 and math.abs(tip.Y) < 0.02, `{who}: the card isn't home at {t}`)
					elseif tip.Z < -0.01 then
						Check(math.abs(tip.X) + Pose.CARD.X / 2 < 0.31 and math.abs(tip.Y) < 0.04, `{who}: the card misses the slot at {t}`)
					end
				end
				Check((pose.Card ~= nil) == (t >= Pose.DRAW), `{who}: the card is out at the wrong time, {t}`)
			end
			Check(jump < 0.45, `{who}: the card jumps {jump} studs`)
			Check(deepest.Chest < (if wide > 1.2 then 0.18 else 0.12), `{who}: an arm {deepest.Chest} into the chest`)
			Check(deepest.ATM < 0.1, `{who}: {deepest.ATM} into the ATM`)
			local odd = wide > 1.2
			Check(deepest.Hand < (if odd then 0.5 else 0.3), `{who}: the hand {deepest.Hand} into the ATM`)
			Check(deepest.Device < 0.09, `{who}: the device {deepest.Device} into something`)
			Check(deepest.Slide < 0.36, `{who}: an arm {deepest.Slide} out of its shoulder`)
			if off.X == 0 then
				table.insert(report, `ok   {who}: turns {reach.In[1]}, leans {reach.In[2]}, chest {string.format("%.2f", deepest.Chest)}, hand {string.format("%.2f", deepest.Hand)}, device {string.format("%.2f", deepest.Device)}, shoulder {string.format("%.2f", deepest.Slide)}`)
			end


			if off.X ~= 0 or not must then continue end
			for ends, last in Pose.ENDS do
				for _, began in { 0.3, 1.5, 1.95, 2.3, 6 } do
					local now = Pose.At(context, began)
					local closing = table.clone(context)
					closing.End, closing.EndAt, closing.CardFrom, closing.CardWasIn = ends, began, now.Card, now.In
					local was = now.Card and now.Card.Position
					for i = 0, math.ceil(last * 30) do
						local pose = Pose.At(closing, began + i / 30)
						if was and pose.Card then
							Check((pose.Card.Position - was).Magnitude < 0.7, `{who}, {ends} at {began}: the card jumps {(pose.Card.Position - was).Magnitude}`)
							was = pose.Card.Position
						end
					end
					local done = Pose.At(closing, began + last)
					Check(done.Weight == 0 and done.Card == nil, `{who}, {ends} at {began}: something is left`)
				end
			end
		end
	end
end
table.sort(report)
for _, line in report do print(line) end



do
	local body = { Size = 1, Wide = 1 }

	for what, slot in { away = CFrame.new(-0.7, 0, -2), ["far off"] = CFrame.new(-0.7, 0, -6) * CFrame.Angles(0, 0, 0), ground = CFrame.new(-0.7, -1, -2) * CFrame.Angles(math.pi / 2, 0, 0) } do
		if what == "away" then slot *= CFrame.Angles(0, math.pi, 0) end
		Check(not Pose.Reach(body, slot, slot * CFrame.new(0, 0, -5), V(1, 1, 1)).Ok, `a slot that's {what} was reached`)
	end
	local context = { Body = body, Plan = Pose.Plan(3) }
	local tapped = 0
	for i = 0, 600 do
		local pose = Pose.At(context, i / 60)
		Check(pose.Card == nil, "a card with nowhere to go")
		if i / 60 > Pose.OPEN and pose.Tap > 0.9 then tapped += 1 end
	end
	Check(tapped > 5, "no typing at a safe")
end



do
	local bound, now, pressed, cancelled, jump, reduced, first = {}, 0, V(0, 0, 0), 0, nil, false, true
	local character, target, root, humanoid, camera = {}, {}, {}, {}, {}
	local attributes = {}
	local moved = V(0, 0, 0)
	character.Parent, character.GetAttribute = true, function(_, name) return attributes[name] end
	character.FindFirstChildOfClass = function() return humanoid end
	character.FindFirstChild = function(_, name) return if name == "Torso" then { Size = V(2, 2, 1) } else root end
	humanoid.Health, humanoid.Parent, humanoid.AutoRotate = 100, character, true
	humanoid.Move = function(_, way) moved = way end
	target.PrimaryPart, target.GetAttribute = { CFrame = CFrame.new(), Position = V(0, 0, 0), Size = V(3.4, 5.6, 2.2) }, function() return "Ready" end
	local plan = Pose.Plan(12)
	local loads = {
		CameraFeel = { Share = 1 }, HackPose = Pose, IsFirstPerson = function() return first end,
		HackAct = { Slot = function() return SLOT end, Mine = function() return { Plan = plan, Reach = { Ok = true } }, target end },
	}
	local client = setmetatable({}, { __index = function(_, name) return name end })
	local controls = { GetControls = function() return { GetMoveVector = function() return pressed end } end }
	local ping = 0
	local folder = { WaitForChild = function(self, name) return if name == "PlayerModule" then "PlayerModule" else self end, GetNetworkPing = function() return ping end }
	local services = {
		GuiService = setmetatable({}, { __index = function() return reduced end }), Players = { LocalPlayer = folder }, ReplicatedStorage = { Client = client },
		RunService = { BindToRenderStep = function(_, name, order, f) bound[name] = { Order = order, F = f } end, UnbindFromRenderStep = function(_, name) bound[name] = nil end },
		UserInputService = { JumpRequest = { Connect = function(_, f) jump = f return { Disconnect = function() jump = nil end } end } },
	}
	local Step = luau.load(string.gsub(fs.readFile("src/ReplicatedStorage/Client/HackStep.luau"), "\r\n", "\n"), { debugName = "HackStep", environment = {
		game = { GetService = function(_, name) return services[name] end }, CFrame = CFrame, Vector3 = Vector3,
		workspace = setmetatable({ GetServerTimeNow = function() return now end }, { __index = function() return camera end }),
		os = { clock = function() return now end }, Enum = { RenderPriority = { First = { Value = 0 }, Input = { Value = 100 }, Camera = { Value = 200 } }, CameraType = { Custom = 1 } },
		require = function(what) return if what == "PlayerModule" then controls else loads[what] end,
	} })()


	local function Go(from, turn, each)
		now, cancelled, pressed, attributes = 1000, 0, V(0, 0, 0), { HackAt = 1000 }
		root.CFrame = CFrame.new(from.X, 0.26, from.Z) * CFrame.Angles(0, math.rad(turn), 0)
		root.Position = root.CFrame.Position
		local yaw, pitch, worst, stray = turn, -12, 0, 0
		camera.CameraType = 1
		camera.CFrame = root.CFrame
		local true_ = camera.CFrame
		if each then each(0) end
		Step.Begin(character, target, function() cancelled += 1 end)
		for i = 1, 180 do
			now += 1 / 60
			if each then each(i / 60) end
			for _, order in { 0, 102 } do for _, b in table.clone(bound) do if b.Order == order then b.F(1 / 60) end end end
			root.Position = root.CFrame.Position + moved * (16 / 60)
			root.CFrame = root.CFrame.Rotation + root.Position

			local _, saw = camera.CFrame:ToObjectSpace(true_.Rotation + camera.CFrame.Position):ToAxisAngle()
			stray = math.max(stray, math.abs(saw))
			yaw += 0.2
			camera.CFrame = (CFrame.Angles(0, math.rad(0.2), 0) * camera.CFrame.Rotation) + (root.Position + V(0, 1.5, 0))
			true_ = camera.CFrame
			if bound.HackStepLook then bound.HackStepLook.F(1 / 60) end
			local _, off = true_:ToObjectSpace(camera.CFrame):ToAxisAngle()
			worst = math.max(worst, math.abs(off))
		end
		Check(stray < 1e-3, `the glance got into the player's own look: {math.deg(stray)}`)
		Check(next(bound) == nil and humanoid.AutoRotate and jump == nil, "something is still bound")
		return math.deg(worst)
	end
	local stand = Pose.Stand({ Size = 1, Wide = 1 }, V(0, 0, -6))
	local function Off() return ((root.Position - stand) * V(1, 0, 1)).Magnitude end
	for what, from in { ["square on"] = { V(0, 0, -6), 180 }, ["off to a side"] = { V(3, 0, -5), 120 }, ["the other side"] = { V(-4, 0, -4), -100 }, close = { V(0.4, 0, -2.6), 170 }, beside = { V(3, 0, -1), 90 } } do
		local worst = Go(from[1], from[2])
		Check(cancelled == 0, what .. ": stopped by itself")
		Check(Off() < 0.2, `{what}: ends {Off()} studs off the spot`)
		Check(root.CFrame.LookVector.Z > 0.99, what .. ": isn't square to it")
		Check(worst > 12 and worst < 55, `{what}: the view turned {worst}`)
	end
	first = false
	Check(Go(V(0, 0, -6), 180) < 0.1, "the view moved in third person")
	first, reduced = true, true
	Check(Go(V(0, 0, -6), 180) < 0.1, "the view moved with reduced motion on")
	reduced = false
	Go(V(0, 0, -6), 180, function(t) if t > 0.9 then pressed = V(1, 0, 0) end end)
	Check(cancelled == 1, `walking off stops it: {cancelled}`)
	Go(V(0, 0, -6), 180, function(t) pressed = V(if t < 0.4 then 1 else 0, 0, 0) end)
	Check(cancelled == 0 and Off() < 0.2, "walk held as they pressed the prompt, then let go")
	Go(V(0, 0, -6), 180, function() pressed = V(1, 0, 0) end)
	Check(cancelled == 1, "walk held all along")
	Go(V(0, 0, -6), 180, function(t) if t > 2.55 then pressed = V(1, 0, 0) end end)
	Check(cancelled == 0, "too late to stop it for nothing")
	ping = 0.6
	Go(V(0, 0, -6), 180, function(t) if t > 2.2 then pressed = V(1, 0, 0) end end)
	Check(cancelled == 0, "stopped one that was open by the time the server heard")
	Go(V(0, 0, -6), 180, function(t) if t > 1.5 then pressed = V(1, 0, 0) end end)
	Check(cancelled == 1, "a bad line, in time")
	ping = 0
	humanoid.AutoRotate = false
	attributes = { HackAt = now, Downed = true }
	Step.Begin(character, target, function() cancelled += 1 end)
	bound.HackStepWalk.F(1 / 60)
	Check(next(bound) == nil and humanoid.AutoRotate == false and cancelled == 1, "looking round turns somebody who's down")
	humanoid.AutoRotate = true
	Go(V(0, 0, -6), 180, function(t) if t > 1 and jump then jump() end end)
	Check(cancelled == 1, "a jump stops it")
	Go(V(0, 0, -6), 180, function(t) if t > 1 then attributes.HackEnd = "Off" end end)
	Check(cancelled == 0, "over by itself")

	Go(V(0, 0, -8), 180, function() root.CFrame = root.CFrame.Rotation + V(0, 0.26, -8) root.Position = root.CFrame.Position end)
	Check(cancelled == 0 and moved.Magnitude == 0, "still pushing")
	print("ok   the step up to it, the view, and stopping")
end

if problems > 0 then error(problems .. " wrong") end
print("hackcard: all fine")
