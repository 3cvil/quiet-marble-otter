

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local GuideGoals = require(script.Parent:WaitForChild("GuideGoals"))
local Places = require(script.Parent:WaitForChild("Places"))
local StarterGun = require(script.Parent:WaitForChild("StarterGun"))

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("TutorialStep")

local SURE_FOR = 3
local OFFER_UNTIL = 15

local GuideSteps = {}

local JOB, BOX, DELIVER, GUN, ROB, WASH, NOTES, PAID = 1, 2, 3, 4, 5, 6, 7, 8
GuideSteps.JOB, GuideSteps.BOX, GuideSteps.DELIVER, GuideSteps.GUN, GuideSteps.ROB = JOB, BOX, DELIVER, GUN, ROB
GuideSteps.WASH, GuideSteps.NOTES, GuideSteps.PAID = WASH, NOTES, PAID
local BIN = 9
GuideSteps.COUNT = 8
GuideSteps.Titles = { "Get a job", "Grab a box", "Deliver it", "Buy a gun", "Rob the store", "Wash the cash", "Take the notes", "Get paid", "Get more cash" }
local LAUNDRY = { "launder", "At the laundromat" }
GuideSteps.Pages = { { "box-delivery" }, { "box-delivery" }, { "box-delivery" }, { "guns" }, { "rob-store" }, LAUNDRY, LAUNDRY, LAUNDRY, { "launder", "None left" } }


function GuideSteps.Step(): number
	local step = player:GetAttribute("TutorialStep")
	return if type(step) == "number" and not player:GetAttribute("TutorialHidden") then step else 0
end

local function Carries(name: string): boolean
	for _, holder in { player.Character or false, player:FindFirstChildOfClass("Backpack") or false } do
		for _, tool in if holder then holder:GetChildren() else {} do
			if tool.Name == name and not tool:GetAttribute("AdminGiven") and not tool:GetAttribute("Withdrawn") then return true end
		end
	end
	return false
end

function GuideSteps.HasDirty(): boolean
	return Carries("Dirty Money")
end




local function Laundry(step: number): number
	local stage = player:GetAttribute("LaundryStage")
	if stage == "Ready" then return NOTES end
	if step == PAID and Carries("Clean Bank Notes") then return PAID end
	if stage == "Washing" then return NOTES end
	return if Carries("Dirty Money") then WASH else BIN
end


local function Short(step: number): number
	if step ~= GUN and step ~= ROB or StarterGun.Carried() then return 0 end
	local left = math.max(StarterGun.Price() - CarriedMoney.Of(player), 0)
	return math.max(math.ceil(left * (100 + ShopCatalog.BANK_FEE) / 100) - (player:GetAttribute("BankBalance") or 0), 0)
end


function GuideSteps.Title(need: number): string
	local short = if need == BOX then Short(GuideSteps.Step()) else 0
	return if short > 0 then ("Earn %s for a gun"):format(ShopCatalog.Format(short)) else GuideSteps.Titles[need]
end


function GuideSteps.Need(step: number): number
	if step >= WASH then return Laundry(step) end
	if step == ROB and not StarterGun.Carried() then step = GUN end
	if Short(step) > 0 then step = DELIVER end
	if step == DELIVER and not player:GetAttribute("CarryingCrate") then step = BOX end
	return step
end


local picked: GuideGoals.Goal?
function GuideSteps.NextGoal(): (GuideGoals.Goal?, boolean)
	local done = string.split(player:GetAttribute("GoalsDone") or "", ",")
	local level = ShopCatalog.PlayerLevel(player)
	if picked and not table.find(done, picked.Key) and level >= picked.Level then return picked, true end
	local left: GuideGoals.Goal? = nil
	for _, goal in GuideGoals do
		if table.find(done, goal.Key) then continue end
		if level >= goal.Level then return goal, true end
		left = left or goal
	end
	return left, false
end


function GuideSteps.Button(goal: GuideGoals.Goal): string
	return if goal.Now().Menu then "Open" else "Set Waypoint"
end


local finding = false
function GuideSteps.Go(goal: GuideGoals.Goal): boolean
	if ShopCatalog.PlayerLevel(player) < goal.Level then return false end
	if finding then return true end
	local step = goal.Now()
	if step.Menu then
		HudActions.Run(step.Menu)
		return true
	end
	if not step.Target then return false end
	finding = true
	local ok, at = pcall(step.Target :: any)
	finding = false
	if not ok or not at then return false end
	picked = goal
	Places.RouteTo(at, true, goal.Key, step.Reach)
	return true
end

function GuideSteps.Finding(): boolean
	return finding
end


function GuideSteps.Offered(): GuideGoals.Goal?
	if workspace:GetAttribute("Learn") then return nil end
	local done = player:GetAttribute("GoalsDone")
	if type(done) ~= "string" or done == player:GetAttribute("GoalsPutAway") or not player:GetAttribute("TutorialFinished")
		or player:GetAttribute("TutorialStep") ~= 0 or ShopCatalog.PlayerLevel(player) >= OFFER_UNTIL then return nil end
	local goal, open = GuideSteps.NextGoal()
	return if open then goal else nil
end
function GuideSteps.PutAway()
	player:SetAttribute("GoalsPutAway", player:GetAttribute("GoalsDone"))
end


local sureStep, sureUntil = 0, 0
GuideSteps.HidAt = 0
function GuideSteps.SkipText(): string
	return if player:GetAttribute("TutorialStuck") then "Skip step"
		elseif sureStep == GuideSteps.Step() and os.clock() < sureUntil then "Sure?" else "Skip"
end
function GuideSteps.Skip()
	local text = GuideSteps.SkipText()
	if text == "Skip step" then
		remote:FireServer("SkipStep")
	elseif text == "Sure?" then
		sureUntil, GuideSteps.HidAt = 0, os.clock()
		remote:FireServer("Hide")
	else
		sureStep, sureUntil = GuideSteps.Step(), os.clock() + SURE_FOR
	end
end

return GuideSteps
