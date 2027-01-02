


local GuiService = game:GetService("GuiService")

local waiting: { [GuiButton]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
local known: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function ShowNow(buy: GuiButton)
	local show = waiting[buy]
	waiting[buy] = nil
	if show then show() end
end

return function(row: GuiButton, buy: GuiButton, show: () -> (), wait: number?)
	if not known[buy] then
		known[buy] = true
		buy.SelectionGained:Connect(function() ShowNow(buy) end)
	end
	row.SelectionGained:Connect(function()
		waiting[buy] = show
		if not wait then return end
		task.delay(wait, function()
			if waiting[buy] == show and GuiService.SelectedObject == row then ShowNow(buy) end
		end)
	end)
end
