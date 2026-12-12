--!nocheck
-- UI 만들기 도우미 (레고 스타일)
-- 버튼·창·알림은 레고 블록처럼: 선명한 색, 진한 테두리, 위쪽에 뽈록 튀어나온 스터드.
local Players = game:GetService("Players")
local Format = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Format"))
local TweenService = game:GetService("TweenService")

local Kit = {}

-- 레고 블록 색
Kit.Theme = {
	Bg = Color3.fromRGB(35, 40, 48),
	Panel = Color3.fromRGB(13, 105, 172), -- 레고 파랑
	Row = Color3.fromRGB(10, 78, 130),
	Text = Color3.fromRGB(255, 255, 255),
	Sub = Color3.fromRGB(205, 225, 245),
	Blue = Color3.fromRGB(0, 133, 230),
	Green = Color3.fromRGB(40, 165, 70),
	Red = Color3.fromRGB(215, 40, 40),
	Yellow = Color3.fromRGB(250, 200, 10),
	Purple = Color3.fromRGB(130, 80, 200),
	Orange = Color3.fromRGB(245, 125, 30),
	Gray = Color3.fromRGB(110, 115, 125),
}
Kit.Font = Enum.Font.FredokaOne
Kit.BgTransparency = 0.15

local function darker(c: Color3, a: number)
	return c:Lerp(Color3.new(0, 0, 0), a)
end
local function lighter(c: Color3, a: number)
	return c:Lerp(Color3.new(1, 1, 1), a)
end
Kit.Darker = darker
Kit.Lighter = lighter

function Kit.new(className: string, props, children)
	local obj = Instance.new(className)
	for k, v in props or {} do
		if k ~= "Parent" then
			obj[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = obj
	end
	if props and props.Parent then
		obj.Parent = props.Parent
	end
	return obj
end

function Kit.corner(obj, radius)
	Kit.new("UICorner", { CornerRadius = UDim.new(0, radius or 6), Parent = obj })
	return obj
end

-- 진한 테두리 (색을 주면 그 색으로)
function Kit.stroke(obj, color, thickness)
	local soft = color == nil or color == Color3.new(0, 0, 0)
	Kit.new("UIStroke", {
		Color = if soft then Color3.fromRGB(15, 20, 30) else color,
		Transparency = if soft then 0.15 else 0.1,
		Thickness = thickness or 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = obj,
	})
	return obj
end

-- 위는 밝고 아래는 어두운 그라데이션 (블록 입체감)
function Kit.gradient(obj)
	Kit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(235, 235, 235)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 185, 185)),
		}),
		Parent = obj,
	})
	return obj
end

-- 레고 스터드: obj 위쪽 테두리에 뽈록 튀어나온 작은 블록들
function Kit.studs(obj, size: number?)
	size = size or 12
	local holder = Kit.new("Frame", {
		Name = "Studs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 0, 1),
		Size = UDim2.new(1, 0, 0, math.floor(size * 0.55)),
		ZIndex = obj.ZIndex,
		Parent = obj,
	})
	Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, size), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
	local function rebuild()
		for _, c in holder:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local width = if obj.Size.X.Scale == 0 then obj.Size.X.Offset else obj.AbsoluteSize.X
		local count = math.clamp(math.floor((width + size) / (size * 2)) - 1, 1, 12)
		local color = lighter(obj.BackgroundColor3, 0.12)
		for i = 1, count do
			local stud = Kit.new("Frame", {
				Size = UDim2.new(0, size, 1, 0),
				BackgroundColor3 = color,
				BackgroundTransparency = obj.BackgroundTransparency,
				LayoutOrder = i,
				ZIndex = obj.ZIndex,
				Parent = holder,
			})
			Kit.new("UICorner", { CornerRadius = UDim.new(0, math.floor(size * 0.3)), Parent = stud })
			Kit.new("UIStroke", { Color = darker(obj.BackgroundColor3, 0.5), Thickness = 1.5, Transparency = 0.15, Parent = stud })
		end
	end
	rebuild()
	obj:GetPropertyChangedSignal("Size"):Connect(rebuild)
	obj:GetPropertyChangedSignal("BackgroundColor3"):Connect(rebuild)
	if obj.Size.X.Scale ~= 0 then
		obj:GetPropertyChangedSignal("AbsoluteSize"):Connect(rebuild)
	end
	return holder
end

