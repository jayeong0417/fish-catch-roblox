--!nocheck
-- 클라이언트 시작점: 화면 UI, 파워 게이지 던지기, 낚시 연출/미니게임 연결.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Biomes = require(Shared.Biomes)
local Baits = require(Shared.Baits)
local Layout = require(Shared.Layout)
local Fishing = require(Shared.Fishing)
local Kit = require(script.Parent:WaitForChild("UIKit"))
local FishView = require(script.Parent:WaitForChild("FishView"))
local WorkoutAnimator = require(script.Parent:WaitForChild("WorkoutAnimator"))
WorkoutAnimator.Start()
require(script.Parent:WaitForChild("GymFx")).Start(WorkoutAnimator)
require(script.Parent:WaitForChild("Ambient")).Start()
local FishingFx = require(script.Parent:WaitForChild("FishingFx"))
local Minigame = require(script.Parent:WaitForChild("Minigame"))
local UpgradePadModule = require(script.Parent:WaitForChild("UpgradePad"))
local T = Kit.Theme

local player = Players.LocalPlayer
local Data = nil
local UpgradePad

local gui = Kit.new("ScreenGui", {
	Name = "GameUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
Kit.initToasts(gui)

-------------------------------------------------------------------------------
-- 패널
-------------------------------------------------------------------------------
local panels = {}
local ctx = {
	Gui = gui,
	Kit = Kit,
	FishView = FishView,
	GetData = function()
		return Data
	end,
}
function ctx.OpenPanel(panel)
	for _, p in panels do
		if p ~= panel then
			p.Frame.Visible = false
		end
	end
	panel.Frame.Visible = true
end

local PanelFolder = script.Parent:WaitForChild("Panels")
panels.Shop = require(PanelFolder:WaitForChild("Shop"))(ctx)
local InventoryModule = require(PanelFolder:WaitForChild("Inventory"))
ctx.GroupBag = InventoryModule.GroupBag
panels.Inventory = InventoryModule.Build(ctx)
panels.Sell = require(PanelFolder:WaitForChild("Sell"))(ctx)
panels.Pets = require(PanelFolder:WaitForChild("Pets"))(ctx)
panels.Index = require(PanelFolder:WaitForChild("Index"))(ctx)

local function toggle(panel, ...)
	if panel.Frame.Visible then
		panel.Frame.Visible = false
	else
		panel.Open(...)
	end
end

-------------------------------------------------------------------------------
-- 왼쪽 아래 정보: 레벨, 💪 힘, 💵 돈
-------------------------------------------------------------------------------
local isTouchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- 화면 위 정보 카드: 반투명 짙은 바다색 유리 + 빛나는 테두리
local function glassCard(obj, radius)
	obj.BackgroundColor3 = T.Panel
	obj.BackgroundTransparency = 0.22
	Kit.new("UICorner", { CornerRadius = UDim.new(0, radius or 16), Parent = obj })
	Kit.new("UIStroke", { Color = T.Glow, Thickness = 2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 160, 200)), Parent = obj })
	return obj
end

local statsFrame = Kit.new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	-- 모바일은 왼쪽 아래 조이스틱을 가리지 않게 조금 위로
	Position = UDim2.new(0, 14, 1, if isTouchOnly then -190 else -14),
	Size = UDim2.fromOffset(250, 128),
	BackgroundTransparency = 1,
	Parent = gui,
})
Kit.autoScale(statsFrame)
glassCard(statsFrame)
Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = statsFrame })
Kit.list(statsFrame, 6)

local levelRow = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = 1, Parent = statsFrame })
local levelLabel = Kit.label(levelRow, "", { Size = UDim2.new(0, 70, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Yellow, TextStrokeTransparency = 0 })
local xpBg = Kit.new("Frame", { Position = UDim2.new(0, 74, 0.5, -8), Size = UDim2.new(1, -74, 0, 16), BackgroundColor3 = Color3.fromRGB(8, 14, 28), BackgroundTransparency = 0.1, Parent = levelRow })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = xpBg })
Kit.new("UIStroke", { Color = T.Glow, Thickness = 1.5, Transparency = 0.5, Parent = xpBg })
local xpFill = Kit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = xpBg })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = xpFill })
Kit.new("UIGradient", { Color = ColorSequence.new(T.Accent, T.Glow), Parent = xpFill })
local xpText = Kit.label(xpBg, "", { Size = UDim2.fromScale(1, 1), ZIndex = 3, TextStrokeTransparency = 0.4 })
xpText:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 13

