




local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))

local DOWNED_TIME, GET_UP_HEALTH = 20, 15
local HEAL_SHARE = 40
local BODY_SEARCH, BODY_STAYS, LEAVE_WAIT = 20, 2, 30

local function Control(id: string, pad: string, touch: string): string
	local device = UserInputService.PreferredInput
	if device == Enum.PreferredInput.Gamepad then return pad end
	if device == Enum.PreferredInput.Touch then return touch end
	return PlayerSettings.KeyLabel(id)
end

return {
	Title = "Guns and fighting",
	Order = 4,
	Articles = {
		{ Key = "guns", Title = "Buying a gun", Words = "weapon pistol rifle shotgun smg mo hollis store price level sell best cheap ak glock pass list",
			Go = "Guns",
			Body = {
				{ Text = "Mo sells pistols and SMGs. Hollis sells rifles and shotguns." },
				{ Tip = "You lose your gun when you die. Don't carry one you can't afford to buy again." },
				{ Text = "Robux let you skip a gun's level. You still pay its price in the store." },
				{ Text = "Buy a couple of bandages while you're there." },
				{ Text = ("The stores buy their guns back for %d%% of the price."):format(ShopCatalog.SELL_BACK * 100 + 0.5) },
				{ Text = "Don't aim at the owners. They shoot." },
			},
			See = { "ammo", "shooting", "black-market" } },

		{ Key = "shooting", Title = "Shooting and melee", Words = "aim recoil spread fire mode hit headshot punch fists block kick grab bat knife fight practice range drive by car weapon",
			Body = {
				{ Text = "Shoot in short bursts. Crouching cuts the kick, and headshots hurt most." },
				{ Text = "In a car, only passengers can shoot. On a motorbike the rider can too, but it kicks a lot and hits little. Pistols and SMGs only." },
				{ Text = "Practise for free on the range at Mo's." },
				{ Text = function()
					return ("In a fist fight, hold and let go for a heavy hit. If they keep blocking, kick (%s) or grab (%s)."):format(
						Control("Kick", "press the right stick", "Kick button"), Control("Grab", "X with bare fists", "Grab button"))
				end },
				{ Text = "Every swing uses stamina. At zero you can't swing." },
			},
			See = { "guns", "controls", "downed" } },

		{ Key = "ammo", Title = "Ammo and attachments", Words = "bullets rounds shells reload magazine scope sight suppressor silencer grip laser barrel upgrade parts mods hollow point armour piercing",
			Go = "Guns",
			Body = {
				{ Text = ("Buy a lot of ammo at once and it's up to %d%% off."):format(ShopCatalog.AMMO_BULK[1].Off * 100 + 0.5) },
				{ Text = "Hold Reload to switch between the kinds of ammo you carry." },
				{ Text = "A suppressor with subsonic rounds is almost silent. Either one alone is only a bit quieter." },
				{ Text = "Shooting through a suppressor wears the gun, three times faster without subsonic rounds. Any gun store repairs it." },
				{ Text = "You buy an attachment once for each gun model. Lose the gun, buy it again, and the parts go back on for free." },
			},
			See = { "guns", "black-market" } },

		{ Key = "black-market", Title = "The black market", Words = "arms dealer illegal heavy armour armor grenade frag molotov flashbang minigun night vision goggles throwable secret best guns",
			Body = {
				{ Text = "One dealer sells what the stores won't: grenades, heavy armour, night vision and the biggest guns." },
				{ Text = "He's not on the map and he moves every 30 minutes. You have to find him yourself." },
				{ Text = ("Heavy armour stops %d%% of bullet damage, but you run a lot slower. The vests in clothes stores are just for looks."):format(HeavyArmour.PROTECTION * 100 + 0.5) },
			},
			See = { "guns", "ammo" } },

		{ Key = "downed", Title = "Going down and healing", Words = "health heal bandage revive knocked carry stomp give up food eat hurt fall fire burning finish medkit hospital",
			Body = {
				{ Text = ("At zero health you go down, not dead. Crawl to cover. You get up after %d seconds with %d health, but any more damage kills you."):format(DOWNED_TIME, GET_UP_HEALTH) },
				{ Text = "A friend can revive you. With a bandage it's almost instant." },
				{ Text = ("A bandage heals %d%% over a few seconds, even if you get hurt again. Food is slower, and stops if you get hurt."):format(HEAL_SHARE) },
				{ Text = "On fire? Get into water." },
			},
			See = { "lose-on-death", "rob-people" } },

		{ Key = "lose-on-death", Title = "What you lose when you die", Words = "die death respawn spawn body corpse loot lost items gun protection shield safe leave combat log quit save",
			Body = {
				{ Text = "You lose everything you carry: guns, cash, dirty money and loot." },
				{ Text = "You keep your bank, your safe, your home, cars, clothes and levels." },
				{ Text = ("Your things stay on your body for %d minutes. Go back and search it for %d seconds, if nobody beats you to it."):format(BODY_STAYS, BODY_SEARCH) },
				{ Tip = ("Leaving within %d seconds of a fight or robbery counts as dying."):format(LEAVE_WAIT) },
				{ Text = "With a home you wake up next to your safe. Keep a spare gun in there." },
			},
			See = { "home-safe", "bank" } },
	},
}
