



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Prices = ReplicatedStorage:WaitForChild("Prices")
local HousingPrices = require(Prices:WaitForChild("HousingPrices"))
local Goes = require(ReplicatedStorage:WaitForChild("Goes"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local Money = ShopCatalog.Format

local PRINTER, CUTTER, PLATES, SUPPLIES = 30000, 23000, 8000, 700
local SEWING, KIT, KIT_PAIRS = 29000, 250, 4
local BURNS = 9

return {
	Title = "Cars and homes",
	Order = 5,
	Articles = {
		{ Key = "cars", Title = "Getting a car or bike", Words = "vehicle buy dealership motorbike bicycle bmx scooter truck tow spawn call garage lost respawn price cheap fastest",
			Go = "Cars",
			Body = {
				{ Head = "Buy one" },
				{ Steps = {
					"Cars and motorbikes are at the vehicle dealership. Bicycles are at the bike store.",
					"Buy one, then press Spawn. It's yours for good.",
				} },
				{ Head = "Get it out" },
				{ Text = "Free where you bought it, or from the Home panel in a mid-range or high-end home." },
				{ Text = "Anywhere else, press Call in Cars on your phone. It costs more the further you are from the dealership, and nothing with the pass." },
				{ Text = "You can have one out at a time. It goes away when you die or leave." },
			},
			See = { "driving", "races", "homes" } },

		{ Key = "driving", Title = "Driving, locks and repairs", Words = "handbrake drift seat key lock steal damage smoke fire tyre tire flat fix repair customs tune paint engine exhaust upgrade wash",
			Go = "Tuning",
			Body = {
				{ Text = "Your driver's door starts locked. The other doors start open." },
				{ Text = ("Black smoke means get out soon. Once it burns you have %d seconds before it blows up."):format(BURNS) },
				{ Text = "Fix it for free at Southside Customs. Get it out again and it's whole too, only still dirty." },
				{ Text = "Parts you buy there stay on that car for good." },
				{ Text = "Pull the handbrake in a turn to slide, and steer the other way to come out of it. Pull it again to swing the car the other way." },
				{ Text = "On a motorbike you can fire pistols and submachine guns, but don't expect to hit much." },
			},
			See = { "cars", "races" } },

		{ Key = "homes", Title = "Getting a home", Words = "house flat apartment rent buy property evicted move swap spawn door friends garage wardrobe outfit upgrade furniture laptop",
			Body = {
				{ Head = "Get your first one" },
				{ Steps = {
					"Pick one in Homes on your phone and press Route.",
					"Go to the front door and rent it.",
				} },
				{ Text = function() return ("You pay rent for every %d minutes you play. If you can't pay you're out, but your things are kept for your next home."):format(HousingPrices.RentTime / 60) end },
				{ Head = "Why rent a better one" },
				{ Text = function()
					local low, high = HousingPrices.Perks.Low, HousingPrices.Perks.High
					return ("A bigger safe (%d to %d slots), %d to %d lettuce pots, %d to %d machines and %d to %d outfits. Mid-range and high-end homes have a garage too."):format(
						HousingPrices.SAFE_SLOTS + low.Safe, HousingPrices.SAFE_SLOTS + high.Safe, low.Pots, high.Pots, low.Machines, high.Machines, low.Outfits, high.Outfits)
				end },
				{ Text = "They fit bigger upgrades too, like a second safe." },
				{ Tip = "Upgrades and paint stay in the old home when you move. Your things and machines come with you, and as many plants as the new home has pots for." },
			},
			See = { "home-safe", "home-business", "grow-op" } },

		{ Key = "home-safe", Title = "Safes, lockers and door locks", Words = "storage store items keep locker stash vault slots door lock friends guests alarm steal protect",
			Go = "Lockers",
			Body = {
				{ Text = "Whatever is in your safe stays yours when you die. Nobody else can open it." },
				{ Text = "Storage lockers around the city open the same safe. You don't need a home for them." },
				{ Text = "Need more room? Buy a bigger safe in the Home panel." },
				{ Tip = "Lock your front door. Anyone who gets in can take finished goods off your machines and pick your lettuce." },
			},
			See = { "homes", "lose-on-death" } },

		{ Key = "home-business", Title = "Printing cash and sneakers", Words = "printer money counterfeit fake shoes sewing machine cutter plates supplies ink paper home business work slot passive",
			Body = {
				{ Text = "Vern sells the machines out of his white van. He's on the map." },
				{ Head = "Sneakers" },
				{ Steps = {
					("Buy a sewing machine for your home from Vern (%s), and Sneaker Kits from Sole Stop (%s for %d pairs)."):format(Money(SEWING), Money(KIT), KIT_PAIRS),
					"Sew along the dashes, left shoe first and then the right. You get each pair as soon as it's sewn.",
					"Stop when you like. The rest of the kit stays in the machine.",
					"Sell them to a Porch Pirate for about $190 each.",
				} },
				{ Text = Goes.Rule("Sneakers") .. " A second machine has its own." },
				{ Head = "Cash" },
				{ Steps = {
					("Get a mid-range home or better, a printer and a cutter from Vern, and Printing Plates from a pawn shop. That's %s in all."):format(Money(PRINTER + CUTTER + PLATES)),
					("Buy Print Supplies from a dollar store, %s a run."):format(Money(SUPPLIES)),
					"Load the printer and line up the inks. The better you line them up, the more you get.",
					"Cut the sheets, then wash the 5 to 8 bundles of dirty cash.",
				} },
				{ Tip = "One run in three jams, so check on it. The printer and the cutter keep going while you're out." },
			},
			See = { "homes", "launder", "home-safe" } },

		{ Key = "grow-op", Title = "Growing lettuce", Words = "grow plant seeds farm weed pot water light sprinkler fertiliser harvest crate drone parcel",
			Body = {
				{ Steps = {
					"Fill a cart in the Grow app and check out. A drone drops it at your door.",
					"Plant them in the pots at home and water them when the soil goes pale.",
					"Trim off the yellow leaves halfway through.",
					"Sell the crates to a Porch Pirate for about $245 each.",
				} },
				{ Text = "A Grow Light makes them grow faster and a Sprinkler waters them for you." },
				{ Tip = "Plants die if you leave the game. Harvest first." },
			},
			See = { "home-safe", "porch-pirate", "homes" } },
	},
}
