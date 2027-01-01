--!strict
-- DisplayProps: gently bobs and turns the big eggs and the upgrade arrow.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

type Prop = { Model: Model, Rest: CFrame, Phase: number, Turns: boolean }

local VIEW_DISTANCE = 180

local DisplayProps = {}

function DisplayProps.Start()
	local props: { Prop } = {}
	local map = Workspace:WaitForChild("Map")
	for _, item in map:GetDescendants() do
		if item:IsA("Model") and (item.Name == "DisplayEgg" or item.Name == "DisplayArrow") then
			table.insert(props, { Model = item, Rest = item:GetPivot(), Phase = #props * 1.3, Turns = item.Name == "DisplayEgg" })
		end
	end

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		for _, prop in props do
			if (prop.Rest.Position - eye).Magnitude < VIEW_DISTANCE then
				local beat = now + prop.Phase
				local turn = if prop.Turns then beat * 0.6 else 0
				prop.Model:PivotTo(prop.Rest * CFrame.new(0, math.sin(beat * 1.8) * 0.4, 0) * CFrame.Angles(0, turn, math.sin(beat * 1.4) * 0.05))
			end
		end
	end)
end

return DisplayProps
