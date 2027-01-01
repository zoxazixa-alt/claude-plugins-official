--!strict
-- PartKit: small helpers for building rounded, colourful models out of Parts.

local PartKit = {}

local function base(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- A ball that can be stretched into an oval.
function PartKit.Oval(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = base(parent, name, size, cframe, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

function PartKit.Block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	return base(parent, name, size, cframe, color)
end

-- An upright cylinder: height runs along the CFrame's Y axis.
function PartKit.Cylinder(parent: Instance, name: string, diameter: number, height: number, cframe: CFrame, color: Color3): Part
	local part = base(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		cframe * CFrame.Angles(0, 0, math.rad(90)),
		color
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- Joins every part to the root so moving the root moves the whole model.
function PartKit.WeldToRoot(model: Model, root: BasePart)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= root then
			local weld = Instance.new("Weld")
			weld.Name = "RootWeld"
			weld.Part0 = root
			weld.Part1 = item
			weld.C0 = root.CFrame:ToObjectSpace(item.CFrame)
			weld.Parent = item
			item.Anchored = false
			item.Massless = true
		end
	end
	root.Anchored = true
end

-- Resizes a model and moves it so its Root lands on the given CFrame.
function PartKit.Place(model: Model, scale: number, cframe: CFrame)
	local origin = (model.PrimaryPart :: BasePart).CFrame
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local offset = origin:ToObjectSpace(item.CFrame)
			item.Size *= scale
			item.CFrame = cframe * (offset - offset.Position + offset.Position * scale)
		end
	end
end

return table.freeze(PartKit)