local strengthLabel = Kit.label(statsFrame, "💪: 0", { Size = UDim2.new(1, 0, 0, 34), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, TextStrokeTransparency = 0 })
strengthLabel:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 30
local cashRow = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 3, Parent = statsFrame })
local cashLabel = Kit.label(cashRow, "💵: 0", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(150, 255, 170), TextStrokeTransparency = 0 })
cashLabel:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 30
local incomeLabel = Kit.label(cashRow, "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 2), Size = UDim2.new(0.45, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Sub, TextStrokeTransparency = 0.2 })
incomeLabel:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 16

-------------------------------------------------------------------------------
-- 왼쪽 버튼 (상점, 가방) / 오른쪽 버튼 (펫)
-------------------------------------------------------------------------------
-- 둥근 정사각형 아이콘 버튼 (약간 투명한 진한 회색 + 두꺼운 검정 테두리 + 그림)
local function iconButton(parent, icon, caption, order, onClick)
	local b = Kit.new("TextButton", {
		Size = UDim2.fromOffset(78, 78),
		BackgroundColor3 = T.Panel,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = order,
		Parent = parent,
	})
	-- 동그란 물방울 버튼: 짙은 바다색 유리 + 빛나는 테두리 + 광택
	Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = b })
	Kit.new("UIStroke", { Color = T.Glow, Thickness = 2.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(200, 230, 255), Color3.fromRGB(110, 120, 170)), Parent = b })
	Kit.gloss(b, UDim.new(0.5, 0))
	local bump = Kit.new("UIScale", { Parent = b })
	local iconLabel = Kit.new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.new(1, 0, 0, 52),
		Font = Enum.Font.BuilderSansBold,
		TextScaled = true,
		Text = icon,
		Parent = b,
	})
	Kit.new("UITextSizeConstraint", { MaxTextSize = 44, Parent = iconLabel })
	local cap = Kit.label(b, caption, { Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 18), TextStrokeTransparency = 0.3 })
	cap:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 15
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.02 }):Play()
		TweenService:Create(bump, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.2 }):Play()
		TweenService:Create(bump, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(onClick)
	return b
end

local leftCol = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.42, 0), Size = UDim2.fromOffset(84, 200), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(leftCol)
Kit.list(leftCol, 20).HorizontalAlignment = Enum.HorizontalAlignment.Center
iconButton(leftCol, "🛒", "상점", 1, function()
	toggle(panels.Shop)
end)
iconButton(leftCol, "🎒", "가방", 2, function()
	toggle(panels.Inventory)
end)

local rightCol = Kit.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.42, 0), Size = UDim2.fromOffset(84, 200), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(rightCol)
Kit.list(rightCol, 20).HorizontalAlignment = Enum.HorizontalAlignment.Center
iconButton(rightCol, "🐟", "펫", 1, function()
	toggle(panels.Pets)
end)
iconButton(rightCol, "📖", "도감", 2, function()
	toggle(panels.Index)
end)

-------------------------------------------------------------------------------
-- 오른쪽 아래: 힘 조절 막대 (0 ~ 내 최대 힘) + 갈 수 있는 거리와 바이옴
-------------------------------------------------------------------------------
local Gym = require(Shared.Gym)
local strengthBox = Kit.new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, if isTouchOnly then -200 else -16),
	Size = UDim2.fromOffset(280, 150),
	Parent = gui,
})
glassCard(strengthBox)
Kit.autoScale(strengthBox)
local strengthValue = Kit.label(strengthBox, "💪 0", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0 })
-- 막대 (누르거나 끌어서 조절)
local track = Kit.new("TextButton", { Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 20), BackgroundColor3 = Color3.fromRGB(8, 14, 28), AutoButtonColor = false, Text = "", Parent = strengthBox })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = track })
Kit.new("UIStroke", { Color = T.Glow, Thickness = 1.5, Transparency = 0.5, Parent = track })
local trackFill = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = trackFill })
Kit.new("UIGradient", { Color = ColorSequence.new(T.Orange, T.Red), Parent = trackFill })
local knob = Kit.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "", ZIndex = 3, Parent = track })
Kit.corner(knob, 100)
Kit.new("UIStroke", { Color = T.Glow, Thickness = 3, Parent = knob })
local distanceLabel = Kit.label(strengthBox, "📏 0m", { Position = UDim2.fromOffset(12, 76), Size = UDim2.new(1, -24, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0 })
local biomeChip = Kit.new("Frame", { Position = UDim2.fromOffset(12, 108), Size = UDim2.new(1, -24, 0, 32), BackgroundColor3 = T.Blue, Parent = strengthBox })
Kit.corner(biomeChip, 8)
Kit.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Parent = biomeChip })
local biomeText = Kit.label(biomeChip, "", { Size = UDim2.fromScale(1, 1), TextStrokeTransparency = 0 })

