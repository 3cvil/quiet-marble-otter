--!strict

local CarriedMoney = {}

CarriedMoney.BUNDLE = 250


function CarriedMoney.Say(bundles: number): string
	return bundles .. (if bundles == 1 then " bundle of dirty cash" else " bundles of dirty cash")
end


function CarriedMoney.Each(tool: Instance): number
	return (tool:GetAttribute("Worth") :: number?) or CarriedMoney.BUNDLE
end


local function Each(player: Player, fn: (Tool, number, number) -> ())
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } :: { Instance } do
		for _, tool in container:GetChildren() do
			if not tool:IsA("Tool") then continue end
			local value = tool:FindFirstChild("CashValue")
			local cash = if value and value:IsA("ValueBase") then (value :: any).Value else 0
			local bundles = if tool.Name == "Dirty Money" then (tool:GetAttribute("Bundles") :: number?) or 1 else 0
			if cash > 0 or bundles > 0 then fn(tool, cash, bundles) end
		end
	end
end


function CarriedMoney.Of(player: Player): (number, number, number)
	local cash, bundles, dirty = 0, 0, 0
	Each(player, function(tool, c, b)
		cash += c
		bundles += b
		dirty += b * CarriedMoney.Each(tool)
	end)
	return cash, bundles, dirty
end


function CarriedMoney.Take(from: Player, to: Player, stays: (Tool) -> boolean): (number, number, boolean)
	local backpack = to:FindFirstChildOfClass("Backpack")
	local cash, bundles, left = 0, 0, false
	if not backpack then return cash, bundles, left end
	Each(from, function(tool, c, b)
		if stays(tool) then
			left = true
			return
		end
		tool:SetAttribute("NoGift", nil)
		tool.Parent = backpack
		cash += c
		bundles += b
	end)
	return cash, bundles, left
end

return CarriedMoney
