


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActivityConfig = require(ReplicatedStorage:WaitForChild("ActivityConfig"))
local Goes = require(ReplicatedStorage:WaitForChild("Goes"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local Skydive, Meet, Run = ActivityConfig.Skydive, ActivityConfig.CarMeet, ActivityConfig.PackageRun
local HOURLY_MAX = 15000

local Cash = ShopCatalog.Format

return {
	Title = "Things to do",
	Order = 6,
	Articles = {
		{ Key = "activities", Title = "Fun that pays", Words = "activity bmx stunts skate park car meet club dance dj boat jet ski speedboat sea shark swim hire night fun bored",
			Body = {
				{ Text = "BMX stunts: mix flips and spins, and land on your wheels." },
				{ Text = ("Car meet: opens at %d PM in the game. Fit the parts tonight's theme asks for."):format(Meet.Opens - 12) },
				{ Text = "Club: hit the arrows on the beat. Night pays half as much again." },
				{ Text = ("All of it together, with races and skydiving, pays up to %s an hour. After that a win gives back your entry fee at most, until the hour is up."):format(Cash(HOURLY_MAX)) },
				{ Text = "See it through and you always get at least your entry money back. The club gives it back on your first dance." },
				{ Tip = "Don't swim far out. A shark will come, and one bite kills." },
			},
			See = { "races", "package-run", "skydive" } },

		{ Key = "package-run", Title = "Package runs", Words = "package run plane drop sea boat jet ski speedboat buoy smuggle deliver parachute float",
			Go = "Package run",
			Body = {
				{ Steps = {
					("At level %d, take a run from the Smuggler at the boat hire dock."):format(Run.Level),
					"Watch the plane. Drive to where the package lands to pick it up.",
					"Bring it ashore. The green light and your map show where it goes.",
					"Get there on foot or by car, get out and hand it to the man waiting.",
				} },
				{ Text = ("You have %d minutes. Further away pays more, about %s to %s in dirty cash."):format(Run.Seconds // 60, Cash(Run.Base + 150), Cash(Run.Base + 600)) },
				{ Text = Goes.Rule("Package run") },
				{ Tip = "Get killed or knocked down and you drop it. Whoever hands it over gets paid." },
			},
			See = { "activities", "driving" } },

		{ Key = "races", Title = "Races", Words = "race street car bike track lap medal gold friends route own harbour avenue block cross town",
			Go = "Race",
			Body = {
				{ Head = "Run your first race" },
				{ Steps = {
					"Stop on the chequered line of a race on your map and pay to enter.",
					"Wait for Go, or you lose your entry.",
					"Drive through the gold rings. Beat the bronze time to win money. Finish slower and you get your entry back.",
				} },
				{ Text = "If others race too, whoever comes first takes everyone's entry money. Harbour Run needs a jet ski." },
				{ Text = "Racing friends for fun? Open Races in the Interaction Menu. It's free and you can make your own route." },
			},
			See = { "cars", "driving", "activities" } },

		{ Key = "skydive", Title = "Skydiving", Words = "parachute jump helicopter helipad plane fly rings landing bullseye",
			Go = "Skydive",
			Body = {
				{ Head = "Make a jump" },
				{ Steps = {
					("Go to the helicopter in the waterfront park. You need level %d and %s."):format(Skydive.Level, Cash(Skydive.Price)),
					"Press jump to drop, and steer through the rings.",
					"Press jump again to open your parachute. It never opens by itself: open it when the button turns red, or you die.",
					"Land on the target.",
				} },
				{ Tip = "Falling, W goes nose down and S slows you. Under the parachute, hold S to come down gently on the target." },
			},
			See = { "activities", "races" } },

		{ Key = "clothes", Title = "Clothes, hair and masks", Words = "outfit shoes jewellery chain mask hat bag barber hair beard surgery face skin height wardrobe drip fit emotes appearance",
			Go = "Shop",
			Body = {
				{ Text = "Shoes make you faster and give you more stamina: the dearer the pair, the more, up to 5%." },
				{ Text = "A mask hides your name and level, so nobody knows who robbed them. It wears out while you wear it." },
				{ Text = "You keep your clothes when you die. Change with Outfit in the Interaction Menu." },
				{ Text = "Surgery changes your face, skin and height. The cheap place hurts." },
			},
			See = { "homes", "commands" } },
	},
}
