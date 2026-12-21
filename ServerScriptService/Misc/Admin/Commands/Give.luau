return{
	Name = "give",
	Description = "Gives items to the player.",
	Group = "Admin",

	Args = {
		{
			Type = "player",
			Name = "Player",
			Description = "The player you want to give.",
		},
		{
			Type = "item",
			Name = "Item",
			Description = "The item you want to give.",
		},
		{
			Type = "number",
			Name = "Ammount",
			Description = "The ammount of the given item.",
			Default = 1;
		},
	},
}