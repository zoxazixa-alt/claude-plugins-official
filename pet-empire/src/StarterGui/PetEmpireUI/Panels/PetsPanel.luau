--!strict
-- PetsPanel: the pet collection, with equipping, levelling and releasing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetEmpire = ReplicatedStorage:WaitForChild("PetEmpire")
local PetConfig = require(PetEmpire.Config.PetConfig)
local RarityConfig = require(PetEmpire.Config.RarityConfig)
local ClientNet = require(PetEmpire.Shared.ClientNet)
local ClientState = require(PetEmpire.Shared.ClientState)
local Formulas = require(PetEmpire.Shared.Formulas)
local NumberFormat = require(PetEmpire.Shared.NumberFormat)
local PetModelBuilder = require(PetEmpire.Shared.PetModelBuilder)
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Windows = require(UI.Windows)

type Profile = Formulas.Profile
type Card = { Frame: TextButton, Outline: UIStroke, Level: TextLabel, Power: TextLabel, Badge: TextLabel, Color: Color3 }

local CONFIRM_SECONDS = 3

local PetsPanel = {}

local cards: { [string]: Card } = {}
local selected: string? = nil
local selecting = false
local marked: { [string]: boolean } = {}
local confirmUntil = 0
local asking = false

local summary: TextLabel
local list: ScrollingFrame
local detail: Frame
local detailPicture: ViewportFrame? = nil
local detailPet: string? = nil
local detailName: TextLabel
local detailInfo: TextLabel
local equipButton: Kit.Button
local levelButton: Kit.Button
local releaseButton: Kit.Button
local selectButton: Kit.Button
local columns = 3
local pictureSize, picturePosition = UDim2.new(), UDim2.new()

local refresh: () -> ()

local function ask(action: string, argument: any): boolean
	if asking then
		return false
	end
	asking = true
	local result = ClientNet.Ask("PetAction", action, argument)
	asking = false
	if not result.Success then
		Kit.Toast(result.Message)
	end
	return result.Success
end

local function cancelConfirm()
	confirmUntil = 0
end

local function markedList(): { string }
	local uids = {}
	for uid in marked do
		table.insert(uids, uid)
	end
	return uids
end

local function createCard(uid: string, petId: string): Card
	local pet = PetConfig[petId]
	local color = RarityConfig[pet.Rarity].Color
	local outline = Kit.Outline(color, 3)
	local level = Kit.Label({ Name = "Level", Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(60, 20), TextSize = 17, TextColor3 = Kit.InkSoft })
	local power = Kit.Label({ Name = "Power", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 20), TextSize = 18, TextColor3 = color:Lerp(Color3.new(), 0.25), TextXAlignment = Enum.TextXAlignment.Center })
	local badge = Kit.Label({
		Name = "Badge",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -5, 0, 5),
		Size = UDim2.fromOffset(50, 22),
		BackgroundTransparency = 0,
		BackgroundColor3 = Kit.Green:Lerp(Color3.new(), 0.25),
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "Team",
		ZIndex = 3,
	})
	Kit.Corner(11).Parent = badge
	local frame = Kit.New("TextButton", {
		Name = uid,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Kit.Card,
		Parent = list,
	}, {
		Kit.Corner(14),
		outline,
		Kit.Picture(PetModelBuilder.Build(petId), 10.5, { Name = "Picture", Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 1, -58) }),
		Kit.Label({ Name = "PetName", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -24), Size = UDim2.new(1, -6, 0, 20), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Text = pet.Name }),
		level,
		power,
		badge,
	})
	frame.Activated:Connect(function()
		cancelConfirm()
		if selecting then
			local profile = ClientState.Get()
			if profile and table.find(profile.Equipped, uid) then
				Kit.Toast("Take this pet off your team first.")
				return
			end
			marked[uid] = if marked[uid] then nil else true
		else
			selected = uid
		end
		refresh()
	end)
	return { Frame = frame, Outline = outline, Level = level, Power = power, Badge = badge, Color = color }
end

local function showPicture(petId: string?)
	if detailPet ~= petId then
		detailPet = petId
		if detailPicture then
			detailPicture:Destroy()
			detailPicture = nil
		end
		if petId then
			detailPicture = Kit.Picture(PetModelBuilder.Build(petId), 9.6, { Name = "Picture", Parent = detail })
		end
	end
	if detailPicture then
		detailPicture.Size = pictureSize
		detailPicture.Position = picturePosition
	end
end

