
local BezierCurve = {}

local Part0 = workspace.Part0;--<Start point
local Part1 = workspace.Part1;--<'Curve' Point
local Part2 = workspace.Part2;--<End Point
local inter_PART = Instance.new("Part", workspace);--<Part To Move
--Now to call the bezier function, we can just wrap it in a for loop
for t = 0,1,0.01 do
	local TargetPosition = QuadraticBezier(t , Part0.Position, Part1.Position, Part2.Position);
	inter_PART.Position = TargetPosition;
end;




return BezierCurve
