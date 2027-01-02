


return {
	Skydive = {
		Level = 3, Unlock = "skydiving", Price = 140,
		Height = 1150,
		Away = 300,
		RingRadius = 16, RingCash = 30, RingXP = 2,

		Landing = {
			{ Within = 8, Cash = 440, XP = 25, Name = "Bullseye" },
			{ Within = 20, Cash = 240, XP = 12, Name = "On target" },
			{ Within = 45, Cash = 150, XP = 5, Name = "Close" },
		},
		LandedXP = 5,




		Chutes = {
			{ Key = "Red", Name = "Red and white", Price = 0, Level = 1, Colours = { Color3.fromRGB(196, 44, 44), Color3.fromRGB(240, 240, 240) } },
			{ Key = "Blue", Name = "Blue and yellow", Price = 250, Level = 3, Colours = { Color3.fromRGB(34, 80, 170), Color3.fromRGB(242, 190, 50) } },
			{ Key = "Black", Name = "Black and orange", Price = 250, Level = 3, Colours = { Color3.fromRGB(30, 30, 34), Color3.fromRGB(226, 110, 40) } },
			{ Key = "Green", Name = "Green and white", Price = 250, Level = 3, Colours = { Color3.fromRGB(40, 130, 80), Color3.fromRGB(240, 240, 240) } },
			{ Key = "Sunset", Name = "Sunset", Price = 1000, Level = 3, Colours = { Color3.fromRGB(255, 200, 80), Color3.fromRGB(250, 140, 60), Color3.fromRGB(230, 80, 100), Color3.fromRGB(150, 60, 140), Color3.fromRGB(80, 45, 120) } },
			{ Key = "Camo", Name = "Woodland", Price = 3000, Level = 5, Colours = { Color3.fromRGB(78, 86, 52), Color3.fromRGB(104, 84, 58), Color3.fromRGB(44, 52, 38), Color3.fromRGB(120, 116, 82) } },
			{ Key = "Rainbow", Name = "Rainbow", Price = 10000, Level = 8, Colours = { Color3.fromRGB(90, 200, 90), Color3.fromRGB(250, 210, 60), Color3.fromRGB(245, 130, 45), Color3.fromRGB(225, 55, 55), Color3.fromRGB(150, 60, 190) } },
			{ Key = "Glow", Name = "Night glow", Price = 35000, Level = 12, Material = "Neon", Colours = { Color3.fromRGB(60, 220, 255), Color3.fromRGB(24, 24, 30), Color3.fromRGB(255, 70, 190), Color3.fromRGB(24, 24, 30) } },
			{ Key = "Gold", Name = "Solid gold", Price = 150000, Level = 18, Material = "Neon", Colours = { Color3.fromRGB(190, 124, 32), Color3.fromRGB(172, 106, 22) },
				Swatch = { Color3.fromRGB(240, 190, 70), Color3.fromRGB(200, 145, 40) } },
		},
		Targets = {
			{ Name = "the park", At = Vector3.new(-1480, 231, 340) },
			{ Name = "the beach", At = Vector3.new(-1470, 232.4, -135) },
			{ Name = "the empty lot", At = Vector3.new(-1335, 231.6, -70) },
		},
	},


	Stunts = {
		Level = 4, Unlock = "BMX stunt sessions", Price = 50, Seconds = 60,
		At = Vector3.new(-1572, 232, 440), Radius = 75,
		Board = CFrame.new(-1592, 231.7, 419.5) * CFrame.Angles(0, math.pi, 0),
		Gold = { Score = 3000, Cash = 375, XP = 28 }, Silver = { Score = 1800, Cash = 250, XP = 18 }, Bronze = { Score = 800, Cash = 125, XP = 10 },
	},




	CarMeet = {
		Level = 8, Unlock = "car meets", Price = 100, Opens = 19, Judged = 4,
		Theme = 45, Extras = 20, Revs = 15, Vote = 10, MostVotes = 2, VoteXP = 5,
		Gold = { Score = 75, Cash = 1000, XP = 60 }, Silver = { Score = 55, Cash = 600, XP = 40 }, Bronze = { Score = 35, Cash = 300, XP = 20 },
		BestInShow = 300,
		Themes = {
			{ Name = "Slammed", Hint = "Height + exhaust", Wants = { Height = { "Lowered", "Slammed" }, Exhaust = true } },
			{ Name = "Glow", Hint = "Underglow + headlights + tint", Wants = { Underglow = true, Headlights = true, Tint = true } },
			{ Name = "Clean", Hint = "Paint + finish + rims", Wants = { Paint = true, Finish = true, Rims = true } },
			{ Name = "Street", Hint = "Spoiler + engine + tyres", Wants = { Spoiler = { "Ducktail", "Street", "GT" }, Engine = true, Tyres = true } },
		},
	},



	Club = {
		Level = 9, Unlock = "the Night Shift club", Price = 80, BandMinutes = 24,

		Music = { Id = 9042020196, Bpm = 130, First = 0.327, Beats = 320 },
		SetBeats = 84, NightPay = 1.5, CrowdPay = 0.1,
		Gold = { Score = 88, Cash = 310, XP = 35 }, Silver = { Score = 70, Cash = 190, XP = 25 }, Bronze = { Score = 45, Cash = 90, XP = 10 },
		ShoutOut = 500, ShoutOutSeconds = 15,
		Decks = 1500, DeckSeconds = 60, Looks = 4,
	},


	JetSki = { Level = 6, Unlock = "jet ski hire", Price = 120, Minutes = 5, Buy = 18000 },
	Speedboat = { Level = 10, Unlock = "speedboat hire", Price = 300, Minutes = 8, Buy = 60000 },


	PackageRun = {
		Level = 10, Unlock = "package runs at sea", Price = 0, Base = 915, PerStud = 0.47, XP = 38,
		Seconds = 480,
		Reach = 26, HandOver = 10,



		Spots = {
			{ -526, 232.2, -641, "Okafor St", -525.4, -631.6, -18 }, { -894, 231.5, -521, "Ravel St", -881.7, -519.5, 90 }, { -1137, 231.5, -781, "Brandt Av", -1126, -782.3, 96 },
			{ -1286, 231.5, -301, "Calder Av", -1286, -293.7, 0 }, { -510, 232.2, -382, "Pruitt Av", -507.5, -367.4, 38 }, { -663, 232.2, -292, "Dunmore Av", -666.2, -306.7, -142 },
			{ -871, 231.5, -75, "Pruitt Av", -865.5, -68.3, 12 }, { -525, 232.2, -35, "Hollis Av", -521.2, -26.8, 7 }, { -1357, 231.5, -97, "Wexford Av", -1355.1, -92.2, 90 },
			{ -958, 231.5, 71, "Tierney St", -948.7, 68, 180 }, { -1278, 231.5, 179, "Fenwick Rd", -1271.1, 180.7, 92 }, { -1314, 231.5, 468, "Tamsin Ct", -1313.7, 479.3, 0 },
			{ -1001, 231.5, 537, "Marlowe St", -1006.7, 540.3, 0 }, { -651, 231.5, 520, "Ashby Rd", -644.6, 519.6, 95 }, { -527, 231.5, 602, "Greer St", -527.3, 598.8, -178 },
			{ -333, 232.2, 670, "Greer St", -323.3, 676.1, 50 }, { -483, 231.5, 811, "Ashby Rd", -484.4, 817.9, -12 }, { -1059, 231.6, 982, "Tamsin Ct", -1069, 975.3, 180 },
			{ -1301, 232.2, 877, "Vance Pl", -1288.2, 878.9, 85 }, { -907, 231.5, 1125, "Brandt Av", -910.1, 1124.3, -99 },
		},
	},


	Harbour = {
		Level = 7, Unlock = "the Harbour Run", Race = "Harbour Run", Craft = "JetSki", Price = 100, Laps = 1,
		Gold = { Time = 43, Cash = 600, XP = 26 }, Silver = { Time = 53, Cash = 400, XP = 18 }, Bronze = { Time = 70, Cash = 240, XP = 10 },
		Points = { { -1860, -40 }, { -1890, -300 }, { -1970, -500 }, { -2150, -540 }, { -2280, -300 }, { -2330, 0 }, { -2250, 310 }, { -2060, 400 }, { -1960, 180 } },
	},






	Block = {
		Level = 5, Unlock = "street races", Race = "The Block", Price = 100, Laps = 2,
		Gold = { Time = 37, Crashes = 1, Cash = 500, XP = 22 }, Silver = { Time = 48, Cash = 350, XP = 16 }, Bronze = { Time = 80, Cash = 200, XP = 9 },
		Points = { { -1060, -20 }, { -935, -20 }, { -885, 20 }, { -893, 190 }, { -900, 338 }, { -1060, 350 }, { -1185, 328 }, { -1194, 150 }, { -1198, -15 } },
	},
	Avenue = {
		Level = 12, Unlock = "the Avenue race", Race = "Avenue Loop", Price = 250, Laps = 1,
		Gold = { Time = 43, Crashes = 1, Cash = 1000, XP = 28 }, Silver = { Time = 56, Cash = 700, XP = 20 }, Bronze = { Time = 75, Cash = 400, XP = 12 },
		Points = { { -1400, -150 }, { -1399, -400 }, { -1388, -688 }, { -1180, -700 }, { -980, -720 }, { -700, -718 }, { -482, -648 }, { -442, -452 },
			{ -700, -250 }, { -948, -150 }, { -932, -22 }, { -1180, -20 }, { -1398, -10 } },
	},
	Cross = {
		Level = 22, Unlock = "the Cross Town race", Race = "Cross Town", Price = 500, Laps = 1,
		Gold = { Time = 67, Crashes = 1, Cash = 1800, XP = 44 }, Silver = { Time = 88, Cash = 1200, XP = 32 }, Bronze = { Time = 115, Cash = 700, XP = 18 },
		Points = { { -943, 760 }, { -960, 878 }, { -1180, 850 }, { -1388, 830 }, { -1393, 600 }, { -1393, 384 }, { -1330, 300 }, { -1322, 182 }, { -1400, 98 },
			{ -1400, -200 }, { -1398, -450 }, { -1388, -688 }, { -1180, -700 }, { -980, -720 }, { -700, -718 }, { -482, -648 }, { -442, -452 },
			{ -700, -250 }, { -948, -150 }, { -930, -20 }, { -885, 20 }, { -900, 380 }, { -928, 640 } },
	},
}
