return{
	Name = "removeitem",
	Description = "Remove items to the player.",
	Group = "Admin",

	Args = {
		{
			Type = "player",
			Name = "Player",
			Description = "The player you want to remove the item.",
		},
		{
			Type = "item",
			Name = "Item",
			Description = "The item you want to remove.",
		},
		{
			Type = "number",
			Name = "Ammount",
			Description = "The ammount of the item you want to remove.",
			Default = 1;
		},
	},
}