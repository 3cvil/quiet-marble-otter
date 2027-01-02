


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ATMConfig = require(ReplicatedStorage:WaitForChild("ATMConfig"))
local HousingPrices = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("HousingPrices"))
local InviteRewards = require(ReplicatedStorage:WaitForChild("InviteRewards"))
local JobRanks = require(ReplicatedStorage:WaitForChild("JobRanks"))
local LevelUnlocks = require(ReplicatedStorage:WaitForChild("LevelUnlocks"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local TUTORIAL_CASH = 700
local SHIELD_MINUTES = 60
local GROUP_CASH = 5000

local Cash = ShopCatalog.Format

return {
	Title = "Getting started",
	Order = 1,
	Articles = {
		{ Key = "start", Title = "Start here", Words = "tutorial begin new beginner help first how play guide goals skip stuck safe protection",
			Body = {
				{ Text = ("Do the tutorial first. It pays %s."):format(Cash(TUTORIAL_CASH)) },
				{ Tip = "Cash on you is gone if you die. Cash in the bank is safe. Pay in at an ATM often." },
				{ Text = ("Nobody can hurt you for your first %d minutes, unless you hold a weapon or start trouble."):format(SHIELD_MINUTES) },
				{ Text = "Robbery money is dirty. You can't spend it until you wash it at a laundromat." },
				{ Text = "Not sure what to do next? Open Guide on your phone. It gives you one small step at a time." },
			},
			See = { "box-delivery", "rob-store", "launder" } },

		{ Key = "controls", Title = "Controls and settings", Words = "keys buttons keyboard controller touch mobile bind rebind sensitivity crosshair hud volume music fps lag graphics options sprint crouch",
			Body = {
				{ Text = "Every control is in Settings, under Controls. You can change the keys there too." },
				{ Text = "Game running slowly? Turn Particles down in Settings, under Graphics." },
			},
			See = { "shooting", "driving", "commands" } },

		{ Key = "map", Title = "Map, phone and subway", Words = "waypoint route gps marker pin find place where apps bank messages call text spoonify music radio train station travel ober drone delivery",
			Body = {
				{ Text = "Pick any spot on the big map and it draws you a route. Or type /waypoint atm in the chat. That works for any kind of place." },
				{ Text = "The subway takes you across town in seconds. It's shut to you while you're in a fight." },
				{ Text = "Ober on your phone flies shop goods to your home for 1.5 times the price, plus $50 for each shop's drone. It comes out of your bank." },
				{ Tip = "Be home when an Ober parcel lands. Anyone can steal it." },
			},
			See = { "commands", "money" } },

		{ Key = "level-up", Title = "Levels and skills", Words = "xp level rank unlock experience gym train speed stamina strength power health recoil workout treadmill skill",
			Body = {
				{ Text = "Nearly everything gives XP. Levels open better guns, homes and races, and each one pays you cash." },
				{ Text = function()
					return ("%s homes open at level %d and %s homes at level %d. Every job has a level of its own: do it more and it pays more, up to %d%%."):format(
						HousingPrices.TierNames.Medium, LevelUnlocks.HomeLevel("Medium"), HousingPrices.TierNames.High:lower(), LevelUnlocks.HomeLevel("High"), JobRanks.Top * JobRanks.Each * 100 + 0.5)
				end },
				{ Text = "Skills like speed and stamina go up as you use them, and you never lose them. The gym is the quick way. The dear gym trains you twice as fast." },
			},
			See = { "guns", "activities", "homes" } },

		{ Key = "free-money", Title = "Free money and guns", Words = "daily reward login streak code codes group favourite favorite invite friend bonus gift playtime paycheck double time 2x xp pass robux vip",
			Body = {
				{ Text = "Claim in Rewards every day. Miss a day and it starts over." },
				{ Text = "Favourite the game for a free MP5K." },
				{ Text = ("Join the group as well for %s, and more XP and job pay for good."):format(Cash(GROUP_CASH)) },
				{ Text = function() return ("Just playing earns you %s every %d minutes. Collect it at an ATM. Only %d can wait at once."):format(Cash(ATMConfig.Pay.Cash), ATMConfig.Pay.Minutes, ATMConfig.Pay.Most) end },
				{ Text = function() return ("Invite a new friend and you both get %s and %d minutes of double time after %d minutes together."):format(Cash(InviteRewards.CASH), InviteRewards.DOUBLE, InviteRewards.MINUTES) end },
				{ Text = "Every 30 minutes you play, double time starts: 2x cash and XP for 5 minutes. Leaving doesn't reset it." },
				{ Text = "It doubles what you earn, not codes, rewards or refunds. Goods, scrap and printed cash get up to $2,500 extra." },
				{ Text = "Codes go in at any ATM." },
			},
			See = { "bank", "money" } },
	},
}
