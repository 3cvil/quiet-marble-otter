


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ATMConfig = require(ReplicatedStorage:WaitForChild("ATMConfig"))
local Goes = require(ReplicatedStorage:WaitForChild("Goes"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local Money = ShopCatalog.Format

local BOX_PAY = "$55 to $305"
local COPPER_WIRE = "$155 to $235"
local COPPER_BACK = "15 to 25 minutes"
local SEND_AFTER = "1 hour"
local SEND_FEE = "10%"
local WASH_MOST, WASH_SECONDS, WASH_PAYS = 20, 21, 250
local QUICK_RATE = 140

local function GearPrice(name: string, usual: number): string
	local tools = ReplicatedStorage:FindFirstChild("Tools")
	local gear = tools and tools:FindFirstChild("Gear")
	local tool = gear and gear:FindFirstChild(name)
	return Money((tool and tool:GetAttribute("Price")) or usual)
end

return {
	Title = "Making money",
	Order = 2,
	Articles = {
		{ Key = "money", Title = "Ways to make money", Words = "earn cash rich fast best job work grind farm how income pay lucky",
			Body = {
				{ Text = "Broke? Do box deliveries. You need nothing and it's safe." },
				{ Text = "Got a gun? Rob stores." },
				{ Text = "Got a Hacking Device? Hack ATMs. Tow the machine away first and it pays the most." },
				{ Text = "Got a good home? Print cash, make sneakers or grow lettuce while you do other things." },
				{ Text = ("Robberies pay in bundles of dirty money. A bundle is about %s once you wash it."):format(Money(WASH_PAYS)) },
				{ Text = "You can only do so many of each in a row. When you run out, do something else and come back." },
				{ Tip = "Pay changes every time. Now and then you get lucky and it's huge." },
			},
			See = { "box-delivery", "rob-store", "rob-atm", "home-business" } },

		{ Key = "box-delivery", Title = "Jobs", Words = "legal job truck crate parcel box delivery shop ironing shirt car wash nails food orders wok restaurant work honest",
			Go = "Delivery",
			Body = {
				{ Head = "Box delivery" },
				{ Steps = {
					"Take a box from the back of the delivery truck.",
					"Follow the route and give it to the clerk.",
				} },
				{ Text = ("A box pays %s. The further it goes, the more you get. Drop it or die and you get nothing."):format(BOX_PAY) },
				{ Text = Goes.Rule("Box") },
				{ Head = "The rest" },
				{ Text = "You can also wash cars, do nails, pack food orders and iron shirts. Jobs on your phone shows the way, and how many you have left." },
				{ Text = "Now and then somebody whose car you washed wants it driven home. Get it there in one piece for extra pay." },
				{ Tip = "Do it well. A poor job pays less than half." },
			},
			See = { "money", "free-money" } },

		{ Key = "copper", Title = "Stealing scrap copper", Words = "scrap wire dealer electrical box abandoned house metal tracker pistol craft sell strip",
			Body = {
				{ Head = "Get some and sell it" },
				{ Steps = {
					"Smash open a tall grey electrical box on the outside of a building, or the panel in an abandoned house. A gun or a melee weapon is quicker than your fists.",
					"Cut every wire, but never while it's sparking. Then take the scrap copper.",
					("Sell it to a Scrap Dealer. Houses give Scrap Copper Wire (%s). Boxes give Scrap Copper Coils (about $140) and Rusty Scrap Wire (about $20)."):format(COPPER_WIRE),
				} },
				{ Text = ("An empty box fills up again after %s, so keep moving. You drop your scrap copper if you die."):format(COPPER_BACK) },
				{ Text = Goes.Rule("Copper") },
				{ Text = "Any three pieces of scrap and $150 also get you a Scrap Pistol from him. It hits hard up close, but falls apart after a couple of magazines." },
				{ Text = function() return ("He sells the Electrical Box Tracker too (%s). Its dial points at the nearest full box."):format(GearPrice("Electrical Box Tracker", 1050)) end },
			},
			See = { "porch-pirate", "rob-atm", "money" } },

		{ Key = "porch-pirate", Title = "Parcels and the flea market", Words = "steal package porch box amazon scanner sell trader buy low high market sneakers lettuce scrap",
			Go = "Job",
			Body = {
				{ Text = "Cardboard boxes on porches can be stolen. Lift slowly, or you wake the house." },
				{ Text = Goes.Rule("Parcel") },
				{ Text = "Sell them to a Porch Pirate. He buys your sneakers and lettuce too." },
				{ Text = function() return ("His Amaz1 Scanner (%s) shows roughly where parcels are."):format(GearPrice("Amaz1 Scanner", 750)) end },
				{ Text = "The flea market south of Mo's buys all of that, and scrap too. Prices move every minute: see them in Flea market on your phone." },
			},
			See = { "copper", "home-business", "grow-op" } },

		{ Key = "bank", Title = "Bank and ATMs", Words = "deposit withdraw send transfer pay in take out cash atm fee code balance safe",
			Go = "ATM",
			Body = {
				{ Text = "Money in the bank can't be stolen or lost. Shops take the cash on you first and the rest from the bank, with a 6% bank fee." },
				{ Text = "Dirty money can't go in. Wash it first." },
				{ Text = ("Send money with Bank on your phone. It costs %s on top and you can't undo it."):format(SEND_FEE) },
				{ Text = ("You can take out %s at a time. Sending money opens after you've played for %s."):format(Money(ATMConfig.MaxWithdraw), SEND_AFTER) },
			},
			See = { "launder", "give-items", "free-money" } },

		{ Key = "launder", Title = "Washing dirty money", Words = "clean dirty money laundromat launderette laundry bundle wash quikclean notes machine bin",
			Go = "Laundromat",
			Body = {
				{ Head = "At the laundromat" },
				{ Steps = {
					("Put up to %d bundles of dirty cash in a washing machine."):format(WASH_MOST),
					("Wait %d seconds and take the clean cash out."):format(WASH_SECONDS),
					"Pay it in at an ATM.",
				} },
				{ Text = "Stay close: anyone can take dirty cash out of a machine until it's washed." },
				{ Text = "Cash in a machine stays there if you leave the game." },
				{ Text = ("You get about %s a bundle. QuikClean on your phone works anywhere, but only pays about %s."):format(Money(WASH_PAYS), Money(QUICK_RATE)) },
				{ Head = "None left" },
				{ Text = "There's a free bundle of dirty cash in the bin at Bottom Dollar Cleaning." },
			},
			See = { "bank", "rob-store", "lose-on-death" } },
	},
}
