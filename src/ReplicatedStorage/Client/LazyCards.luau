--!strict





local RunService = game:GetService("RunService")

local AHEAD = 0.6

export type Lazy = { Add: (card: GuiObject, load: () -> ()) -> (), Clear: () -> (), Check: () -> () }

local LazyCards = {}

function LazyCards.new(list: ScrollingFrame): Lazy
	local waiting: { [GuiObject]: () -> () } = {}
	local due = false

	local function Check()
		local top, tall = list.AbsolutePosition.Y, list.AbsoluteSize.Y
		if tall <= 0 then return end
		local from, to = top - tall * AHEAD, top + tall * (1 + AHEAD)
		for card, load in waiting do
			local y, high = card.AbsolutePosition.Y, card.AbsoluteSize.Y
			if high <= 0 or y > to or y + high < from then continue end
			waiting[card] = nil
			task.spawn(load)
		end
	end

	local function Soon()
		if due then return end
		due = true
		task.spawn(function()
			RunService.Heartbeat:Wait()
			RunService.Heartbeat:Wait()
			due = false
			Check()
		end)
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(Soon)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(Soon)
	list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(Soon)

	return {
		Add = function(card, load)
			waiting[card] = load
			Soon()
		end,
		Clear = function() table.clear(waiting) end,
		Check = Check,
	}
end

return LazyCards
