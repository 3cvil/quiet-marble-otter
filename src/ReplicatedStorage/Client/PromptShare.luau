--!strict




local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PromptSight = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PromptSight"))

local PromptShare = {}

local TAG = "SharesKey"

local KEYS = { Enum.KeyCode.T, Enum.KeyCode.G, Enum.KeyCode.F, Enum.KeyCode.V, Enum.KeyCode.R }
local PADS = { Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadUp, Enum.KeyCode.ButtonY }
local AHEAD = 2
local STICK = 1
local SOON = 2

type Keys = { Key: Enum.KeyCode, Button: Enum.KeyCode }
type Group = { Id: any, Score: number, Here: boolean, Prompts: { ProximityPrompt } }
local REST = "Rest"

local own: { [ProximityPrompt]: Keys } = {}
local spares: { [any]: Keys } = {}
local first: any = nil

local function Away(prompt: ProximityPrompt, root: BasePart): (number, Vector3?)
	if not prompt.Enabled or prompt.MaxActivationDistance <= 0 then return math.huge, nil end
	local at = PromptSight.Position(prompt)
	return if at then (at - root.Position).Magnitude - prompt.MaxActivationDistance else math.huge, at
end

local function Back(prompt: ProximityPrompt)
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = own[prompt].Key, own[prompt].Button
	own[prompt] = nil
end


function PromptShare.Key(prompt: ProximityPrompt): Enum.KeyCode
	return if own[prompt] then own[prompt].Key else prompt.KeyboardKeyCode
end

local function Free(list: { Enum.KeyCode }, taken: { [Enum.KeyCode]: boolean }): Enum.KeyCode?
	for _, key in list do if not taken[key] then return key end end
	return nil
end


function PromptShare.Settle(all: { [ProximityPrompt]: boolean }, root: BasePart?)
	local near = false
	if root then
		for _, prompt in CollectionService:GetTagged(TAG) do
			if Away(prompt :: ProximityPrompt, root) <= SOON then near = true break end
		end
	end
	if not root or not near then
		for prompt in table.clone(own) do Back(prompt) end
		table.clear(spares)
		first = nil
		return
	end

	local ahead = root.Position + root.CFrame.LookVector * AHEAD
	local groups: { [any]: Group }, used: { [Enum.KeyCode]: boolean } = {}, {}
	local list: { Group } = {}
	for prompt in all do
		local away, at = Away(prompt, root)
		if not at or away > SOON then continue end
		local keys = own[prompt] or { Key = prompt.KeyboardKeyCode, Button = prompt.GamepadKeyCode }
		if keys.Key ~= Enum.KeyCode.E then
			used[keys.Key], used[keys.Button] = true, true
			continue
		end
		local id: any = if prompt:HasTag(TAG) then prompt else REST
		local group = groups[id]
		if not group then
			group = { Id = id, Score = math.huge, Here = false, Prompts = {} }
			groups[id] = group
			table.insert(list, group)
		end
		table.insert(group.Prompts, prompt)
		local score = ((at - ahead) * Vector3.new(1, 0, 1)).Magnitude - (if id == first then STICK else 0)
		group.Score, group.Here = math.min(group.Score, score), group.Here or away <= 0
	end
	table.sort(list, function(a: Group, b: Group) return a.Score < b.Score end)
	first = nil
	for _, group in list do if group.Here then first = group.Id break end end


	local taken = table.clone(used)
	for id, spare in table.clone(spares) do
		if id == first or not groups[id] or used[spare.Key] or used[spare.Button] then spares[id] = nil else taken[spare.Key], taken[spare.Button] = true, true end
	end
	local want: { [ProximityPrompt]: Keys } = {}
	for _, group in list do
		if first == nil or group.Id == first then continue end
		local spare = spares[group.Id]
		local key, button = Free(KEYS, taken), Free(PADS, taken)
		if not spare and key then
			spare = { Key = key, Button = button or Enum.KeyCode.ButtonX }
			spares[group.Id] = spare
			taken[key], taken[spare.Button] = true, true
		end
		if spare then for _, prompt in group.Prompts do want[prompt] = spare end end
	end
	for prompt in table.clone(own) do if not want[prompt] then Back(prompt) end end
	for prompt, spare in want do
		if not own[prompt] then own[prompt] = { Key = prompt.KeyboardKeyCode, Button = prompt.GamepadKeyCode } end
		if prompt.KeyboardKeyCode ~= spare.Key then prompt.KeyboardKeyCode = spare.Key end
		if prompt.GamepadKeyCode ~= spare.Button then prompt.GamepadKeyCode = spare.Button end
	end
end

return PromptShare
