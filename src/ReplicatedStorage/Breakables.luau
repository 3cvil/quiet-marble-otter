

local Breakables = {}

Breakables.GLASS_REPAIR = 90
Breakables.LAMP_REPAIR = 150
Breakables.LAMP_MODELS = { ["Street Light"] = true, ["Fancy Lamp Post"] = true, ["Lamp post"] = true, ["Side Building light"] = true }
Breakables.Sounds = {
	Window = "rbxassetid://9114590269",
	BigWindow = "rbxassetid://9114590265",
	Bulb = "rbxassetid://9114590645",
	Spark = "rbxassetid://9116279560",
}





Breakables.PROP_REPAIR = 75
Breakables.PROP_TAG = "StreetProp"
export type Prop = {
	Speed: number, Keep: number, Heavy: boolean?, Bits: string?, Sound: string,
	Solid: boolean?, In: { string }?, Into: { Model: string, Count: number }?,
}
local LITTER = { "AlleyClutter", "Litter" }
local KERB = { "StreetFurniture" }
Breakables.Props = {
	["Meshes/cone"] = { Speed = 8, Keep = 1, Sound = "Soft" },
	["bin"] = { Speed = 14, Keep = 0.98, Bits = "Rubbish", Sound = "Can" },
	["TB_TrashCan"] = { Speed = 14, Keep = 0.98, Bits = "Rubbish", Sound = "Can" },
	["Stop Sign"] = { Speed = 18, Keep = 0.97, Sound = "Pole" },
	["TB_Mailbox"] = { Speed = 22, Keep = 0.93, Heavy = true, Bits = "Letters", Sound = "Can" },
	["Bench"] = { Speed = 24, Keep = 0.93, Heavy = true, Bits = "Wood", Sound = "Wood" },
	["hydrant"] = { Speed = 26, Keep = 0.9, Heavy = true, Bits = "Water", Sound = "Pole" },
	["Fancy Lamp Post"] = { Speed = 30, Keep = 0.88, Heavy = true, Bits = "Lamp", Sound = "Pole" },
	["Street Light"] = { Speed = 34, Keep = 0.85, Heavy = true, Bits = "Lamp", Sound = "Pole" },
	["Old_BusStop"] = { Speed = 34, Keep = 0.82, Heavy = true, Bits = "Glass", Sound = "Can" },
	["TB_TireStack"] = { Speed = 10, Keep = 0.96, Solid = true, Into = { Model = "Tyre", Count = 4 }, Sound = "Soft" },
	["TB_Boxes"] = { Speed = 8, Keep = 0.99, Solid = true, Bits = "Card", Sound = "Soft" },
	["Pallet"] = { Speed = 10, Keep = 0.98, Solid = true, Bits = "Wood", Sound = "Wood" },
	["StreetSign"] = { Speed = 16, Keep = 0.98, Sound = "Pole" },
	["BusStop"] = { Speed = 34, Keep = 0.82, Heavy = true, Bits = "Glass", Sound = "Can", In = KERB },
	["Trash"] = { Speed = 14, Keep = 0.97, Bits = "Rubbish", Sound = "Can", In = KERB },
	["News"] = { Speed = 18, Keep = 0.95, Bits = "Letters", Sound = "Can", In = KERB },
	["Mailbox"] = { Speed = 22, Keep = 0.93, Heavy = true, Bits = "Letters", Sound = "Can", In = KERB },
	["PayBox"] = { Speed = 18, Keep = 0.96, Sound = "Pole", In = KERB },
	["BikeRack"] = { Speed = 24, Keep = 0.92, Heavy = true, Sound = "Pole", In = KERB },
	["Hydrant"] = { Speed = 26, Keep = 0.9, Heavy = true, Bits = "Water", Sound = "Pole", In = KERB },
	["Tyre"] = { Speed = 8, Keep = 1, Solid = true, Sound = "Soft", In = LITTER },
	["Box"] = { Speed = 8, Keep = 1, Solid = true, Bits = "Card", Sound = "Soft", In = LITTER },
	["Bag"] = { Speed = 8, Keep = 1, Bits = "Rubbish", Sound = "Soft", In = LITTER },
	["Mattress"] = { Speed = 8, Keep = 0.99, Solid = true, Sound = "Soft", In = LITTER },
} :: { [string]: Prop }


function Breakables.KindOf(prop: Instance): Prop?
	return Breakables.Props[prop.Name] or (if prop.Name:sub(1, 11) == "StreetSign " then Breakables.Props.StreetSign else nil)
end

local MAX_PANE = 40
local MAX_THICKNESS = 2

function Breakables.IsWindow(part: Instance): boolean
	if not part:IsA("BasePart") or part.Material ~= Enum.Material.Glass or part.Transparency >= 1 then return false end
	local size = part.Size
	local sorted = { size.X, size.Y, size.Z }
	table.sort(sorted)

	if sorted[1] > MAX_THICKNESS or sorted[2] < 1 or sorted[3] > MAX_PANE then return false end

	if part:GetAttribute("Glass") or part:FindFirstAncestor("Spawned Cars") then return false end
	local model = part:FindFirstAncestorWhichIsA("Model")
	return not (model and model:FindFirstChildOfClass("Humanoid"))
end


function Breakables.LampAt(part: Instance, position: Vector3): BasePart?
	local model = part:FindFirstAncestorWhichIsA("Model")
	while model and not Breakables.LAMP_MODELS[model.Name] do model = model:FindFirstAncestorWhichIsA("Model") end
	if not model then return nil end
	local best, bestDistance = nil, 4
	for _, light in model:GetDescendants() do
		local holder = light.Parent
		if light:IsA("Light") and holder:IsA("BasePart") then
			local distance = (holder.Position - position).Magnitude - holder.Size.Magnitude / 2
			if distance < bestDistance then best, bestDistance = holder, distance end
		end
	end
	return best
end

return Breakables
