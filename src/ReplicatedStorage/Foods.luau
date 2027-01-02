



local Foods = {}

Foods.STOMACH_MAX = 100
Foods.EMPTY_EVERY = 30

Foods.List = {
	{ Name = "Chips", Price = 5, Fill = 15, Heal = 8, Health = 0 },
	{ Name = "Soda", Price = 4, Fill = 10, Heal = 6, Health = 0, Drink = true },
	{ Name = "Hot dog", Price = 9, Fill = 25, Heal = 15, Health = 0 },
	{ Name = "Burger", Price = 12, Fill = 35, Heal = 22, Health = 0 },
	{ Name = "Pizza", Price = 10, Fill = 30, Heal = 18, Health = 0 },
	{ Name = "Bloxy Cola", Price = 6, Fill = 10, Heal = 8, Health = 0, Drink = true },
	{ Name = "Apple", Price = 15, Fill = 10, Heal = 10, Health = 15 },
	{ Name = "Banana", Price = 15, Fill = 12, Heal = 10, Health = 15 },
	{ Name = "Smoothie", Price = 30, Fill = 20, Heal = 15, Health = 35, Drink = true },
	{ Name = "Salad", Price = 40, Fill = 30, Heal = 20, Health = 55 },
}

function Foods.Get(name: string)
	for _, food in Foods.List do
		if food.Name == name then return food end
	end
	return nil
end

return Foods
