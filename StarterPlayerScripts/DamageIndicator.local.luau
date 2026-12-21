local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)

for _, object in ipairs(workspace:GetDescendants()) do
	if object:IsA("Model") then
		local humanoid = object:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local currentHealth = humanoid.Health
			humanoid.HealthChanged:Connect(function(health)
				local damage = currentHealth - health
				currentHealth = health
				if damage <= 0 or health <= 0 then
					return
				end

				local root = object:FindFirstChild("HumanoidRootPart")
				if not root or not root:IsA("BasePart") then
					return
				end

				local damageLabel = script.DamageLabel:Clone()
				Debris:AddItem(damageLabel, 0.5)
				damageLabel.BillboardGui.TheShadow.Text = tostring(math.floor(damage))
				damageLabel.BillboardGui.Shadow.Text = damageLabel.BillboardGui.TheShadow.Text
				TweenService:Create(damageLabel.BillboardGui.TheShadow, tweenInfo, {TextColor3 = Color3.new(1, 1, 1)}):Play()
				damageLabel.Position = root.Position
				damageLabel.Parent = workspace
				damageLabel.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), math.random(20, 25), math.random(-20, 20))
			end)
		end
	end
end