local strengthPct = 1
local dragging = false
local lastSent = 0

local function showStrength()
	if not Data then
		return
	end
	local used = math.floor(Data.Strength * strengthPct)
	local depth = Gym.MaxDepth(used)
	local biome = Biomes.ForDepth(depth)
	trackFill.Size = UDim2.fromScale(strengthPct, 1)
	knob.Position = UDim2.fromScale(strengthPct, 0.5)
	strengthValue.Text = "💪 " .. Format.Number(used) .. " / " .. Format.Number(Data.Strength)
	Kit.full(strengthValue, used, Data.Strength)
	distanceLabel.Text = string.format("📏 최대 %dm", math.floor(depth))
	biomeChip.BackgroundColor3 = biome.UiColor
	biomeText.Text = biome.Icon .. " " .. biome.Name
end

local function sendStrength(force)
	if force or os.clock() - lastSent > 0.25 then
		lastSent = os.clock()
		Remotes.Get("SetStrength"):FireServer(strengthPct)
	end
end

local function setFromX(x)
	local a = track.AbsolutePosition.X
	local w = math.max(1, track.AbsoluteSize.X)
	strengthPct = math.clamp((x - a) / w, 0, 1)
	showStrength()
	sendStrength(false)
end

local function beginDrag(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		setFromX(input.Position.X)
	end
end
track.InputBegan:Connect(beginDrag)
knob.InputBegan:Connect(beginDrag)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		setFromX(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		dragging = false
		sendStrength(true)
	end
end)

-------------------------------------------------------------------------------
-- 화면 위 이동 버튼: 빨강 상점 / 파랑 던지기 / 노랑 홈
-------------------------------------------------------------------------------
local travelBar = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(456, 56), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(travelBar)
local travelLayout = Kit.list(travelBar, 14, true)
travelLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
for i, entry in { { "상점", T.Red, "Shop" }, { "던지기", T.Blue, "Throw" }, { "홈", T.Yellow, "Home" } } do
	local b = Kit.button(travelBar, entry[1], entry[2], function()
		Remotes.Get("Teleport"):FireServer(entry[3])
	end, { Size = UDim2.fromOffset(140, 50), LayoutOrder = i })
	if entry[3] == "Home" then
		b.TextColor3 = Color3.fromRGB(60, 40, 10)
		b.TextStrokeTransparency = 1
	end
end

-------------------------------------------------------------------------------
-- 낚시 연출 + 미니게임
-------------------------------------------------------------------------------
local minigame = Minigame.new(gui, Kit)
UpgradePad = UpgradePadModule.new(gui, Kit)

-- 운동 중에 점프하면 운동을 멈춘다
UserInputService.JumpRequest:Connect(function()
	if Data and Data.Computed.Training then
		Remotes.Get("StopTrain"):FireServer()
	end
end)
FishingFx.Start({
	Gui = gui,
	Kit = Kit,
	Minigame = minigame,
	BigText = function(text, color)
		Kit.bigText(gui, text, color)
	end,
})

-------------------------------------------------------------------------------
-- 아래쪽: 파워 게이지 (구멍 둘레 노란 바닥에 들어가면 자동으로 나타남)
-------------------------------------------------------------------------------
local bottom = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(640, 170), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(bottom)

local holdingBar = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -60), Size = UDim2.fromOffset(460, 46), BackgroundColor3 = T.Yellow, Visible = false, Parent = bottom })
Kit.brick(holdingBar, 12)
local holdingText = Kit.label(holdingBar, "", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -120, 1, 0), TextColor3 = Color3.fromRGB(40, 30, 10), TextStrokeTransparency = 1 })
Kit.button(holdingBar, "✕", T.Red, function()
	Remotes.Get("CancelHold"):FireServer()
end, { Position = UDim2.new(1, -104, 0, 4), Size = UDim2.fromOffset(96, 38) })

