

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local CREW_MOST = 8
local CHAT_METRES = 22
local SEND_AFTER = "1 hour"
local SEND_FEE = "10%"

local function Control(id: string, pad: string, touch: string): string
	local device = UserInputService.PreferredInput
	if device == Enum.PreferredInput.Gamepad then return pad end
	if device == Enum.PreferredInput.Touch then return touch end
	return PlayerSettings.KeyLabel(id)
end

return {
	Title = "Other players",
	Order = 7,
	Articles = {
		{ Key = "crews", Title = "Crews and friends", Words = "gang clan team group leader invite kick disband create join split share money party server friend together",
			Body = {
				{ Head = "Join or start one" },
				{ Steps = {
					"Open Crew in the Interaction Menu.",
					("Start one and invite people, up to %d. Or ask a leader to invite you."):format(CREW_MOST),
				} },
				{ Text = "You see each other on the map and get your own chat. You can still hurt each other." },
				{ Text = "The leader can turn on Money split. Then cash you pay in at an ATM is shared out." },
				{ Tip = "If the leader leaves, the crew ends. Make someone else the leader first." },
				{ Text = "Friend in another server? Type /servers and join them." },
			},
			See = { "give-items", "commands" } },

		{ Key = "commands", Title = "Chat and commands", Words = "slash / command type talk message whisper mute emote dance waypoint deposit withdraw text call voice near local",
			Body = {
				{ Text = ("Only people within about %d metres see what you type. Use Messages on your phone for anyone further away."):format(CHAT_METRES) },
				{ Text = "Type / to see every command. The best ones:" },
				{ Text = "/waypoint atm takes you to the nearest one. Works for any kind of place." },
				{ Text = "/deposit all pays everything in at an ATM." },
				{ Text = "/hands up when you're being robbed. Any emote works like that." },
				{ Text = "/mute and a name, if someone annoys you." },
				{ Tip = "Crew chat also shows over your head, so people next to you can read it." },
			},
			See = { "controls", "map", "report" } },

		{ Key = "give-items", Title = "Giving items and money", Words = "trade give gun hand over drop send pay transfer swap gift ammo scam pick up",
			Body = {
				{ Text = function() return ("Hold the item next to them, press %s, then Give."):format(Control("DropTool", "and hold D-pad down", "three dots and Drop")) end },
				{ Text = ("Send money with Bank on your phone. It costs %s on top."):format(SEND_FEE) },
				{ Text = ("You can send money once you've played for %s. Until then, things you bought with money the game gave you can't be given away either."):format(SEND_AFTER) },
				{ Tip = "There's no trade window, so one of you has to go first. Only swap with people you trust." },
			},
			See = { "bank", "crews", "report" } },

		{ Key = "report", Title = "Rules and reporting", Words = "report cheater hacker exploiter scam harass abuse rules banned allowed staff help mute block spawn kill bug",
			Body = {
				{ Text = "Robbing and killing are part of the game. Cheating, harassing people, spawn killing, scamming and abusing bugs aren't." },
				{ Text = "To report someone, open Report in the Interaction Menu while they're still in your server." },
				{ Text = "For threats or anything unsafe, also use Report in the Roblox menu." },
				{ Tip = "Staff never ask for your password." },
			},
			See = { "commands", "rob-people" } },
	},
}