-- 레고 블록 모양: 각진 둥근 모서리 + 같은 색의 진한 테두리 + 입체 그라데이션 (+ 스터드)
function Kit.brick(obj, studSize: number?, noStuds: boolean?)
	Kit.corner(obj, 6)
	local stroke = Kit.new("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj })
	local function update()
		stroke.Color = darker(obj.BackgroundColor3, 0.55)
	end
	update()
	obj:GetPropertyChangedSignal("BackgroundColor3"):Connect(update)
	Kit.gradient(obj)
	if not noStuds then
		Kit.studs(obj, studSize)
	end
	return obj
end

function Kit.label(parent, text, props)
	local l = Kit.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Kit.Font,
		Text = text,
		TextColor3 = Kit.Theme.Text,
		TextScaled = true,
		TextStrokeColor3 = Color3.fromRGB(15, 20, 30),
		TextStrokeTransparency = 0.5,
		Size = UDim2.new(1, 0, 0, 24),
		Parent = parent,
	})
	Kit.new("UITextSizeConstraint", { MaxTextSize = 28, Parent = l })
	for k, v in props or {} do
		l[k] = v
	end
	return l
end

function Kit.button(parent, text, color, onClick, props)
	local b = Kit.new("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = color or Kit.Theme.Blue,
		Font = Kit.Font,
		Text = text,
		TextColor3 = Kit.Theme.Text,
		TextStrokeColor3 = Color3.fromRGB(15, 20, 30),
		TextStrokeTransparency = 0.5,
		TextScaled = true,
		Size = UDim2.fromOffset(120, 40),
		Parent = parent,
	})
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 4), Parent = b })
	Kit.new("UITextSizeConstraint", { MaxTextSize = 24, Parent = b })
	for k, v in props or {} do
		b[k] = v
	end
	Kit.brick(b, 9)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

function Kit.list(parent, padding, horizontal)
	return Kit.new("UIListLayout", {
		Padding = UDim.new(0, padding or 6),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

function Kit.clear(frame)
	for _, c in frame:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
end

-- 화면 크기에 맞게 UI 크기 조절 (모바일 대응)
local scales = {}
function Kit.autoScale(obj)
	local s = Kit.new("UIScale", { Parent = obj })
	table.insert(scales, s)
	local camera = workspace.CurrentCamera
	if camera then
		s.Scale = math.clamp(camera.ViewportSize.Y / 820, 0.55, 1.2)
	end
	return s
end

function Kit.watchViewport()
	local camera = workspace.CurrentCamera
	local function update()
		local scale = math.clamp(camera.ViewportSize.Y / 820, 0.55, 1.2)
		for _, s in scales do
			s.Scale = scale
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

-- 가운데 창(패널): 레고 파랑 판 + 위에 스터드
function Kit.panel(gui, title, width, height)
	local frame = Kit.new("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(width or 560, height or 520),
		BackgroundColor3 = Kit.Theme.Panel,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	Kit.corner(frame, 8)
	Kit.new("UIStroke", { Color = darker(Kit.Theme.Panel, 0.55), Thickness = 4, Parent = frame })
	Kit.studs(frame, 22)
	Kit.autoScale(frame)
	Kit.label(frame, title, { Size = UDim2.new(1, -70, 0, 40), Position = UDim2.fromOffset(16, 8), TextXAlignment = Enum.TextXAlignment.Left, Name = "Title" })
	local close = Kit.button(frame, "✕", Kit.Theme.Red, function()
		frame.Visible = false
	end, { Size = UDim2.fromOffset(44, 40), Position = UDim2.new(1, -54, 0, 8) })
	close.Name = "Close"
	local tabs = Kit.new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 0, 0), Parent = frame })
	Kit.list(tabs, 8, true)
	local content = Kit.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.new(1, -24, 1, -68),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		Parent = frame,
	})
	Kit.list(content, 8)
	Kit.new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), Parent = content })
	return frame, content, tabs
end

-- 패널 위쪽에 탭 버튼 만들기. 탭을 쓰면 내용이 아래로 내려감
function Kit.setTabs(frame, tabs, names, current, onSelect)
	Kit.clear(tabs)
	tabs.Size = UDim2.new(1, -24, 0, 44)
	frame.Content.Position = UDim2.fromOffset(12, 108)
	frame.Content.Size = UDim2.new(1, -24, 1, -120)
	for i, name in names do
		local b = Kit.button(tabs, name, if name == current then Kit.Theme.Yellow else Kit.Theme.Gray, function()
			onSelect(name)
		end, { Size = UDim2.fromOffset(120, 40), LayoutOrder = i })
		if name == current then
			b.TextColor3 = Color3.fromRGB(40, 30, 10)
			b.TextStrokeTransparency = 1
		end
	end
end

-- 한 줄짜리 목록 아이템 (납작한 레고 판)
function Kit.row(parent, height, order)
	local r = Kit.new("Frame", { BackgroundColor3 = Kit.Theme.Row, Size = UDim2.new(1, 0, 0, height or 64), LayoutOrder = order or 0, Parent = parent })
	Kit.corner(r, 6)
	Kit.new("UIStroke", { Color = darker(Kit.Theme.Row, 0.5), Thickness = 2, Parent = r })
	return r
end

