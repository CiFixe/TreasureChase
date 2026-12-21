local VFX = {}
local NeededParams = {}
local VFXFolder = script.VFX
local SFXFolder = script.SFX
local MeshFolder = script.Mesh

function VFX.ParamsNeeded ()
	return NeededParams
end


function VFX.Play(Character)
	local Torso = Character:FindFirstChild("Torso")
	local ParticleClone = VFXFolder.Particle:Clone()
	ParticleClone.Parent = Torso
	for _, Particle in ParticleClone:GetChildren() do
		if Particle:IsA("ParticleEmitter") then
			Particle:Emit(Particle:GetAttribute("EmitCount"))
		end
	end
end

return VFX