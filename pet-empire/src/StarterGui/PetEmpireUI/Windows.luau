--!strict
-- Windows: the pop-up window frame used by every panel. Only one is open at a time.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local ClientState = require(PetEmpire.Shared.ClientState)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local Kit = require(script.Parent.Kit)

export type Window = {
	Content: Frame,
	OnOpen: (detail: any) -> (),
	OnLayout: (width: number, height: number) -> (),
}

type Entry = { Window: Window, Frame: Frame, CloseButton: TextButton }

local MAX_WIDTH, MAX_HEIGHT = 800, 560
local MAX_HEIGHT_UPRIGHT = 780 -- phones held upright have room for a taller window
local HEADER = 62

local Windows = {}

local entries: { [string]: Entry } = {}
local openName: string? = nil
local backdrop: TextButton

local function balance(parent: Instance, currency: string, color: Color3, order: number)
	local label = Kit.Label({
		Name = currency,
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 34),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		TextColor3 = color:Lerp(Color3.new(), 0.38),
		TextSize = 19,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = parent,
	})
	Kit.Corner(17).Parent = label
	local word = string.lower(currency)
	ClientState.Observe(function(profile)
		label.Text = `{NumberFormat.Short((profile :: any)[currency])} {word}`
		Kit.FitWidth(label, 13)
	end)
end

-- Roblox's player list sits in the top-right corner and would cover the close button.
local function showPlayerList(visible: boolean)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, visible)
end

function Windows.Close()
	local entry = if openName then entries[openName] else nil
	openName = nil
	backdrop.Visible = false
	showPlayerList(true)
	if entry then
		entry.Frame.Visible = false
	end
	GuiService.SelectedObject = nil
end

function Windows.Open(name: string, detail: any)
	local entry = assert(entries[name], "Unknown window " .. name)
	if openName == name and detail == nil then
		Windows.Close()
		return
	end
	if openName and openName ~= name then
		Windows.Close()
	end
	openName = name
	entry.Window.OnOpen(detail)
	backdrop.Visible = true
	showPlayerList(false)
	entry.Frame.Visible = true
	entry.Frame.Position = UDim2.new(0.5, 0, 0.5, 26)
	Kit.Tween(entry.Frame, 0.22, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then
		GuiService.SelectedObject = entry.CloseButton
	end
end

function Windows.IsOpen(name: string): boolean
	return openName == name
end

function Windows.Create(name: string, title: string, color: Color3): Window
	local content = Kit.New("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, HEADER + 12),
		Size = UDim2.new(1, -28, 1, -HEADER - 26),
	})
	local close = Kit.Button({
		Name = "Close",
		Text = "X",
		Color = Kit.Red,
		Size = UDim2.fromOffset(48, 46),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		TextSize = 24,
		OnClick = Windows.Close,
	})
	local balances = Kit.New("Frame", {
		Name = "Balances",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -70, 0.5, 0),
		Size = UDim2.new(0, 290, 1, 0),
		BackgroundTransparency = 1,
	}, {
		Kit.New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	balance(balances, "Coins", Kit.Gold, 1)
	balance(balances, "Gems", Kit.Gem, 2)

	local titleLabel = Kit.Label({
		Name = "Title",
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -380, 1, 0),
		Font = Kit.TitleFont,
		Text = title,
		TextSize = 32,
		TextColor3 = Color3.new(1, 1, 1),
		TextTruncate = Enum.TextTruncate.None,
	})
	Kit.TextOutline(color:Lerp(Color3.new(), 0.5), 2).Parent = titleLabel

	local header = Kit.New("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER),
		BackgroundColor3 = color,
	}, {
		Kit.Corner(20),
		-- Squares off the header's bottom corners.
		Kit.New("Frame", { Name = "Square", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = color, ZIndex = 0 }),
		titleLabel,
		balances,
		close.Instance,
	})
	local frame = Kit.New("Frame", {
		Name = name .. "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Kit.Paper,
		Active = true, -- taps on the window don't reach the backdrop behind it
		Visible = false,
		ZIndex = 20,
		Parent = Kit.Screen(),
	}, { Kit.Corner(20), Kit.Outline(Kit.Ink, 4), header, content })
	Kit.AutoScale(frame)

	local window: Window = { Content = content, OnOpen = function() end, OnLayout = function() end }
	entries[name] = { Window = window, Frame = frame, CloseButton = close.Instance }

	Kit.OnResize(function(screenWidth, screenHeight)
		local width = math.min(MAX_WIDTH, screenWidth - 24)
		local height = math.min(if screenHeight > screenWidth then MAX_HEIGHT_UPRIGHT else MAX_HEIGHT, screenHeight - 20)
		frame.Size = UDim2.fromOffset(width, height)
		titleLabel.TextSize = if width < 600 then 25 else 32
		window.OnLayout(width - 28, height - HEADER - 26)
	end)
	return window
end

-- Call after setting window.OnLayout, so it runs once with the current size.
function Windows.Refresh(name: string)
	local entry = entries[name]
	local size = entry.Frame.Size
	entry.Window.OnLayout(size.X.Offset - 28, size.Y.Offset - HEADER - 26)
end

function Windows.Start()
	backdrop = Kit.New("TextButton", {
		Name = "Backdrop",
		Position = UDim2.fromOffset(0, -100),
		Size = UDim2.new(1, 0, 1, 200),
		BackgroundColor3 = Color3.fromRGB(24, 16, 56),
		BackgroundTransparency = 0.5,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 10,
		Parent = Kit.Screen(),
	})
	backdrop.Activated:Connect(Windows.Close)
	UserInputService.InputBegan:Connect(function(input)
		if openName and input.KeyCode == Enum.KeyCode.ButtonB then
			Windows.Close()
		end
	end)
end

return Windows