-- 파워 게이지: 칸 없이 하나로 이어진 바 (초록 -> 노랑 -> 빨강) 위를 하얀 바가 왔다 갔다.
-- 하얀 바 위에 파워 숫자가 따라다닌다. 끝 = 내 최대 거리, 처음 = 최대 거리보다 19m 짧게 (Fishing.DepthFor)
local gaugeFrame = Kit.new("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, Parent = bottom })
local gaugeInfo = Kit.label(gaugeFrame, "", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 24), TextStrokeTransparency = 0 })
local gaugeBg = Kit.new("Frame", { Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.1, Parent = gaugeFrame })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = gaugeBg })
Kit.new("UIStroke", { Color = T.Glow, Thickness = 3, Transparency = 0.15, Parent = gaugeBg })
local gaugeFill = Kit.new("Frame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = Color3.new(1, 1, 1), Parent = gaugeBg })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = gaugeFill })
Kit.new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, T.Green),
		ColorSequenceKeypoint.new(0.5, T.Yellow),
		ColorSequenceKeypoint.new(1, T.Red),
	}),
	Parent = gaugeFill,
})
-- 윗부분 하이라이트 (반짝이는 플라스틱 느낌)
local shine = Kit.new("Frame", { Size = UDim2.new(1, 0, 0.4, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, BorderSizePixel = 0, Parent = gaugeFill })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = shine })
local powerBar = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 12, 1, 18), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = gaugeBg })
Kit.corner(powerBar, 4)
Kit.new("UIStroke", { Color = T.Glow, Thickness = 3, Parent = powerBar })
-- 하얀 바를 따라다니는 파워 숫자 (말풍선)
local powerTag = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, 0, 0, 62), Size = UDim2.fromOffset(112, 36), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = gaugeFrame })
Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = powerTag })
Kit.new("UIStroke", { Color = T.Glow, Thickness = 2.5, Parent = powerTag })
local powerTagText = Kit.label(powerTag, "", { Size = UDim2.fromScale(1, 1), ZIndex = 7, TextColor3 = Color3.fromRGB(30, 30, 36), TextStrokeTransparency = 1 })
powerTagText:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 24
local powerTagArrow = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(12, 12), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5, Parent = powerTag })

local gaugeActive = false
local gaugeStart = 0
local power = 0
local pendingThrow = false
local pendingToken = 0

local function inThrowZone()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and Layout.InThrowZone(hrp.Position)
end

-- 게이지를 보여줄 수 있는 상태인지 (구역 안, 낚시 중 아님, 운동 중 아님)
local function canGauge()
	return Data ~= nil and not FishingFx.IsBusy() and not minigame.IsActive() and not pendingThrow and not Data.Computed.Training and not Data.Computed.Fishing and inThrowZone()
end

local function throwNow()
	if not gaugeActive then
		return
	end
	gaugeActive = false
	gaugeFrame.Visible = false
	pendingThrow = true
	pendingToken += 1
	local token = pendingToken
	Remotes.Get("Throw"):FireServer(power)
	task.delay(4, function()
		if pendingToken == token then
			pendingThrow = false
		end
	end)
end

-- 마우스 클릭 / F 키는 바로 던지고, 터치는 짧게 톡 눌렀을 때만 던진다 (화면 돌리기와 구분)
local touches = {}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
		throwNow()
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = { Time = os.clock(), Position = input.Position }
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local start = touches[input]
	touches[input] = nil
	if start and os.clock() - start.Time < 0.35 and (input.Position - start.Position).Magnitude < 25 then
		throwNow()
	end
end)

Remotes.Get("BaitFx").OnClientEvent:Connect(function(info)
	if info.Thrower == player then
		pendingThrow = false
	end
end)

-------------------------------------------------------------------------------
-- 매 프레임 업데이트
-------------------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	-- 낚시 중에는 이동 버튼 숨김 (화면 위에 깊이가 나옴)
	travelBar.Visible = not FishingFx.IsBusy() and not (Data and Data.Computed.Fishing)
	-- 판매 상점에서 멀어지면 판매 창 닫기
	if panels.Sell.Frame.Visible then
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp or (hrp.Position - Layout.SellShop).Magnitude > Layout.SellDistance then
			panels.Sell.Frame.Visible = false
		end
	end
	local active = canGauge()
	if active and not gaugeActive then
		gaugeStart = os.clock()
	end
	gaugeActive = active
	gaugeFrame.Visible = active
	if active then
		-- 0 -> 1 -> 0 왔다갔다하는 게이지
		local t = (os.clock() - gaugeStart) / 0.9
		local phase = t % 2
		local pos = if phase <= 1 then phase else 2 - phase
		powerBar.Position = UDim2.new(pos, 6 - 12 * pos, 0.5, 0)
		-- 파워 (0 ~ 1 이어짐) 와 그 파워로 가는 거리
		power = math.clamp(pos, 0.01, 1)
		local maxDepth = Gym.MaxDepth(Gym.UsedStrength(Data))
		local depth = math.clamp(Fishing.DepthFor(maxDepth, power), 6, Biomes.MaxDepth - 5)
		local color = if pos < 0.5 then T.Green:Lerp(T.Yellow, pos * 2) else T.Yellow:Lerp(T.Red, (pos - 0.5) * 2)
		powerTag.Position = UDim2.new(pos, 6 - 12 * pos, 0, 62)
		powerTag.BackgroundColor3 = Kit.Lighter(color, 0.55)
		powerTagArrow.BackgroundColor3 = powerTag.BackgroundColor3
		powerTagText.Text = string.format("💥%d  %dm", math.floor(power * 100 + 0.5), math.floor(depth))
	end
