--// Roblox Services

--// Module Requirements

--// Primary Variables

--// Secondary Variables

--// Remotes

--// Setting Variables

--// Table Variables
local DammageModule = {}

--// -------------------------------------------------------

--// Local Functions

local function CheckifHumanoid(Character)
	if Character then
		local Humanoid = Character:FindFirstChildOfClass("Humanoid")
		if Humanoid then
			return Humanoid
		end
	end
end

local function ChangeCharacterHealth(Character, Number)
	if Number >= 0 then --Heal
		
	else -- Dammage
		local Humanoid : Humanoid = CheckifHumanoid(Character)
		if Humanoid then
			Humanoid:TakeDamage(math.abs(Number))-- Besoin ajout du clamp
		end
end

--// Global Functions


function DammageModule.Dammage(Character : Model, Infos)
	
	
	
end

function DammageModule.ForceDammage()

end

function DammageModule.Heal()
	
end



--// Global Connections

--// -------------------------------------------------------

--// Connection Functions


return DammageModule