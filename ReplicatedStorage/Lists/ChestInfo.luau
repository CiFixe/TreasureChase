return {
	SpawnIntervalSeconds = 5,
	SpawnPointName = "SpawnChest",
	ActiveFolderName = "Chests",
	FightZone = "FightZone",
	CarrySpeed = 16,
	PickupDistance = 13,
	OpenDistance = 13,
	PromptHoldDuration = 0.5,
	PromptDistance = 10,
	CountdownUpdateSeconds = 1,
	CarryOffset = Vector3.new(0, 0.5, -2.5),
	StatusOffset = Vector3.new(0, 2.8, 0),
	StatusMaxDistance = 80,
	OpenAnimationSeconds = 0.8,
	ChestOpenAnimationName = "ChestOpen",
	RevealDurationSeconds = 5,

	RarityColors = {
		Common = Color3.fromRGB(205, 205, 205),
		Uncommon = Color3.fromRGB(85, 220, 110),
		Rare = Color3.fromRGB(80, 165, 255),
		Epic = Color3.fromRGB(190, 100, 255),
		Legendary = Color3.fromRGB(255, 190, 55),
	},

	-- Add each model once in BuildSystem.Templates; set ChestOnly and ChestType attributes.
	-- ModelName and BuildItemId should match that model's name.
	ChestTypes = {
		Wooden = {
			ModelName = "Chest",
			BuildItemId = "Chest",
			DisplayName = "Coffre en bois",
			SpawnWeight = 100,
			UnlockTime = {
				Days = 0,
				Hours = 0,
				Minutes = 1,
				Seconds = 40,
			},
			Rewards = {
				{Kind = "Tool", Name = "Knife", DisplayName = "Poignard", Rarity = "Rare", Weight = 100},
			},
		},
		Iron = {
			ModelName = "Chest",
			BuildItemId = "Chest",
			DisplayName = "Coffre en bois",
			SpawnWeight = 50,
			UnlockTime = {
				Days = 0,
				Hours = 0,
				Minutes = 1,
				Seconds = 40,
			},
			Rewards = {
				{Kind = "Tool", Name = "Knife", DisplayName = "Poignard", Rarity = "Rare", Weight = 100},
			},
		},
	},
}
