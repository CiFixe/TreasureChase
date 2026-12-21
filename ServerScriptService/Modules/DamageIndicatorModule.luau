local dmg = {}

function dmg.show(char, dmg)
	
	local highlightInstance = Instance.new("Highlight", char)
	highlightInstance.FillTransparency = 1
	highlightInstance.OutlineTransparency = 1
	highlightInstance.OutlineColor = Color3.new(0.666667, 0, 0)
	game:GetService("TweenService"):Create(highlightInstance, TweenInfo.new(.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, true), {OutlineTransparency = 0, FillTransparency = .5}):Play()
	game.Debris:AddItem(highlightInstance, .5)
	
	local indicator = script.Dmg:Clone()
	indicator.Parent = char.HumanoidRootPart
	indicator.Indicator.Text = "-"..tostring(dmg)
	indicator.Size = UDim2.new(0, 0, 0, 0)
	indicator.StudsOffsetWorldSpace = Vector3.new(math.random(-15, 15) / 10, math.random(-15, 15) / 10, math.random(-15, 15) / 10)
	
	local tween = game:GetService("TweenService"):Create(indicator, TweenInfo.new(.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, 0, true), {Size = UDim2.new(2, 0, 2, 0)})
	tween:Play()
	
	tween.Completed:Connect(function()
		indicator:Destroy()
	end)
end


return dmg