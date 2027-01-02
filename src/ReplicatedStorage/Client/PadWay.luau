

return function(list: ScrollingFrame, card: GuiButton, pay: GuiButton)
	card.SelectionGained:Connect(function()
		local size = card.AbsoluteSize.X
		local last = card.AbsolutePosition.X + size * 1.6 > list.AbsolutePosition.X + list.AbsoluteSize.X
		card.NextSelectionRight = if last then pay else nil
		pay.NextSelectionUp, pay.NextSelectionLeft = card, card
	end)
end
