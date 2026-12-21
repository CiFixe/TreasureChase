local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Manager = require(ServerScriptService.Data.DataManager)

return function (Context, Player : Player, Duration : number, Reason : string)
	local Config: BanConfigType = {
		UserIds = { Player.UserId },
		Duration = Duration,
		DisplayReason = Reason,
		PrivateReason = "",
		ExcludeAltAccounts = false,
		ApplyToUniverse = true,
	}

	Players:BanAsync(Config)
	return Player.Name .." has benn baned"
end