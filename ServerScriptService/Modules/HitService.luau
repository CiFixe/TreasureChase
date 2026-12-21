local module = {}

local DamageTracker = {}

-- Services
local debris = game:GetService("Debris")
local RS = game:GetService('ReplicatedStorage')
local ss = game:GetService("ServerStorage")
local remotes = RS:WaitForChild('Events')
local Players = game:GetService("Players")

local CollectionService = game:GetService("CollectionService")
local TS = game:GetService("TweenService")


-- Modules
local modules = ss:WaitForChild("Modules")
local stunHandler = require(modules:WaitForChild("StunHandlerV2"))
local DropModule = require(game.ServerScriptService.Misc.Main.Drop)
local XpRewardList = require(game.ServerStorage.Modules.List.XpRewardList)
local GeneralModule = require(game.ServerStorage.Modules.General.GeneralModule)
local ClientService = require(game.ReplicatedStorage.Modules.ClientService)
local Hits = {}
local Info = {}

local AfficheEvent = game.ReplicatedStorage.Events.RemoteEvents.AfficheEvent

local MinDamageFactor = 0.1 
local MaxDamageFactor = 1  

-- Settings

local function ReducDamage(Damage, Durabilite, MaxDurabilite)
	

	local ratio = math.clamp(Durabilite / MaxDurabilite, 0, 1)

	local damageFactor = MaxDamageFactor - (ratio * (MaxDamageFactor - MinDamageFactor))

	local damageRecu = Damage * damageFactor

	return damageRecu
end

function module.Hit(enemyHumanoid,damage,stunDuration,knockback,ragdoll,ragdollDuration,ElementalEffect, char)
	local enemyHumRp = enemyHumanoid.Parent.HumanoidRootPart
	local Enemy : Instance = enemyHumanoid.Parent
	
	if not Info[Enemy] then
		Info[Enemy] = enemyHumanoid.MaxHealth
	end
	
	if damage then
		local damageReduct = 1 -- (Defence/100)
		
		if not Enemy:GetAttribute("Blocking") then
			local Reduct = ReducDamage(damage, Enemy:GetAttribute("Dura") or 0, Enemy:GetAttribute("MaxDura") or 100)
			enemyHumanoid:TakeDamage(Reduct)
			
			local DamageTake = Info[Enemy] - enemyHumanoid.Health
			Info[Enemy] = enemyHumanoid.Health
			-----
			AfficheEvent:FireAllClients("Damage", DamageTake, Enemy)
--			print("Damge Take : "..tostring(DamageTake))
			enemyHumRp.Anchored = false
		else
			Enemy:SetAttribute("Posture", Enemy:GetAttribute("Posture") + (damage / damageReduct) )
		end

	end

	if ragdoll then
		task.spawn(function()
			enemyHumanoid.Parent:SetAttribute('IsRagdoll', false)
			enemyHumanoid.Parent:SetAttribute('IsRagdoll', true)
			
			task.wait(ragdollDuration)
			
			enemyHumanoid.Parent:SetAttribute('IsRagdoll', false)
			enemyHumanoid.Parent:SetAttribute('iFrames', true)
			
			if enemyHumanoid.Health > 0 then
				RS.Events.VFXHandler:FireAllClients(enemyHumRp, 'iFrames', enemyHumRp, .4)
				task.delay(.4, function() enemyHumanoid.Parent:SetAttribute('iFrames', false) end)
			end
		end)
	end


	if stunDuration then
		--enemyHumanoid.WalkSpeed = walkspeedDefault
		--enemyHumanoid.JumpPower = jumpheightDefault
		stunHandler.Stun(enemyHumanoid,stunDuration)
	end

	if knockback then
		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(math.huge,0,math.huge)
		bv.P = 50000
		bv.Velocity = knockback
		bv.Parent = enemyHumRp

		debris:AddItem(bv,0.2)
	end
	
	if ElementalEffect then
		task.spawn(function()
			if enemyHumanoid.Parent:GetAttribute('Burning') then return end
			enemyHumanoid.Parent:SetAttribute('Burning', true)

			local burnDuration = math.random(2, 5)
			local startTime = tick() 
			local dmg = math.random(1, 2)

			repeat 
				enemyHumanoid:TakeDamage(dmg)
				--vfxEvent:FireAllClients("Burning", enemyHumRp) 
				--vfxEvent:FireAllClients("HighlightGrey", enemyHumanoid.Parent, 2)
				task.wait(2)
			until (tick() - startTime) >= burnDuration or not enemyHumanoid.Parent:GetAttribute('Burning')

			if enemyHumanoid.Parent then
				enemyHumanoid.Parent:SetAttribute('Burning', false)
			end
		end)
	end

	enemyHumanoid.Parent:SetAttribute('isBlocking', false)
	enemyHumanoid.Parent:SetAttribute('Attacking', false)
	enemyHumanoid.Parent:SetAttribute('Swing', false)
	enemyHumanoid.Parent:SetAttribute('Parrying', false)

end

function module:Other(model : Model, tool, damage, Halltag, player, Table)
	local random = Random.new()
	
	local LuckBuff = Table.LuckBuff

	local function AsGoodTag(name)
		for _, tag in pairs(Halltag) do
			if tag == model:GetAttribute("Type") then
				return true
			end 
	
		end
		
		return false
	end

	if AsGoodTag(model:GetAttribute("Type")) then
		GeneralModule:SetEffect(model, .3)
		if model:GetAttribute("IsDead") then return end
		if model:GetAttribute("Health") then
			if not Hits[model] then
				Hits[model] = true
				ClientService:ExploseEffect(model)
				local Health = model:GetAttribute("Health")
				local Duration = model:GetAttribute("Duration")
				local LevelRequire = model:GetAttribute("LevelRequire")
				
				GeneralModule:OtherEffect(model)

				if tool:GetAttribute("Level") >= LevelRequire  then

					if Health > 0 then
						model:SetAttribute("Health", Health - damage)
						
						DropModule:Collect(model, LuckBuff)
						
						tool:SetAttribute("Dura", tool:GetAttribute("Dura") - Duration)
					end

					task.delay(.25, function()

						if model:GetAttribute("IsDead") then
							if player then
								if not Hits[model.PrimaryPart] then

									Hits[model.PrimaryPart] = true
									local ExpReward = XpRewardList[model.Name] or 10
									AfficheEvent:FireClient(player, "ObjectMultiplicated", "Xp", ExpReward)
								end
							end
						end
					end)

				else
					for _, player in pairs(game.Players:GetPlayers()) do
						AfficheEvent:FireClient(player, "displaying", "Ton object est trop faible pour casser ["..model.Name.."] !!!", Color3.new(1, 0.25098, 0.25098))
					end
				end
				task.delay(.15, function()
					Hits[model] = false
				end)
			end
		end
	end
end

return module
