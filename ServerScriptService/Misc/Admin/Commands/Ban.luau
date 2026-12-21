return{
	Name = "ban",
	Description = "Ban a player.",
	Group = "Admin",
	
	Args = {
		{
			Type = "player",
			Name = "Player",
			Description = "The player you want to ban.",
		},
		{
			Type = "number",
			Name = "Duration",
			Description = "The duration of the ban (put -1 for a permanent ban).",
		},
		{
			Type = "string",
			Name = "Reason",
			Description = "Reason for ban (Roblox requires a reason to be given).",
		},
	},
}