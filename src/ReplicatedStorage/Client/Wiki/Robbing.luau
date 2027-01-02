

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ATMConfig = require(ReplicatedStorage:WaitForChild("ATMConfig"))
local Goes = require(ReplicatedStorage:WaitForChild("Goes"))
local HomeUpgrades = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("HomeUpgrades"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local Money = ShopCatalog.Format

local TILL, SAFE = "2 to 4", "5 to 8"
local HOUSE_SECONDS = 75
local CARD, BLANK, RUN_BUNDLES, TIP = 200, 60, 2, 20

local function DevicePrice(): string
	local gear = ReplicatedStorage:WaitForChild("Tools"):WaitForChild("Gear")
	local tool = gear:FindFirstChild("Hacking Device")
	return Money(tool and tool:GetAttribute("Price") or ATMConfig.DevicePrice)
end
local function CrowbarPrice(): string
	local item = ShopCatalog.ById("Crowbar")
	return Money(item and item.Price or 175)
end
local function LaptopPrice(): string
	local item = HomeUpgrades.Find(HomeUpgrades.Gear, "Laptop")
	return if item then Money(item.Price) else "the price in the Home panel"
end
local function Range(pair: { number }): string return ("%d to %d"):format(pair[1], pair[2]) end

return {
	Title = "Robbing",
	Order = 3,
	Articles = {
		{ Key = "rob-store", Title = "Robbing a store", Words = "shop clerk till register hold up safe crack gun aim pawn jeweller robbery rob start first crime police cops wanted jail arrest wait",
			Body = {
				{ Text = "Aim a gun at the clerk and keep aiming. You don't have to shoot." },
				{ Text = "Some clerks shoot back. If the clerk goes down, you still get the till." },
				{ Text = function() return ("A till has %s bundles of dirty cash. Some shops also have a floor safe with %s: empty the till, then use a Hacking Device (%s from Businessman Tony)."):format(TILL, SAFE, DevicePrice()) end },
				{ Text = "Pawn shops, jewellers and check cashing places pay the most." },
				{ Text = Goes.Rule("Store") .. " It's the same for safes, counted on their own." },
				{ Text = "There are no police." },
				{ Tip = "Leave the game within 30 seconds of a robbery or a fight and you lose everything you carry." },
			},
			See = { "launder", "guns", "rob-atm" } },

		{ Key = "rob-house", Title = "Robbing a house", Words = "break in burglary lock pick home flat steal tv bed safe robbery rob crowbar",
			Body = {
				{ Head = "Rob one" },
				{ Steps = {
					function() return ("Buy a crowbar from Mo for %s."):format(CrowbarPrice()) end,
					"Break in at a front door. Lift each pin and let go when its split is on the line.",
					"Search the furniture and take the TV. The safe has dirty cash in it, but you need a Hacking Device.",
					"Sell what you took at the flea market.",
					("Get out within %d seconds, or you lose it all. Once the house is empty you're put outside."):format(HOUSE_SECONDS),
				} },
				{ Text = Goes.Rule("House") },
				{ Text = "You can't rob a player's home while they're online." },
			},
			See = { "home-safe", "launder", "copper" } },

		{ Key = "rob-atm", Title = "Robbing an ATM", Words = "hack smash shoot tow truck pull dye pack jammer businessman tony hacking device cash machine robbery rob",
			Go = "ATM",
			Body = {
				{ Text = function() return ("Hack it for %s bundles of dirty cash. You need a Hacking Device, %s from Businessman Tony (T on the map). It lasts %d tries."):format(Range(ATMConfig.HackBundles), DevicePrice(), ATMConfig.DeviceUses) end },
				{ Text = ("Or break it open: hit it, shoot it or blow it up until the front drops off, then take the %s bundles. Heavy weapons and big guns are quicker."):format(Range(ATMConfig.SmashBundles)) },
				{ Text = ("%d%% of the time a dye pack ruins it all. Tony sells a jammer for %s that makes it %d%%, once."):format(
					ATMConfig.DyeChance * 100 + 0.5, Money(ATMConfig.JammerPrice), ATMConfig.JammedChance * 100 + 0.5) },
				{ Text = ("Or back up a truck with a tow hook, hook it up and drive off hard. That pulls the front off, dye pack and all, for %s bundles."):format(Range(ATMConfig.PullBundles)) },
				{ Text = "Be quick. After 10 seconds anyone can take the cash." },
				{ Text = Goes.Rule("ATM") .. " A lost hack doesn't count." },
			},
			See = { "copper", "cars", "swiping" } },

		{ Key = "swiping", Title = "Loaded cards", Words = "credit bank card seller dealer loaded swiping scam fraud pin homeless swipe clone",
			Go = "CardSeller",
			Body = {
				{ Steps = {
					("Find the card seller. He's somewhere in the circle on your map. Any homeless person tells you the exact spot for %s."):format(Money(TIP)),
					("Buy a loaded card for %s."):format(Money(CARD)),
					"Walk up to an ATM and press Swipe card. Swipe as fast as the lights move, then type the four numbers.",
				} },
				{ Text = ("Each go pays %d bundles of dirty cash. A card works 1 to 3 times, then the ATM keeps it."):format(RUN_BUNDLES) },
				{ Text = Goes.Rule("Card") },
				{ Tip = "Making your own from blank cards is cheaper, and they work more times." },
			},
			See = { "blank-cards", "rob-atm", "launder" } },

		{ Key = "blank-cards", Title = "Blank cards", Words = "make your own card laptop computer load hack credit bank blank clone empty",
			Go = "CardSeller",
			Body = {
				{ Text = "An ATM won't take a blank card. You load it on a laptop first." },
				{ Steps = {
					function() return ("Buy the laptop in the Home panel at home (%s)."):format(LaptopPrice()) end,
					("Buy blank cards from the card seller for %s each."):format(Money(BLANK)),
					"Use the laptop with one on you. Someone's password is hidden in what they post.",
					"Dodge the trace. Get caught and you keep the blank card.",
					"Wait a minute, take it out and use it at an ATM.",
				} },
				{ Tip = "The better you hack, the more times the card works: 2 to 4." },
			},
			See = { "swiping", "homes" } },

		{ Key = "rob-people", Title = "Robbing players and being robbed", Words = "mug player hands up surrender search body steal loot pvp homeless take money robbed",
			Body = {
				{ Text = "Hold a weapon and tell them to put their hands up. If they do, you can take their cash." },
				{ Text = "If they don't, knock them down and search them. You get nearly everything, guns and cards too." },
				{ Text = "A blue name is a protected new player. You can't rob them." },
				{ Text = "Being robbed? Type /hands up. You lose your cash but keep your guns, if they don't shoot you anyway." },
			},
			See = { "downed", "lose-on-death", "bank" } },
	},
}
