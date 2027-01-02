--!strict



local BagToss = {}


type Key = { number }
BagToss.Acts = {
	Robbed = { { 0.3, 0, 0, 4 }, { 0.54, 1, -42, 10 }, { 0.62, 1, -44, 10 }, { 0.96, 1, 112, 5 }, { 1.38, 0, 74, 0 } },
	Done = { { 0.45, 0, 30, 0 }, { 0.76, 1, 76, 5 }, { 0.95, 1, 70, 5 }, { 1.08, 1, 40, 8 }, { 1.3, 1, -34, 12 }, { 1.46, 1, -36, 12 }, { 1.78, 0, 10, 4 } },
} :: { [string]: { Key } }


function BagToss.Curve(act: string, t: number): (number, number, number)
	local keys = BagToss.Acts[act]
	if not keys or t <= keys[1][1] or t >= keys[#keys][1] then return 0, 0, 0 end
	for i = 2, #keys do
		local from, to = keys[i - 1], keys[i]
		if t <= to[1] then
			local u = (t - from[1]) / (to[1] - from[1])
			u = u * u * (3 - 2 * u)
			return from[2] + (to[2] - from[2]) * u, from[3] + (to[3] - from[3]) * u, from[4] + (to[4] - from[4]) * u
		end
	end
	return 0, 0, 0
end


function BagToss.Arm(forward: number, out: number, wide: number, tall: number): CFrame
	return CFrame.new(-wide, 0.5 * tall, 0) * CFrame.fromOrientation(math.rad(forward), 0, -math.rad(out)) * CFrame.new(-0.5 * wide, -0.5 * tall, 0)
end

type Toss = { Act: string, T: number, Seen: number }
local tosses: { [Model]: Toss } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any


function BagToss.Now(character: Model, act: string, t: number)
	if BagToss.Acts[act] then tosses[character] = { Act = act, T = t, Seen = os.clock() } end
end

local function Under(character: Model): (number, number, number)
	local toss = tosses[character]
	if not toss then return 0, 0, 0 end
	if os.clock() - toss.Seen > 0.2 then
		tosses[character] = nil
		return 0, 0, 0
	end
	return BagToss.Curve(toss.Act, toss.T)
end


function BagToss.Away(character: Model): number
	return (Under(character))
end


function BagToss.Robbing(character: Model): boolean
	local toss = tosses[character]
	return toss ~= nil and os.clock() - toss.Seen <= 0.2
end

function BagToss.Pose(character: Model)
	local amount, forward, out = Under(character)
	if amount <= 0 then return end
	local torso = character:FindFirstChild("Torso") :: BasePart?
	local shoulder = torso and torso:FindFirstChild("Left Shoulder") :: Motor6D?
	if not torso or not shoulder then return end
	local arm = BagToss.Arm(forward, out, torso.Size.X / 2, torso.Size.Y / 2)
	shoulder.Transform = shoulder.Transform:Lerp(shoulder.C0:Inverse() * arm * shoulder.C1, amount)
end

return BagToss
