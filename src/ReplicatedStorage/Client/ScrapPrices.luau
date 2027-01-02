

local ScrapPrices = { Prices = nil :: { [string]: number }?, At = 0 }

function ScrapPrices.Set(prices: { [string]: number })
	ScrapPrices.Prices, ScrapPrices.At = prices, os.clock()
end


function ScrapPrices.Text(name: string): string
	local price = ScrapPrices.Prices and ScrapPrices.Prices[name]
	if not price then return "" end
	local minutes = (os.clock() - ScrapPrices.At) // 60
	return if minutes < 1 then ("Scrap Dealer $%d"):format(price) else ("Scrap Dealer $%d, %d min ago"):format(price, minutes)
end

return ScrapPrices