local function refreshDetail(profile: Profile)
	local confirming = os.clock() < confirmUntil
	if selecting then
		local count = #markedList()
		showPicture(nil)
		detailName.Text = `{count} selected`
		detailInfo.Text = "Tap pets to select them."
		equipButton.Instance.Visible = false
		levelButton.Instance.Visible = false
		releaseButton.Instance.Visible = true
		releaseButton.SetEnabled(count > 0)
		releaseButton.SetText(if confirming then `Sure? Release {count}` else `Release {count}`)
		return
	end

	local uid = selected
	local pet = if uid then profile.Pets[uid] else nil
	equipButton.Instance.Visible = pet ~= nil
	levelButton.Instance.Visible = pet ~= nil
	releaseButton.Instance.Visible = pet ~= nil
	if not pet then
		showPicture(nil)
		detailName.Text = "Choose a pet"
		detailInfo.Text = ""
		return
	end
	local info = PetConfig[pet.Id]
	local equipped = table.find(profile.Equipped, uid :: string) ~= nil
	showPicture(pet.Id)
	detailName.Text = info.Name
	detailInfo.Text = `{info.Rarity}, level {pet.Level}\n+{NumberFormat.Decimal(Formulas.PetPower(pet))}x coins`
	equipButton.SetText(if equipped then "Take off" else "Equip")
	equipButton.SetColor(if equipped then Kit.InkSoft else Kit.Green)
	local cost = Formulas.PetLevelCost(pet)
	levelButton.SetText(if cost then `Level up: {NumberFormat.Short(cost)}` else "Top level")
	levelButton.SetEnabled(cost ~= nil and profile.Coins >= cost)
	releaseButton.SetEnabled(not equipped)
	releaseButton.SetText(if confirming then "Sure?" else "Release")
end

