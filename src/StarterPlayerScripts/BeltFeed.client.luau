


local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local STEP_TIME = 0.06
local WHIP_TIME = 0.3
local WHIP = 0.05
local RANGE = 90

local belts = {}

local function Read(tool: Tool, belt)
	local places = {}
	local parts = {}
	for _, part in tool:GetDescendants() do
		local place = part:GetAttribute("Belt")
		local weld = place and part:FindFirstChild("BeltWeld")
		if not weld then continue end
		local kind = string.gsub(part.Name, "%s*%d+$", "")
		local rest = weld:GetAttribute("Rest")
		if typeof(rest) ~= "CFrame" then
			rest = weld.C0
			weld:SetAttribute("Rest", rest)
		end
		places[kind] = places[kind] or {}
		places[kind][place] = rest
		table.insert(parts, { Part = part, Weld = weld, Kind = kind, Place = place, To = rest })
	end
	for _, entry in parts do
		local row = places[entry.Kind]
		local before, after = row[entry.Place - 1], row[entry.Place + 1]

		entry.From = before or (if after then entry.To + (entry.To.Position - after.Position) else entry.To)
	end
	belt.Parts = parts
end

local function Track(tool: Instance)
	if not tool:IsA("Tool") or belts[tool] or not tool:GetAttribute("BeltFed") then return end
	local belt = { Length = tool:GetAttribute("BeltFed"), ShotAt = 0, Resting = false, Shown = -1 }
	belts[tool] = belt
	local function Shot()
		belt.ShotAt = os.clock()
		belt.Resting = false
	end
	belt.Links = {
		tool:GetAttributeChangedSignal("ShotCount"):Connect(function()
			if tool.Parent ~= LocalPlayer.Character then Shot() end
		end),
		tool:GetAttributeChangedSignal("LocalShot"):Connect(Shot),
	}
end

RunService.PreRender:Connect(function()
	local eye = workspace.CurrentCamera.CFrame.Position
	for tool, belt in belts do
		if not tool:IsDescendantOf(workspace) then continue end
		local ammo = tool:FindFirstChild("Ammo")
		local left = if ammo then ammo.Value else belt.Length
		if belt.Resting and left == belt.Shown then continue end
		local handle = tool:FindFirstChild("Handle")
		if not handle or (handle.Position - eye).Magnitude > RANGE then continue end
		if not belt.Parts or #belt.Parts == 0 then Read(tool, belt) end
		local now = os.clock()
		local since = now - belt.ShotAt
		local moved = math.min(since / STEP_TIME, 1)
		local whip = WHIP * math.max(1 - since / WHIP_TIME, 0)
		for _, entry in belt.Parts do
			local swing = whip * math.sin(math.pi * entry.Place / (belt.Length + 1))
			local at = now * 9 - entry.Place * 0.35
			entry.Weld.C0 = entry.From:Lerp(entry.To, moved)
				+ Vector3.new(math.noise(at, 0.5) * swing, math.noise(at, 7.5) * swing * 2, 0)
			if left ~= belt.Shown then entry.Part.Transparency = if belt.Length - entry.Place < left then 0 else 1 end
		end
		belt.Shown = left
		belt.Resting = whip == 0
	end
end)

for _, tool in CollectionService:GetTagged("Gun") do Track(tool) end
CollectionService:GetInstanceAddedSignal("Gun"):Connect(Track)

CollectionService:GetInstanceRemovedSignal("Gun"):Connect(function(tool)
	local belt = belts[tool]
	if not belt then return end
	for _, link in belt.Links do link:Disconnect() end
	belts[tool] = nil
end)
