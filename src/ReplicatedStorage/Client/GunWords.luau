--!strict


local GunWords = {}

local LINES: { [string]: string } = {

	["Scrap Pistol"] = "Mostly pipe and tape. Stand close and don't get attached.",
	["Walther PPK"] = "James Bond's signature sidearm.",
	["FN 5-7"] = "Definitely more well made than you.",
	["Glock 17"] = "Pretty boring, but it gets the job done.",
	["Glock 19"] = "Still boring, but it's now a bit more compact.",
	["M1911"] = "Good for larping as a PTSD-ridden WW2 veteran.",
	["Beretta M9A3"] = "You probably know this from COD.",
	["CZ-75"] = "Czech engineering with good recoil control.",
	["P320"] = "The US military loves this thing, although it might shoot you if you drop it.",
	["USP Compact"] = "Small, even though size doesn't matter. It's what you do with it.",
	["Desert Eagle"] = "It'll break your wrist, but you can probably kill a bear with it.",
	["S&W 500"] = "The most powerful revolver in the world that you can actually buy.",
	["Glock 19 Switch"] = "Used by your favourite rapper. Get ready to miss 100% of your shots.",
	["Micro Uzi"] = "Incredible at close range, but good luck hitting anyone far away.",

	["Mini Uzi"] = "Spray and pray.",
	["MP5K"] = "Handy for close quarters assassinations.",
	["MP7"] = "Just like the MP5K. Except now it shoots bigger bullets.",
	["P90"] = "Have fun trying to load this.",
	["Skorpion EVO"] = "Sounds awesome. Is awesome.",
	["Benelli M4"] = "Wouldn't wanna be on the wrong side of this bad boy.",
	["Double Barrel"] = "Good luck if you miss your first two shots.",
	["Sawed-Off 870"] = "Even less accurate than the original.",
	["Shockwave"] = "Has no shoulder stock. No one knows why.",

	["AK-74U"] = "You know it. I know it. Will work after being run over by a tank.",
	["AKMS"] = "You probably confuse this for an AK-47.",
	["AR-15"] = "Boring, but incredibly accurate and looks cool.",
	["Draco"] = "Not particularly accurate, but a decent all-rounder.",
	["M1 Garand"] = "The greatest battle implement ever devised.",
	["Remington 700"] = "A classic rifle. Great for annoying people who can't shoot back.",
	["Ruger 10/22"] = "Might just kill an ant. What's stopping power?",
	["Winchester 94"] = "Heavy, but makes you look like a cowboy. What more could you possibly need?",

	["M4A1"] = "Blisteringly powerful rifle. Shreds through anyone at any range.",
	["M249"] = "Great for mowing down crowds of people all at once.",
	["MG42"] = "Sounds like it came from hell. Good luck controlling the recoil, though.",
	["Minigun"] = "Once it's spun up, no one is surviving.",
	["BFG-50"] = "Standing on its end, it's taller than you.",
	["Flare Gun"] = "Burns your enemies alive, if you manage to hit them.",

	["Fists"] = "Free, and you can't leave them at home.",
	["Baseball Bat"] = "Longest reach on the rack.",
	["Sledgehammer"] = "Five swings and you'll need a rest.",
	["Machete"] = "Check who's beside you before you swing.",
	["Combat Knife"] = "Quick, if you can get close enough.",
	["Crowbar"] = "Mostly sold to people who've lost their keys.",
	["Brass Knuckles"] = "You can still grab people with these on.",

	["Frag Grenade"] = "Throw it further than you think you should.",
	["Flashbang"] = "Loud, bright, but non-lethal.",
	["Molotov"] = "Not a particularly nice way to die.",
	["Box Finder"] = "Leads you to electrical boxes. What you do there is your business.",
	["Hacking Device"] = "Eventually breaks, but good while it lasts.",
	["Dye Pack Jammer"] = "Stops the red stuff. Usually.",
	["Amaz1 Scanner"] = "Some driver is still looking for it.",
	["Heavy Armour"] = "Stops most damage, but you won't be winning any races. Not like you would do anyway.",
	["Night Vision Goggles"] = "Shows IR lasers, and also provides greater detail in the night.",
	["Bandage"] = "Heal your poorly wounds.",
	["Milk"] = "Blue top. Fresh every morning.",

	["Chips"] = "Half of the bag is air.",
	["Soda"] = "Mostly sugar. The rest is bubbles.",
	["Hot dog"] = "Better not to ask what's in it.",
	["Burger"] = "Mmm, cheezburger.",
	["Pizza"] = "One slice. Nobody ever stops at one.",
	["Bloxy Cola"] = "The classic. Best served cold.",
	["Apple"] = "Still has the sticker on.",
	["Banana"] = "Best eaten the day you buy it.",
	["Smoothie"] = "Costs more than the fruit that's in it.",
	["Salad"] = "Good for you. That's about all you can say for it.",
}


local PARTS: { [string]: string } = {
	Compensator = "Stops the muzzle from climbing so much.",
	MuzzleBrake = "Wear earplugs. Your neighbours should too. And the ones that live a mile away.",
	FlashHider = "Helps on long bursts.",
	Suppressor = "Shoot a bit quieter for a sleek aesthetic. Looks badass.",
	MatchBarrel = "Good if you want to shoot long distances, and spend a lot of money.",
	LongBarrel = "Gets the round there even sooner.",
	TitaniumBarrel = "Machined in the finest cartel workshop.",
	HeavyBarrel = "Helps with fully automatic fire.",
	RedDot = "Saves you squinting down the irons.",
	Holo = "Big ol' window.",
	Scope = "Great from a roof, maybe don't use it in a hallway.",
	ExtendedMag = "Sticks out a bit, but now you got more bullets.",
	DrumMag = "Holds even more! Now, if you run out of bullets, you are definitely just bad.",
	QuickMag = "Faster reloads.",
	FlaredMagwell = "Useful for when your hands are shaking.",
	VerticalGrip = "Gives your front hand something to do.",
	AngledGrip = "Feels wrong for a day, then it's probably better.",
	StippledGrip = "I made the dots myself with a soldering iron.",
	RubberGrip = "Feels a bit like your old bike handle. Helps on fast shots.",
	WalnutGrip = "Comes up quicker, and looks pretty nice on a shelf.",
	MatchTrigger = "Gives a short, clean pull.",
	LightSpring = "Useful if you have trigger discipline.",
	Switch = "I'll fit it, but I'm standing behind you.",
	HollowPoints = "Prevents collateral damage, if you care about that.",
	PlusP = "May spontaneously explode your gun. But it's fun, so who cares.",
	Birdshot = "Meant for ducks, so get close to your \"ducks\".",
	Slugs = "Turns a shotgun into a kinda rifle.",
	RedLaser = "Comes in any colour.",
	IRLaser = "You probably can't see it.",
	Flashlight = "I took the bulb from my kitchen.",
	WeaponLight = "Good for lighting up bodies from across the road.",
	FinishTan = "Hides dust well, if you are dirty.",
	FinishOlive = "A lovely bit of army green.",
	FinishTungsten = "Dark grey, looks quite nice, I must say.",
	FinishChrome = "Shows every fingerprint. Maybe buy a cloth.",
	FinishGold = "I can't talk you out of it, can I?",
}

local function Plain(name: string): string
	local at = string.find(name, " - ", 1, true)
	return if at then string.sub(name, 1, at - 1) else name
end


function GunWords.Line(tool: Tool): string
	return LINES[Plain((tool:GetAttribute("SaveId") or tool.Name))] or tool.ToolTip
end

function GunWords.PartLine(id: string): string
	return PARTS[id] or ""
end

return GunWords
