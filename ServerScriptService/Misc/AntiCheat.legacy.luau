--// Roblox Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
--// Module Requirements

--// Primary Variables
local EventFolder = ReplicatedStorage.Events

--// Secondary Variables

--// Remotes
local BehaviourReport = EventFolder.BindableEvent.BehaviourReport

--// Setting Variables

--// Table Variables

--// -------------------------------------------------------

--// Local Functions

local function Ban(Player, Time, Reason)
	Players:BanAsync()
end

--// Connection Functions

BehaviourReport.Event:Connect(function(Player, Params)
	--Reason is a table

	-- Biggest Weight = Biggest sanction
	-- 1 = No sanction
	-- 2 = Warn
	-- 3 = Kick
	-- 4 = Ban
	-- 5 = Ban def

	print(Player, Params, Weight)
end)