-- 동그란 색 표시 (레고 동그란 판 느낌)
function Kit.swatch(parent, color, size)
	local s = Kit.new("Frame", { BackgroundColor3 = color, Size = UDim2.fromOffset(size or 44, size or 44), Position = UDim2.fromOffset(10, 10), Parent = parent })
	Kit.corner(s, 8)
	Kit.new("UIStroke", { Color = darker(color, 0.5), Thickness = 2, Parent = s })
	local stud = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = lighter(color, 0.15), Parent = s })
	Kit.corner(stud, 100)
	Kit.new("UIStroke", { Color = darker(color, 0.35), Thickness = 1.5, Parent = stud })
	return s
end

-- 알림 (위쪽에 잠깐 떴다가 사라짐)
local toastHolder
function Kit.initToasts(gui)
	toastHolder = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 88),
		Size = UDim2.fromOffset(520, 300),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Parent = gui,
	})
	Kit.autoScale(toastHolder)
	local layout = Kit.list(toastHolder, 14)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

local KIND_COLORS = {
	info = Kit.Theme.Blue,
	success = Kit.Theme.Green,
	error = Kit.Theme.Red,
	rare = Kit.Theme.Purple,
}

local toastCount = 0
function Kit.toast(text, kind)
	if not toastHolder then
		return
	end
	toastCount += 1
	local t = Kit.new("TextLabel", {
		BackgroundColor3 = KIND_COLORS[kind] or Kit.Theme.Blue,
		Font = Kit.Font,
		Text = text,
		TextColor3 = Kit.Theme.Text,
		TextStrokeColor3 = Color3.fromRGB(15, 20, 30),
		TextStrokeTransparency = 0.5,
		TextWrapped = true,
		TextSize = 19,
		Size = UDim2.fromOffset(460, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = toastCount,
		ZIndex = 20,
		Parent = toastHolder,
	})
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = t })
	Kit.brick(t, 10)
	local labels = {}
	for _, c in toastHolder:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	if #labels > 4 then
		table.sort(labels, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		labels[1]:Destroy()
	end
	task.delay(3.5, function()
		if t.Parent then
			t:Destroy()
		end
	end)
end

-- 화면 가운데 크게 뜨는 글씨 (낚았다! 등)
function Kit.bigText(gui, text, color)
	local l = Kit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromScale(0.2, 0.04),
		BackgroundTransparency = 1,
		Font = Kit.Font,
		Text = text,
		TextScaled = true,
		TextColor3 = color or Kit.Theme.Yellow,
		TextStrokeColor3 = Color3.fromRGB(15, 20, 30),
		TextStrokeTransparency = 0,
		ZIndex = 30,
		Parent = gui,
	})
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromScale(0.6, 0.09) }):Play()
	task.delay(1.8, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.4)
		l:Destroy()
	end)
end

-- 마우스를 올리면 줄여 쓴 숫자(1.5K)의 전체 숫자(1,500)를 보여주는 말풍선
local tooltip
local hovered = nil
local function ensureTooltip()
	if tooltip then
		return tooltip
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local sg = Instance.new("ScreenGui")
	sg.Name = "NumberTooltip"
	sg.DisplayOrder = 100
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.Parent = playerGui
	tooltip = Kit.new("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		BackgroundColor3 = Color3.fromRGB(25, 27, 33),
		Font = Kit.Font,
		TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1),
		Visible = false,
		ZIndex = 50,
		Parent = sg,
	})
	Kit.corner(tooltip, 6)
	Kit.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = tooltip })
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = tooltip })
	game:GetService("RunService").RenderStepped:Connect(function()
		if hovered and (not hovered.Parent or not hovered.Visible) then
			hovered = nil
		end
		tooltip.Visible = hovered ~= nil
		if hovered then
			local m = game:GetService("UserInputService"):GetMouseLocation()
			tooltip.Text = hovered:GetAttribute("FullText") or ""
			tooltip.Position = UDim2.fromOffset(m.X + 16, m.Y + 8)
		end
	end)
	return tooltip
end

-- obj 에 전체 숫자를 달아둔다. 숫자가 여러 개면 " / " 로 이어서 보여줌. obj 를 그대로 돌려준다
function Kit.full(obj, ...)
	local parts = {}
	for _, n in { ... } do
		table.insert(parts, Format.Full(n))
	end
	obj:SetAttribute("FullText", table.concat(parts, " / "))
	if not obj:GetAttribute("FullHooked") then
		obj:SetAttribute("FullHooked", true)
		ensureTooltip()
		obj.MouseEnter:Connect(function()
			hovered = obj
		end)
		obj.MouseLeave:Connect(function()
			if hovered == obj then
				hovered = nil
			end
		end)
	end
	return obj
end

Kit.LocalPlayer = Players.LocalPlayer

return Kit
