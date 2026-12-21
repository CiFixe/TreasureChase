local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InfoHandler = require(ReplicatedStorage.Modules.InfoHandler)
local CmdrConfig = InfoHandler.Cmdr

return function (registry)
	registry:RegisterHook("BeforeRun", function(context)
		local UserId = context.Executor.UserId
		local IsAdmin = table.find(CmdrConfig.Admins, UserId)
		local IsAdminCommand = context.Group == "Admin"
		if IsAdminCommand and not IsAdmin then
			return "You don't have permission to run this command"
		end
	end)
end