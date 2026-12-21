-- Create a ModuleScript named after the Tool and return Play(displayModel, context).
local Debris = game:GetService("Debris")

local KnifeOpening = {}

function KnifeOpening.Play(displayModel, context)
	local root = displayModel.PrimaryPart
	if not root then
		warn("[KnifeOpening] Reward display has no PrimaryPart")
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "OpeningParticles"
	attachment.Parent = root

	local particles = Instance.new("ParticleEmitter")
	particles.Name = "KnifeRevealSparkles"
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Color = ColorSequence.new(context.RarityColor)
	particles.LightEmission = 0.8
	particles.Rate = 0
	particles.Lifetime = NumberRange.new(0.7, 1.4)
	particles.Speed = NumberRange.new(1.5, 3.5)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Rotation = NumberRange.new(0, 360)
	particles.RotSpeed = NumberRange.new(-100, 100)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Parent = attachment
	particles:Emit(28)

	Debris:AddItem(attachment, 3)
end

return KnifeOpening