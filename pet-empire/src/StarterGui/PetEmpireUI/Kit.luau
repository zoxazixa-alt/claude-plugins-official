--!strict
-- Kit: the colours, fonts and building blocks shared by every screen.

local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local Kit = {}

Kit.Ink = rgb(50, 40, 92) -- main text and outlines
Kit.InkSoft = rgb(104, 94, 146) -- secondary text
Kit.Paper = rgb(249, 246, 255) -- window background
Kit.Card = WHITE
Kit.Line = rgb(222, 214, 242)
Kit.Green = rgb(64, 190, 92)
Kit.Red = rgb(232, 78, 92)
Kit.Blue = rgb(52, 146, 240)
Kit.Purple = rgb(146, 92, 236)
Kit.Teal = rgb(20, 160, 170)
Kit.Orange = rgb(240, 122, 44)
Kit.Pink = rgb(232, 86, 140)
Kit.Gold = rgb(250, 172, 28)
Kit.Gem = rgb(40, 168, 220)
Kit.Disabled = rgb(172, 168, 190)
Kit.TitleFont = Enum.Font.FredokaOne
Kit.TextFont = Enum.Font.BuilderSansBold

type Props = { [string]: any }

-- Makes an instance: Kit.New("Frame", { Size = ... }, { child, child })
function Kit.New(className: string, props: Props, children: { Instance }?): any
	local item = Instance.new(className :: any) :: any
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	for key, value in props do
		if key ~= "Parent" then
			item[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = item
	end
	if props.Parent then
		item.Parent = props.Parent
	end
	return item
end

function Kit.Corner(radius: number): UICorner
	return Kit.New("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.Padding(amount: number): UIPadding
	local space = UDim.new(0, amount)
	return Kit.New("UIPadding", { PaddingTop = space, PaddingBottom = space, PaddingLeft = space, PaddingRight = space })
end

-- An outline around a frame.
function Kit.Outline(color: Color3, thickness: number): UIStroke
	return Kit.New("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- An outline around the letters of a label.
function Kit.TextOutline(color: Color3, thickness: number): UIStroke
	return Kit.New("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

function Kit.Label(props: Props): TextLabel
	local defaults: Props = {
		BackgroundTransparency = 1,
		Font = Kit.TextFont,
		TextSize = 20,
		TextColor3 = Kit.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for key, value in props do
		defaults[key] = value
	end
	return Kit.New("TextLabel", defaults)
end

-- Makes a label exactly wide enough for its text, plus some space on both sides.
function Kit.FitWidth(label: TextLabel, space: number)
	local bounds = TextService:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(2000, 200))
	label.Size = UDim2.new(0, math.ceil(bounds.X) + space * 2, label.Size.Y.Scale, label.Size.Y.Offset)
end

function Kit.Tween(item: Instance, seconds: number, goal: Props, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(item, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- Responsive sizing -------------------------------------------------------------

local screen: ScreenGui
local scaled: { UIScale } = {}
local layouts: { (width: number, height: number) -> () } = {}

function Kit.ScreenScale(): number
	local size = screen.AbsoluteSize
	return math.clamp(math.min(size.X / 1180, size.Y / 700), 0.7, 1.25)
end

-- Makes a piece of the interface shrink on phones and grow on large monitors.
function Kit.AutoScale(item: GuiObject): UIScale
	local scale = Kit.New("UIScale", { Name = "ScreenScale", Scale = Kit.ScreenScale(), Parent = item })
	table.insert(scaled, scale)
	return scale
end

-- Runs now and whenever the screen changes size. Receives the usable space, already
-- adjusted for the interface scale.
function Kit.OnResize(layout: (width: number, height: number) -> ())
	table.insert(layouts, layout)
	local scale = Kit.ScreenScale()
	layout(screen.AbsoluteSize.X / scale, screen.AbsoluteSize.Y / scale)
end

function Kit.Start(gui: ScreenGui)
	screen = gui
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local scale = Kit.ScreenScale()
		for _, item in scaled do
			item.Scale = scale
		end
		for _, layout in layouts do
			layout(screen.AbsoluteSize.X / scale, screen.AbsoluteSize.Y / scale)
		end
	end)
end

function Kit.Screen(): ScreenGui
	return screen
end

-- Buttons -----------------------------------------------------------------------

export type Button = {
	Instance: TextButton,
	Face: Frame,
	SetText: (text: string) -> (),
	SetColor: (color: Color3) -> (),
	SetEnabled: (enabled: boolean) -> (),
}

type ButtonOptions = {
	Name: string,
	Text: string,
	Color: Color3,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	TextSize: number?,
	LayoutOrder: number?,
	Parent: Instance?,
	OnClick: () -> (),
}

-- A chunky button that sinks when pressed.
function Kit.Button(options: ButtonOptions): Button
	local label = Kit.Label({
		Name = "Label",
		Size = UDim2.new(1, -12, 1, 0),
		Position = UDim2.fromOffset(6, 0),
		Font = Kit.TitleFont,
		Text = options.Text,
		TextSize = options.TextSize or 22,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local labelOutline = Kit.TextOutline(options.Color:Lerp(Color3.new(), 0.5), 1.5)
	labelOutline.Parent = label
	local face = Kit.New("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -5),
		BackgroundColor3 = options.Color,
	}, { Kit.Corner(12), label })
	local shade = Kit.New("Frame", {
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = options.Color:Lerp(Color3.new(), 0.34),
	}, { Kit.Corner(12) })
	local button = Kit.New("TextButton", {
		Name = options.Name,
		Size = options.Size,
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.AnchorPoint or Vector2.zero,
		LayoutOrder = options.LayoutOrder or 0,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = options.Parent,
	}, { shade, face })

	local color, enabled = options.Color, true
	local function paint()
		local shown = if enabled then color else Kit.Disabled
		face.BackgroundColor3 = shown
		shade.BackgroundColor3 = shown:Lerp(Color3.new(), 0.34)
		labelOutline.Color = shown:Lerp(Color3.new(), 0.5)
	end
	local function raise()
		Kit.Tween(face, 0.1, { Position = UDim2.fromOffset(0, 0) })
	end

	button.MouseEnter:Connect(function()
		if enabled then
			Kit.Tween(face, 0.1, { BackgroundColor3 = color:Lerp(WHITE, 0.14) })
		end
	end)
	button.MouseLeave:Connect(function()
		raise()
		paint()
	end)
	button.MouseButton1Down:Connect(function()
		Kit.Tween(face, 0.05, { Position = UDim2.fromOffset(0, 4) })
	end)
	button.MouseButton1Up:Connect(raise)
	button.Activated:Connect(function()
		raise()
		options.OnClick() -- disabled-looking buttons still explain why they can't be used
	end)

	return {
		Instance = button,
		Face = face,
		SetText = function(text)
			label.Text = text
		end,
		SetColor = function(newColor)
			color = newColor
			paint()
		end,
		SetEnabled = function(isEnabled)
			enabled = isEnabled
			paint()
		end,
	}
end

-- A scrolling column. Set CanvasSize to the height of everything inside it.
function Kit.List(parent: Instance, gap: number): ScrollingFrame
	return Kit.New("ScrollingFrame", {
		Name = "List",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Kit.InkSoft,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent,
	}, {
		Kit.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap) }),
		Kit.Padding(4),
	})
end

-- 3D pictures ------------------------------------------------------------------

-- Shows a model inside the interface. distance is how far away the camera sits.
function Kit.Picture(model: Model, distance: number, props: Props): ViewportFrame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- Aim at the middle of the model, so long ears and horns are never cut off.
	local lowest, highest = math.huge, -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			lowest = math.min(lowest, part.Position.Y - part.Size.Y / 2)
			highest = math.max(highest, part.Position.Y + part.Size.Y / 2)
		end
	end
	local middle = Vector3.new(0, if highest > lowest then (lowest + highest) / 2 else 0, 0)
	local direction = Vector3.new(0.42, 0.26, -1).Unit
	camera.CFrame = CFrame.lookAt(middle + direction * distance, middle)
	local defaults: Props = {
		BackgroundTransparency = 1,
		Ambient = rgb(190, 188, 210),
		LightColor = rgb(255, 250, 236),
		LightDirection = Vector3.new(-0.5, -1, 0.7),
		CurrentCamera = camera,
	}
	for key, value in props do
		defaults[key] = value
	end
	local picture = Kit.New("ViewportFrame", defaults)
	camera.Parent = picture
	model.Parent = picture
	return picture
end

-- Messages ---------------------------------------------------------------------

local toastList: Frame

-- A short message near the bottom of the screen.
function Kit.Toast(text: string, color: Color3?)
	if not toastList then
		toastList = Kit.New("Frame", {
			Name = "Messages",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -24),
			Size = UDim2.fromOffset(480, 200),
			BackgroundTransparency = 1,
			ZIndex = 50,
			Parent = screen,
		}, {
			Kit.New("UIListLayout", {
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 8),
			}),
		})
		Kit.AutoScale(toastList)
	end
	for _, old in toastList:GetChildren() do
		if old:IsA("TextLabel") and old.Text == text then
			old:Destroy() -- don't stack the same message
		end
	end
	local toast = Kit.Label({
		Name = "Message",
		Size = UDim2.fromOffset(0, 46),
		BackgroundTransparency = 0,
		BackgroundColor3 = color or Kit.Ink,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Text = text,
	})
	Kit.Corner(23).Parent = toast
	Kit.FitWidth(toast, 22)
	toast.Parent = toastList
	task.delay(2.6, function()
		Kit.Tween(toast, 0.25, { BackgroundTransparency = 1, TextTransparency = 1 })
		task.wait(0.25)
		toast:Destroy()
	end)
end

return Kit
