--!strict


local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local OPEN_SOUND, SHUT_SOUND = "rbxassetid://303625998", "rbxassetid://9118269934"
local OUT = 0.76
local WIDE, LONG, TALL = 1.3, 0.94, 0.24
local SLOTS = 5
local WALL = 0.2
local NOTE = Vector2.new(0.54, 0.222)
local BILL = "rbxassetid://541445527"
local PILES = { 0.13, 0.11, 0.14, 0.12, 0.13 }
local COINS = { 0.048, 0.043, 0.038, 0.046, 0.04 }
local COIN_COUNT = 9
local SPRING, SOFT = 26, 0.55
local DARK, STEEL, TRAY = Color3.fromRGB(34, 38, 46), Color3.fromRGB(150, 154, 160), Color3.fromRGB(44, 47, 54)
local PAPER, SILVER, COPPER = Color3.fromRGB(206, 212, 190), Color3.fromRGB(200, 202, 208), Color3.fromRGB(186, 110, 66)

type Till = {
	Front: BasePart, Drawer: { { Part: BasePart, At: CFrame } }, Cash: { { BasePart } }, Holder: Instance,
	Out: number, Speed: number, Wanted: number, Full: number, Left: number,
}

local TillDrawer = {}
local tills: { [BasePart]: Till } = {}
local stepping: RBXScriptConnection? = nil

