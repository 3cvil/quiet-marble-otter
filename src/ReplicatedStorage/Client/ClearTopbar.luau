--!strict



local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local GAP = 8
local SETTLE = { 0, 0.1, 0.4 }
local SKIP = { WorldMap = true, Phone = true }

type Place = { Position: UDim2, Size: UDim2 }
local places: { [TextLabel]: Place } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any

local function Shown(object: Instance, root: Instance): boolean
	local at: Instance? = object
	while at and at ~= root do
		if at:IsA("ScrollingFrame") or (at:IsA("GuiObject") and not at.Visible) then return false end
		at = at.Parent
	end
	return at ~= nil
end

local function Clear(root: Instance)
	local bar, inset = GuiService.TopbarInset, GuiService:GetGuiInset().Y
	local under: { TextLabel }, first = {}, math.huge
	for _, label in root:GetDescendants() do
		if not label:IsA("TextLabel") or label.Text == "" or label.TextXAlignment ~= Enum.TextXAlignment.Left or not Shown(label, root) then continue end
		local place = places[label]
		if place then label.Position, label.Size = place.Position, place.Size end
		local at, tall = label.AbsolutePosition, label.TextBounds.Y
		local top = at.Y + inset + (label.AbsoluteSize.Y - tall) / 2
		if at.X < bar.Min.X and at.X >= 0 and top < bar.Max.Y - GAP and top + tall > GAP then
			table.insert(under, label)
			first = math.min(first, at.X)
		end
	end
	for _, label in under do
		places[label] = places[label] or { Position = label.Position, Size = label.Size }
		local scale = if label.Size.Y.Offset > 0 and label.Size.Y.Scale == 0 then label.AbsoluteSize.Y / label.Size.Y.Offset else 1
		local along = (bar.Min.X + GAP - first) / scale
		label.Position += UDim2.fromOffset(along, 0)
		if label.Size.X.Scale > 0 then label.Size -= UDim2.fromOffset(along, 0) end
	end
end

return function(root: Instance, isOpen: () -> boolean)
	local gui = if root:IsA("LayerCollector") then root else root:FindFirstAncestorWhichIsA("LayerCollector")
	if not UIStyle.Touch() or (gui and SKIP[gui.Name]) then return end
	for _, wait in SETTLE do
		task.delay(wait, function() if isOpen() then Clear(root) end end)
	end
end