function refresh()
	local profile = ClientState.Get()
	if not profile or not Windows.IsOpen("Pets") then
		return -- nothing to draw while the window is closed
	end
	for uid, card in cards do
		if not profile.Pets[uid] then
			card.Frame:Destroy()
			cards[uid] = nil
			marked[uid] = nil
		end
	end
	if selected and not profile.Pets[selected] then
		selected = nil
	end

	local sorted = Formulas.SortedPetIds(profile.Pets)
	if not selected then
		selected = sorted[1]
	end
	for order, uid in sorted do
		local pet = profile.Pets[uid]
		local card = cards[uid]
		if not card then
			card = createCard(uid, pet.Id)
			cards[uid] = card
		end
		local equipped = table.find(profile.Equipped, uid) ~= nil
		local chosen = if selecting then marked[uid] == true else selected == uid
		card.Frame.LayoutOrder = if equipped then order else order + 10000 -- the team comes first
		card.Frame.BackgroundColor3 = if chosen then card.Color:Lerp(Color3.new(1, 1, 1), 0.72) else Kit.Card
		card.Outline.Thickness = if chosen then 5 else 3
		card.Level.Text = "Lv " .. pet.Level
		card.Power.Text = `+{NumberFormat.Decimal(Formulas.PetPower(pet))}x`
		card.Badge.Visible = equipped
	end

	list.CanvasSize = UDim2.fromOffset(0, math.ceil(#sorted / columns) * 146 + 4)
	summary.Text = `Team {#profile.Equipped}/{Formulas.EquipSlots(profile.Upgrades)}   Pets {#sorted}/{Formulas.PetStorage(profile.Upgrades)}`
	selectButton.SetText(if selecting then "Done" else "Select")
	refreshDetail(profile)
end

local function pressRelease()
	local profile = ClientState.Get()
	if not profile then
		return
	end
	local uids = if selecting then markedList() else { selected :: string }
	if #uids == 0 then
		Kit.Toast("Tap the pets you want to release.")
		return
	end
	if not selecting and table.find(profile.Equipped, selected :: string) then
		Kit.Toast("Take this pet off your team first.")
		return
	end
	if os.clock() >= confirmUntil then
		-- First press only asks. Releasing a pet can't be undone.
		confirmUntil = os.clock() + CONFIRM_SECONDS
		refresh()
		task.delay(CONFIRM_SECONDS + 0.05, refresh)
		return
	end
	cancelConfirm()
	if ask("Release", uids) then
		marked = {}
		selecting = false
	end
	refresh()
end

local function buildDetail(parent: Instance)
	detail = Kit.New("Frame", { Name = "Detail", BackgroundColor3 = Kit.Card, Parent = parent }, { Kit.Corner(16), Kit.Outline(Kit.Line, 2) })
	detailName = Kit.Label({ Name = "PetName", Font = Kit.TitleFont, TextSize = 25, Parent = detail })
	detailInfo = Kit.Label({ Name = "Info", TextSize = 18, TextColor3 = Kit.InkSoft, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.None, Parent = detail })
	equipButton = Kit.Button({ Name = "Equip", Text = "Equip", Color = Kit.Green, Size = UDim2.new(), TextSize = 20, Parent = detail, OnClick = function()
		local profile = ClientState.Get()
		if profile and selected then
			cancelConfirm()
			ask(if table.find(profile.Equipped, selected) then "Unequip" else "Equip", selected)
			refresh()
		end
	end })
	levelButton = Kit.Button({ Name = "LevelUp", Text = "Level up", Color = Kit.Gold, Size = UDim2.new(), TextSize = 20, Parent = detail, OnClick = function()
		if selected then
			cancelConfirm()
			ask("LevelUp", selected)
			refresh()
		end
	end })
	releaseButton = Kit.Button({ Name = "Release", Text = "Release", Color = Kit.Red, Size = UDim2.new(), TextSize = 20, Parent = detail, OnClick = pressRelease })
end

local function layoutDetail(wide: boolean)
	local function place(item: GuiObject, position: UDim2, size: UDim2)
		item.Position = position
		item.Size = size
	end
	if wide then
		-- A tall card on the right.
		pictureSize, picturePosition = UDim2.new(1, -16, 1, -198), UDim2.fromOffset(8, 4)
		place(detailName, UDim2.new(0, 10, 1, -194), UDim2.new(1, -20, 0, 30))
		place(detailInfo, UDim2.new(0, 10, 1, -164), UDim2.new(1, -20, 0, 44))
		place(levelButton.Instance, UDim2.new(0, 10, 1, -112), UDim2.new(1, -20, 0, 48))
		place(equipButton.Instance, UDim2.new(0, 10, 1, -58), UDim2.new(0.5, -14, 0, 48))
		place(releaseButton.Instance, UDim2.new(0.5, 4, 1, -58), UDim2.new(0.5, -14, 0, 48))
	else
		-- A short card along the bottom.
		pictureSize, picturePosition = UDim2.fromOffset(110, 96), UDim2.fromOffset(4, 2)
		place(detailName, UDim2.fromOffset(118, 8), UDim2.new(1, -126, 0, 30))
		place(detailInfo, UDim2.fromOffset(118, 40), UDim2.new(1, -126, 0, 44))
		place(equipButton.Instance, UDim2.new(0, 8, 1, -56), UDim2.new(0.3, -10, 0, 48))
		place(levelButton.Instance, UDim2.new(0.3, 4, 1, -56), UDim2.new(0.42, -8, 0, 48))
		place(releaseButton.Instance, UDim2.new(0.72, 2, 1, -56), UDim2.new(0.28, -10, 0, 48))
	end
	local alignment = if wide then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	detailName.TextXAlignment = alignment
	detailInfo.TextXAlignment = alignment
	showPicture(detailPet)
end

function PetsPanel.Start()
	local window = Windows.Create("Pets", "Pets", Kit.Blue)
	summary = Kit.Label({ Name = "Summary", Size = UDim2.new(1, -250, 0, 44), TextSize = 19, Parent = window.Content })
	Kit.Button({ Name = "EquipBest", Text = "Equip best", Color = Kit.Green, Size = UDim2.fromOffset(136, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -104, 0, 0), TextSize = 20, Parent = window.Content, OnClick = function()
		if ask("EquipBest", nil) then
			marked = {}
			Kit.Toast("Your strongest pets are on the team.")
		end
		refresh()
	end })
	selectButton = Kit.Button({ Name = "Select", Text = "Select", Color = Kit.InkSoft, Size = UDim2.fromOffset(96, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), TextSize = 20, Parent = window.Content, OnClick = function()
		selecting = not selecting
		marked = {}
		cancelConfirm()
		refresh()
	end })

	local grid = Kit.New("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, CellPadding = UDim2.fromOffset(10, 10) })
	list = Kit.New("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(0, 52),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Kit.InkSoft,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = window.Content,
	}, { grid, Kit.Padding(5) })
	buildDetail(window.Content)

	window.OnLayout = function(width, height)
		local wide = width >= 640
		local listWidth = if wide then width - 250 else width
		local listHeight = if wide then height - 52 else height - 52 - 172
		list.Size = UDim2.fromOffset(listWidth, listHeight)
		detail.Position = if wide then UDim2.fromOffset(listWidth + 10, 52) else UDim2.fromOffset(0, 52 + listHeight + 8)
		detail.Size = if wide then UDim2.fromOffset(240, height - 52) else UDim2.fromOffset(width, 164)
		layoutDetail(wide)
		columns = math.max(3, math.floor((listWidth - 16) / 126))
		grid.CellSize = UDim2.fromOffset(math.floor((listWidth - 18 - (columns - 1) * 10) / columns), 136)
		refresh()
	end
	window.OnOpen = function()
		selecting = false
		marked = {}
		cancelConfirm()
		task.defer(refresh)
	end
	Windows.Refresh("Pets")
	ClientState.Observe(refresh)
end

return PetsPanel
