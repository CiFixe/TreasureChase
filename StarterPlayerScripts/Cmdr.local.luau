local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Player = Players.LocalPlayer

local Config = require(ReplicatedStorage.Lists.Cmdr)

local Cmdr = require(ReplicatedStorage:WaitForChild("CmdrClient"))

local IsAdmin = table.find(Config.Admins, Player.UserId)

if IsAdmin then
	Cmdr:SetActivationKeys({ Enum.KeyCode.F2 })
end



