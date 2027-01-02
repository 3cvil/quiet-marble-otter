


local WORK, SELL, SELL_ALL = "Do you have any work for me?", "Sell this item", "Sell everything"

local PEOPLE = {
	["Scrap Dealer"] = {
		A = {
			Greeting = { "Scale's on. What have you got?", "Scrap copper goes on the scale." },
			Tip = { Button = WORK, Answer = { "Tall grey electrical boxes. There's scrap copper wire in them. Bring it, I weigh it, I pay." } },
			SellItem = { Button = SELL, Success = { "Weighs right. Here's your money.", "Good copper. Paid." }, Failure = { "Nothing on my scale. Come back with scrap copper wire." } },
			SellInventory = { Button = SELL_ALL, Success = { "That's a heavy load. We're square.", "All weighed, all paid." }, Failure = { "Scale says zero. Bring scrap copper wire." } },
		},
		B = {
			Greeting = { "Hey, come on in! Mind the sparks! You selling?", "There you are! Got any copper for me?" },
			Tip = { Button = WORK, Answer = { "See a tall grey electrical box? Pop it open! There's scrap copper wire in there and I'll buy all of it!" } },
			SellItem = { Button = SELL, Success = { "Pleasure doing business!", "Oh, that's a nice piece!" }, Failure = { "Aw, you came empty! Go find me some scrap copper wire!" } },
			SellInventory = { Button = SELL_ALL, Success = { "Thanks for that legally purchased scrap copper!", "Look at all that! You made my day!" },
				Failure = { "Not one piece of scrap copper on you? Go on, I'll be right here!" } },
		},
	},

	["Porch Pirate"] = {
		A = {
			Greeting = { "Good timing! Got a box for me? I pay same day.", "Hey, come here. What are we moving today?" },
			Tip = { Button = WORK, Answer = { `Find me cardboard boxes people "lost" off their porches. I buy fake sneakers and lettuce too.` } },
			SellItem = { Button = SELL, Success = { "Easy money. Five stars.", "Done. That one's already sold." }, Failure = { "No box, no payday. Hit some porches, then we talk." } },
			SellInventory = { Button = SELL_ALL, Success = { "Wow, that's a lotta stuff! I need a bigger van.", "Bulk order! Now we're a business!" },
				Failure = { "You've got zero in stock. Find me some packages to buy." } },
		},
		B = {
			Greeting = { "Keep your voice down. Are you selling?", "Set it down gently. What did you bring?" },
			Tip = { Button = WORK, Answer = { `Cardboard boxes, the kind people "lost". Fake sneakers and lettuce as well. Don't shake them.` } },
			SellItem = { Button = SELL, Success = { "Label's clean. I'll take it.", "Unopened. Good." }, Failure = { "That's not something I buy. Packages, fake sneakers or lettuce." } },
			SellInventory = { Button = SELL_ALL, Success = { "A whole street's worth. Good work.", "I'll go through the labels tonight. You're paid." },
				Failure = { "You've brought me nothing. Come back with packages." } },
		},
	},

	["Laundromat Owner"] = {
		A = {
			Greeting = { "Dirty money goes in a washer. Then pay it in at an ATM. I don't touch it.", "Money in the washer, then an ATM. I didn't see it." },
		},
		B = {
			Greeting = { "Dirty money? In a washer, honey. Then you take it to an ATM.", "Don't you overload my washers, honey. Clean money goes to an ATM." },
		},
		C = {
			Greeting = { "It's my uncle's place. Dirty money in a washer, clean money to an ATM.", "Yeah, the washers do cash. Then you pay it in at an ATM." },
		},
	},
}

local NPCChats = { People = PEOPLE }


function NPCChats.Of(name: string, npc: Instance?): any
	local people = (PEOPLE :: any)[name]
	return people and (people[npc and npc:GetAttribute("Who") or "A"] or people.A)
end

return NPCChats