local function Sound(at: BasePart, id: string, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = id, volume, speed
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 5, 60
	sound.SoundGroup = SoundService:FindFirstChildOfClass("SoundGroup")
	sound.PlayOnRemove = true
	sound.Parent = at
	sound:Destroy()
end

local function Make(front: BasePart): Till
	local holder = Instance.new("Folder")
	holder.Name = "TillDrawer_Local"
	local pieces, cash = {}, {} :: { { BasePart } }
	local function Add(size: Vector3, at: CFrame, colour: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Size, part.Color, part.Material = size, colour, material
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Parent = holder
		table.insert(pieces, { Part = part :: BasePart, At = at })
		return part
	end
	local metal = Enum.Material.Metal
	Add(Vector3.new(WIDE, 0.03, LONG), CFrame.new(0, -TALL / 2, LONG / 2), DARK, metal)
	for side = -1, 1, 2 do Add(Vector3.new(0.04, TALL, LONG), CFrame.new(side * (WIDE / 2 - 0.02), 0, LONG / 2), STEEL, metal) end
	Add(front.Size + Vector3.new(0.01, 0.01, 0.01), CFrame.new(0, 0, 0), front.Color, front.Material)
	Add(Vector3.new(0.4, 0.05, 0.05), CFrame.new(0, 0.03, -0.05), STEEL, metal)
	Add(Vector3.new(0.09, 0.09, 0.03), CFrame.new(0.5, 0.02, -0.035), STEEL, metal)

	local plastic = Enum.Material.SmoothPlastic
	local floor, slot = -TALL / 2 + 0.02, (WIDE - 0.08) / SLOTS
	local function Across(i: number): number return (i - 0.5 - SLOTS / 2) * slot end
	for wall = 1, SLOTS - 1 do Add(Vector3.new(0.02, WALL, LONG - 0.08), CFrame.new((wall - SLOTS / 2) * slot, floor + WALL / 2, LONG / 2), TRAY, plastic) end
	Add(Vector3.new(WIDE - 0.08, WALL, 0.02), CFrame.new(0, floor + WALL / 2, 0.33), TRAY, plastic)
	Add(Vector3.new(WIDE - 0.08, 0.08, 0.29), CFrame.new(0, floor + 0.04, 0.18), TRAY, plastic)
	local random = Random.new(7)
	for i = 1, SLOTS do
		local pile, size = {} :: { BasePart }, COINS[i]
		for coin = 1, COIN_COUNT do
			local top = coin > 6
			local turn, far = coin * 2.4, (if top then 0.3 else 1) * math.sqrt(coin % 6 / 6)
			local part = Add(Vector3.new(0.014, size * 2, size * 2), CFrame.new(Across(i) + math.cos(turn) * far * (slot / 2 - 0.015 - size),
				floor + (if top then 0.108 else 0.09 + coin % 2 * 0.006), 0.19 + math.sin(turn) * far * (0.13 - size))
				* CFrame.Angles(0, turn, math.rad(90 + random:NextNumber(-14, 14))), if i > 3 then COPPER else SILVER, metal)
			part.Shape = Enum.PartType.Cylinder
			table.insert(pile, part)
		end
		table.insert(cash, pile)
	end
	for i = 1, SLOTS do
		local pile, high = {} :: { BasePart }, PILES[i]
		for sheet = 0, 2 do
			local thick = if sheet == 0 then high else 0.004
			local part = Add(Vector3.new(NOTE.X, thick, NOTE.Y), CFrame.new(Across(i), floor + (if sheet == 0 then high / 2 else high + sheet * 0.006), 0.63 + random:NextNumber(-0.012, 0.012))
				* CFrame.Angles(0, math.rad(90 + random:NextNumber(-2.5, 2.5)), 0), PAPER, plastic)
			local face = Instance.new("Decal")
			face.Texture, face.Face = BILL, Enum.NormalId.Top
			face.Parent = part
			table.insert(pile, part)
		end
		table.insert(pile, Add(Vector3.new(0.03, 0.01, 0.2), CFrame.new(Across(i), floor + high + 0.03, 0.82), STEEL, metal))
		table.insert(pile, Add(Vector3.new(0.13, 0.012, 0.035), CFrame.new(Across(i), floor + high + 0.024, 0.72), STEEL, metal))
		table.insert(cash, pile)
	end
	return { Front = front, Drawer = pieces, Cash = cash, Holder = holder, Out = 0, Speed = 0, Wanted = 0, Full = 1, Left = #cash }
end

local function Drop(front: BasePart, till: Till)
	till.Holder:Destroy()
	tills[front] = nil
	if front.Parent then front.LocalTransparencyModifier = 0 end
end

local function Step(dt: number)
	dt = math.min(dt, 0.1)
	for front, till in tills do
		if not front.Parent then Drop(front, till) continue end
		if till.Wanted > 0 then

			local off, wave = till.Out - till.Wanted, SPRING * math.sqrt(1 - SOFT * SOFT)
			local fade, c, s = math.exp(-SOFT * SPRING * dt), math.cos(wave * dt), math.sin(wave * dt) / wave
			till.Out = till.Wanted + (off * c + (till.Speed + off * SOFT * SPRING) * s) * fade
			till.Speed = (till.Speed * c - (till.Speed * SOFT * SPRING + off * SPRING * SPRING) * s) * fade
		else
			till.Out -= dt * 2.6
			if till.Out <= 0 then
				Sound(front, SHUT_SOUND, 0.12, 1.9)
				Drop(front, till)
				continue
			end
		end
		local at = front.CFrame * CFrame.new(0, 0, -till.Out)
		for _, piece in till.Drawer do piece.Part.CFrame = at * piece.At end
		local left = math.ceil(till.Full * #till.Cash - 0.01)
		if left ~= till.Left then
			till.Left = left
			for i, pile in till.Cash do
				for _, part in pile do part.Parent = if i <= left then till.Holder else nil end
			end
		end
	end
	if stepping and not next(tills) then
		stepping:Disconnect()
		stepping = nil
	end
end


function TillDrawer.Set(register: Instance?, full: number?)
	local front = register and register.Parent and register.Parent:FindFirstChild("TillFront")
	if not front or not front:IsA("BasePart") then return end
	local till = tills[front]
	if not full then
		if till then till.Wanted = 0 end
		return
	end
	if not till then
		till = Make(front)
		tills[front] = till
		front.LocalTransparencyModifier = 1
		till.Holder.Parent = workspace
		Sound(front, OPEN_SOUND, 0.9, 1)
		stepping = stepping or RunService.RenderStepped:Connect(Step)
	end
	till.Wanted, till.Full = OUT, full
end

return TillDrawer
