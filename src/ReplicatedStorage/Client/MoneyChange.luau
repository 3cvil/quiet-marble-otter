--!strict

local MoneyChange = { STAYS = 2 }


function MoneyChange.New(show: (number) -> ()): (number) -> ()
	local sum, turn = 0, 0
	return function(by: number)
		if by == 0 then return end
		sum += by
		turn += 1
		local mine = turn
		show(sum)
		task.delay(MoneyChange.STAYS, function()
			if turn ~= mine then return end
			sum = 0
			show(0)
		end)
	end
end

function MoneyChange.Text(by: number, words: string): string
	return (if by > 0 then "+" else "-") .. words
end

return MoneyChange