end)

-------------------------------------------------------------------------------
-- 데이터 받기
-------------------------------------------------------------------------------
local lastSignature = ""

local function signature(data)
	return HttpService:JSONEncode({
		data.Baits,
		data.EquippedBait,
		data.GymLevel,
		data.TankUpgrades,
		data.RobuxSlots,
		data.Fish,
		data.Tank,
		data.Computed.Passes,
		data.Computed.Slots,
		data.Computed.Holding,
	})
end

local function floatText(text, color)
	local l = Kit.label(gui, text, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.1, 0.55),
		Size = UDim2.fromOffset(200, 34),
		TextColor3 = color,
		TextStrokeTransparency = 0,
	})
	TweenService:Create(l, TweenInfo.new(1), { Position = l.Position - UDim2.fromScale(0, 0.12), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		l:Destroy()
	end)
end

Remotes.Get("DataUpdate").OnClientEvent:Connect(function(data)
	local previous = Data
	Data = data
	local c = data.Computed
	strengthLabel.Text = "💪: " .. Format.Number(data.Strength)
	cashLabel.Text = "💵: " .. Format.Number(data.Cash)
	incomeLabel.Text = if c.IncomePerSecond > 0 then "+" .. Format.Number(c.IncomePerSecond) .. "/초" else ""
	Kit.full(strengthLabel, data.Strength)
	Kit.full(cashLabel, data.Cash)
	Kit.full(incomeLabel, c.IncomePerSecond)
	local xpRatio = math.clamp(data.Xp / math.max(1, c.XpNeeded), 0, 1)
	TweenService:Create(xpFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(xpRatio, 1) }):Play()
	levelLabel.Text = "⭐ Lv." .. data.Level
	xpText.Text = Format.Number(data.Xp) .. " / " .. Format.Number(c.XpNeeded)
	Kit.full(xpText, data.Xp, c.XpNeeded)

	if c.Training and previous and (data.Xp ~= previous.Xp or data.Level ~= previous.Level) then
		floatText("+" .. Format.Number(c.TrainGain), T.Purple)
	end
	UpgradePad.Refresh(data)
	if not dragging then
		strengthPct = math.clamp(tonumber(data.StrengthPct) or 1, 0, 1)
	end
	showStrength()

	local bait = Baits.Get(data.EquippedBait) or Baits.Get(Baits.Default)
	local luckText = if c.LuckMult > 1 then string.format(" · 🍀x%.1f", c.LuckMult) else ""
	gaugeInfo.Text = string.format("🪱 %s   🍀 x%.1f%s", bait.Name, c.Luck, luckText)

	if c.Holding and data.Fish[c.Holding] then
		local fish = Biomes.GetFish(data.Fish[c.Holding])
		holdingBar.Visible = true
		holdingText.Text = "🐟 " .. fish.Name
	else
		holdingBar.Visible = false
	end

	local sig = signature(data)
	if sig ~= lastSignature or not previous then
		lastSignature = sig
		for _, panel in panels do
			panel.Refresh()
		end
	end
end)

Remotes.Get("Notify").OnClientEvent:Connect(function(text, kind)
	if kind == "error" then
		pendingThrow = false -- 던지기가 거절됐으면 바로 다시 던질 수 있게
	end
	Kit.toast(text, kind)
end)

-- 맵의 상점 프롬프트
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "ShopPrompt" then
		panels.Shop.Open("미끼")
	elseif prompt.Name == "SellPrompt" then
		panels.Sell.Open()
	end
end)

Kit.watchViewport()
Remotes.Get("RequestData"):FireServer()
