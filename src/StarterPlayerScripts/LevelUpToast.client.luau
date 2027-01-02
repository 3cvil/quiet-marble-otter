





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local LevelUnlocks = require(ReplicatedStorage:WaitForChild("LevelUnlocks"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local Client = ReplicatedStorage:WaitForChild("Client")
local Calm = require(Client:WaitForChild("Calm"))
local Celebrate = require(Client:WaitForChild("Celebrate"))
local UISound = require(Client:WaitForChild("UISound"))

local Player = Players.LocalPlayer
local SHOW_FOR = 4.5
local DETAIL = Color3.fromRGB(215, 215, 220)

local WINDOWS = { "WindowOpen", "PromptsCovered", "MenuOpen", "InMenu", "InCreator" }
local function InWindow(): boolean
	for _, name in WINDOWS do
		if Player:GetAttribute(name) then return true end
	end
	return false
end

local checks: { () -> () } = {}
local function NotNow(): boolean
	if InWindow() then return true end
	if not Calm.Fighting() then return false end
	Calm.After("LevelUp", function()
		for _, check in checks do check() end
	end)
	return true
end


local up: { [any]: () -> () } = {}
local function Show(heading: string, detail: string?, again: () -> ())
	local lines: { any } = { { Text = heading, Size = 18 } }
	if detail then table.insert(lines, { Text = detail, Size = 14, Color = DETAIL }) end
	local card = Notify.Card(lines, SHOW_FOR)
	up[card] = again
	task.delay(SHOW_FOR - 1.5, function() up[card] = nil end)
	UISound.Play("LevelUp")
end


local function NextUnlock(level: number): string?
	local name, ahead = LevelUnlocks.Next(level)
	return if name then "Next: " .. name .. ", level " .. ahead else nil
end


local level = nil
local function Check()
	local xp = Player:GetAttribute("XP")
	if type(xp) ~= "number" then return end
	local now = ShopCatalog.LevelFromXP(xp)
	local before = level
	if level and now > level then
		if NotNow() then return end

		local names, reward = {}, 0
		for passed = level + 1, now do
			reward += ShopCatalog.LevelReward(passed)
			for _, name in LevelUnlocks.At(passed) do table.insert(names, name) end
		end
		for passed = level + 1, now do
			for _, name in ShopCatalog.UnlockedAt(passed) do table.insert(names, name) end
		end
		local detail = if #names > 2 then "New: " .. table.concat(names, ", ", 1, 2) .. " +" .. (#names - 2)
			elseif #names > 0 then "New: " .. table.concat(names, ", ")
			else NextUnlock(now)
		Show("Level " .. now .. "  +" .. ShopCatalog.Format(math.min(reward, 250000)), detail, function() level = before end)
		Celebrate.Cash()
		Celebrate.Ring()
	end
	level = now
end
Player:GetAttributeChangedSignal("XP"):Connect(Check)
Check()


local SKILLS = { "Health", "Speed", "Stamina", "Control", "Power" }
local SHOWN_AS = { Control = "Recoil Control" }
table.insert(checks, Check)
for _, name in SKILLS do
	local attribute = "Skill" .. name .. "Level"
	local last = Player:GetAttribute(attribute)
	local function CheckSkill()
		local now, before = Player:GetAttribute(attribute), last
		if type(last) == "number" and type(now) == "number" and now > last then
			if NotNow() then return end
			Show((SHOWN_AS[name] or name) .. " " .. now, ("+%g%%"):format(now * 1.5), function() last = before end)
		end
		last = now
	end
	table.insert(checks, CheckSkill)
	Player:GetAttributeChangedSignal(attribute):Connect(CheckSkill)
end

for _, name in WINDOWS do
	Player:GetAttributeChangedSignal(name):Connect(function()
		if InWindow() then
			for card, again in up do
				Notify.Remove(card)
				again()
			end
			table.clear(up)
			return
		end
		task.wait(0.3)
		if InWindow() then return end
		for _, check in checks do check() end
	end)
end
