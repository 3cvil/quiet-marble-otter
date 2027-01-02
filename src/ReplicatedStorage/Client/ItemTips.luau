--!strict


local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")



export type Tip = { Id: string, Top: string, Bottom: string, Kind: string?, Held: { string } }

local ItemTips = {}

local PLANT: Tip = { Id = "G", Top = "Plant your seeds", Bottom = "Use the grow bed in your home", Held = { "Grow bed", "Plant in" } }
local GEAR: Tip = { Id = "g", Top = "Set it up at home", Bottom = "Carry it over to your grow bed", Held = { "Grow bed", "Set up at" } }
local EAT: Tip = { Id = "e", Top = "Heals slowly until you're hurt", Bottom = "Hold it and {Click} to eat", Held = { "LMB", "Eat" } }
local DRINK: Tip = { Id = "d", Top = "Heals slowly until you're hurt", Bottom = "Hold it and {Click} to drink", Held = { "LMB", "Drink" } }
local SMASH: Tip = { Id = "M", Top = "You can smash ATMs with this", Bottom = "Hit one until it breaks open", Kind = "ATM", Held = { "ATM", "Smash" } }
ItemTips.Items = {
	["Hacking Device"] = { Id = "H", Top = "You can hack ATMs and safes", Bottom = "Walk up to one and press Hack", Kind = "ATM", Held = { "ATM", "Hack" } },
	["Dye Pack Jammer"] = { Id = "j", Top = "Now go and smash an ATM", Bottom = "The dye pack will rarely go off", Kind = "ATM", Held = { "ATM", "Smash" } },
	["Dirty Money"] = { Id = "D", Top = "Wash your dirty cash", Bottom = "Put it in a washer at a laundromat", Kind = "Laundromat", Held = { "Laundromat", "Wash at" } },
	["Clean Bank Notes"] = { Id = "N", Top = "Pay your cash into the bank", Bottom = "Any ATM will take it", Kind = "ATM", Held = { "ATM", "Pay in at" } },
	["Loaded Card"] = { Id = "L", Top = "Take the card to an ATM", Bottom = "Swipe it there for dirty cash", Kind = "ATM", Held = { "ATM", "Use at" } },
	["Blank Card"] = { Id = "B", Top = "This card is blank", Bottom = "Load it on the laptop in your home", Held = { "Laptop", "Load on" } },
	["Lettuce Seeds"] = PLANT, ["Lettuce Seeds x4"] = PLANT, ["Grow Light"] = GEAR, Sprinkler = GEAR,
	Fertiliser = { Id = "F", Top = "Use this on a plant at home", Bottom = "Trim it after for a second crate", Held = { "Grow bed", "Use at" } },
	["Print Supplies"] = { Id = "P", Top = "Load your printer at home", Bottom = "There's paper and ink for one run", Held = { "Printer", "Load in" } },
	["Printing Plates"] = { Id = "p", Top = "Fit these to your printer", Bottom = "You only have to do it once", Held = { "Printer", "Fit to" } },
	["Cash Sheets"] = { Id = "c", Top = "Cut these into dirty cash", Bottom = "Put them in your cutter at home", Held = { "Cutter", "Put in" } },
	["Sneaker Kit"] = { Id = "K", Top = "Sew these into sneakers", Bottom = "Use a sewing machine in your home", Held = { "Sewing machine", "Use in" } },
	Bandage = { Id = "A", Top = "Heal yourself or a friend", Bottom = "Hold the bandage and {Click}", Held = { "LMB", "Heal" } },
	Milk = { Id = "W", Top = "Drink your milk", Bottom = "Hold it and {Click}", Held = { "LMB", "Drink" } },
	Chips = EAT, ["Hot dog"] = EAT, Burger = EAT, Pizza = EAT, Apple = EAT, Banana = EAT, Salad = EAT, Soda = DRINK, ["Bloxy Cola"] = DRINK, Smoothie = DRINK,
	Crowbar = { Id = "h", Top = "You can break into houses now", Bottom = "Press Break in at any front door", Held = { "Front door", "Break in" } },
	Sledgehammer = SMASH, ["Baseball Bat"] = SMASH,
	Fists = { Id = "f", Top = "Fight with your fists", Bottom = "{Click} to punch, hold to hit harder", Held = { "LMB", "Punch" } },
} :: { [string]: Tip }

local function Sell(id: string, buyer: string, kind: string): Tip
	return { Id = id, Top = "Sell to the " .. buyer, Bottom = "{Item}", Kind = kind, Held = { buyer, "Sell to" } }
end
ItemTips.Buyers = {
	["Scrap Dealer"] = Sell("S", "Scrap Dealer", "Scrap"),
	["Flea market"] = { Id = "E", Top = "Sell it at the flea market", Bottom = "{Item}", Kind = "Market", Held = { "Flea market", "Sell at" } },
	["Porch Pirate"] = Sell("J", "Porch Pirate", "Job"),
} :: { [string]: Tip }


local MADE = { ["Fake Sneakers"] = "s", ["Lettuce Crate"] = "l" }
local own: { [string]: Tip } = {}

local buyers: { [string]: string } = {}
local function ReadBuyers()
	local ok, list = pcall(HttpService.JSONDecode, HttpService, ReplicatedStorage:GetAttribute("LootBuyers") or "{}")
	buyers = if ok then list else {}
end
ReadBuyers()
ReplicatedStorage:GetAttributeChangedSignal("LootBuyers"):Connect(ReadBuyers)

function ItemTips.Of(item: string): Tip?
	local tip = ItemTips.Items[item] or ItemTips.Buyers[buyers[item] or ""]
	if not tip or not MADE[item] then return tip end
	if not own[item] then
		own[item] = table.clone(tip)
		own[item].Id = MADE[item]
	end
	return own[item]
end


function ItemTips.For(tool: Tool): Tip?
	local id = tool:GetAttribute("SaveId")
	return ItemTips.Of(tool.Name) or (if type(id) == "string" then ItemTips.Of(id) else nil)
end

function ItemTips.Fill(text: string, item: string, click: string): string
	return (text:gsub("{(%a+)}", { Item = item, Click = click }):gsub("^%l", string.upper))
end


function ItemTips.Times(seen: string, tip: Tip): number
	local _, times = seen:gsub(tip.Id, "")
	return times
end

return ItemTips
