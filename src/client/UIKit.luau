--!nocheck
-- UI 만들기 도우미 ("심해 유리" 스타일)
-- 창: 반투명한 짙은 바다색 유리판 + 빛나는 하늘색 테두리 + 제목 띠 그라데이션
-- 버튼: 알약처럼 둥글고, 위쪽에 반짝이는 광택, 아래로 갈수록 진해지는 색, 같은 색으로 빛나는 테두리
-- (예전 레고 스터드는 없앰. Kit.studs 는 호환용으로 남겨 두고 아무것도 그리지 않음)
local Players = game:GetService("Players")
local Format = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Format"))
local TweenService = game:GetService("TweenService")

local Kit = {}

-- 심해 유리 색
Kit.Theme = {
	Bg = Color3.fromRGB(12, 22, 40),
	Panel = Color3.fromRGB(12, 26, 50), -- 짙은 바다색 유리
	Row = Color3.fromRGB(22, 46, 80),
	Glow = Color3.fromRGB(90, 220, 255), -- 테두리 빛
	Accent = Color3.fromRGB(150, 110, 255),
	Text = Color3.fromRGB(255, 255, 255),
	Sub = Color3.fromRGB(165, 205, 235),
	Blue = Color3.fromRGB(25, 150, 255),
	Green = Color3.fromRGB(25, 200, 120),
	Red = Color3.fromRGB(245, 70, 95),
	Yellow = Color3.fromRGB(255, 195, 35),
	Purple = Color3.fromRGB(150, 90, 255),
	Orange = Color3.fromRGB(255, 135, 40),
	Gray = Color3.fromRGB(80, 92, 115),
}
Kit.Font = Enum.Font.GothamBlack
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
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(225, 225, 225)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 160)),
		}),
		Parent = obj,
	})
	return obj
end

-- (예전 레고 스터드) 지금 디자인에서는 그리지 않는다. 다른 코드와 맞추려고 빈 Frame 만 돌려줌
function Kit.studs(obj, _size: number?)
	return Kit.new("Frame", { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.new(), Parent = obj })
end

-- 위쪽 절반에 반짝이는 광택 (유리/사탕 느낌)
function Kit.gloss(obj, radius)
	local g = Kit.new("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 3, 0, 2),
		Size = UDim2.new(1, -6, 0.45, 0),
		ZIndex = obj.ZIndex,
		Active = false,
		Parent = obj,
	})
	Kit.new("UICorner", { CornerRadius = radius or UDim.new(0, 10), Parent = g })
	Kit.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.2, 1), Parent = g })
	return g
end

-- 사탕 블록: 둥근 모서리 + 같은 색으로 빛나는 테두리 + 위 광택 + 아래로 진해지는 그라데이션
function Kit.brick(obj, _studSize: number?, _noStuds: boolean?, pill: boolean?)
	local radius = if pill then UDim.new(0.5, 0) else UDim.new(0, 12)
	Kit.new("UICorner", { CornerRadius = radius, Parent = obj })
	local stroke = Kit.new("UIStroke", { Thickness = 2.5, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj })
	local function update()
		stroke.Color = lighter(obj.BackgroundColor3, 0.45)
	end
	update()
	obj:GetPropertyChangedSignal("BackgroundColor3"):Connect(update)
	Kit.gradient(obj)
	Kit.gloss(obj, radius)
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
		TextStrokeColor3 = Color3.fromRGB(10, 15, 30),
		TextStrokeTransparency = 0.6,
		TextScaled = true,
		Size = UDim2.fromOffset(120, 40),
		Parent = parent,
	})
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 4), Parent = b })
	Kit.new("UITextSizeConstraint", { MaxTextSize = 24, Parent = b })
	for k, v in props or {} do
		b[k] = v
	end
	Kit.brick(b, 9, false, true)
	-- 마우스를 올리면 살짝 커지고, 누르면 쏙 들어감
	local scale = Kit.new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1.05 }):Play()
	end)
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
		BackgroundTransparency = 0.08,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	Kit.corner(frame, 18)
	Kit.new("UIStroke", { Color = Kit.Theme.Glow, Thickness = 3, Transparency = 0.15, Parent = frame })
	-- 위에서 아래로 은은하게 어두워지는 바다색
	Kit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 190)),
		Parent = frame,
	})
	-- 제목 띠 (하늘색 → 보라 그라데이션)
	local band = Kit.new("Frame", { Name = "TitleBand", Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Parent = frame })
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 18), Parent = band })
	Kit.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(30, 160, 255), Kit.Theme.Accent), Transparency = NumberSequence.new(0.15, 0.35), Parent = band })
	-- 띠 아래쪽 반짝이는 선
	Kit.new("Frame", { Size = UDim2.new(1, -36, 0, 2), Position = UDim2.new(0, 18, 0, 54), BackgroundColor3 = Kit.Theme.Glow, BorderSizePixel = 0, BackgroundTransparency = 0.3, ZIndex = 5, Parent = frame })
	Kit.autoScale(frame)
	Kit.label(frame, title, { Size = UDim2.new(1, -80, 0, 36), Position = UDim2.fromOffset(20, 9), TextXAlignment = Enum.TextXAlignment.Left, Name = "Title", ZIndex = 6, TextStrokeTransparency = 0.4 })
	local close = Kit.button(frame, "✕", Kit.Theme.Red, function()
		frame.Visible = false
	end, { Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -52, 0, 7), ZIndex = 6 })
	-- 열릴 때 뿅 하고 커짐
	local pop = Kit.new("UIScale", { Name = "Pop", Parent = frame })
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			pop.Scale = 0.85
			TweenService:Create(pop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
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
	tabs.Position = UDim2.fromOffset(12, 64)
	frame.Content.Position = UDim2.fromOffset(12, 114)
	frame.Content.Size = UDim2.new(1, -24, 1, -126)
	for i, name in names do
		local selected = name == current
		local b = Kit.button(tabs, name, if selected then Kit.Theme.Glow else Kit.Theme.Row, function()
			onSelect(name)
		end, { Size = UDim2.fromOffset(120, 38), LayoutOrder = i })
		if selected then
			b.TextColor3 = Color3.fromRGB(10, 30, 60)
			b.TextStrokeTransparency = 1
		else
			b.TextColor3 = Kit.Theme.Sub
		end
	end
end

-- 한 줄짜리 목록 아이템 (납작한 레고 판)
function Kit.row(parent, height, order)
	local r = Kit.new("Frame", { BackgroundColor3 = Kit.Theme.Row, BackgroundTransparency = 0.15, Size = UDim2.new(1, 0, 0, height or 64), LayoutOrder = order or 0, Parent = parent })
	Kit.corner(r, 12)
	Kit.new("UIStroke", { Color = Kit.Theme.Glow, Thickness = 1.5, Transparency = 0.6, Parent = r })
	return r
end

-- 동그란 색 표시 (레고 동그란 판 느낌)
function Kit.swatch(parent, color, size)
	local s = Kit.new("Frame", { BackgroundColor3 = color, Size = UDim2.fromOffset(size or 44, size or 44), Position = UDim2.fromOffset(10, 10), Parent = parent })
	Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = s })
	Kit.new("UIStroke", { Color = lighter(color, 0.45), Thickness = 2, Parent = s })
	Kit.gradient(s)
	Kit.gloss(s, UDim.new(0.5, 0))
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
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), Parent = t })
	Kit.brick(t, 10, false, true)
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

-- 마우스를 올리면 그 글자 자체가 전체 숫자로 바뀐다 (1.5K → 1,500). 마우스를 떼면 원래대로.
local function plainReplace(text, from, to)
	local i = string.find(text, from, 1, true)
	if not i then
		return text, false
	end
	return string.sub(text, 1, i - 1) .. to .. string.sub(text, i + #from), true
end

-- obj 의 지금 글자(줄인 숫자)를 기억하고, 같은 자리에 전체 숫자를 넣은 글자도 만들어 둔다.
-- 숫자 칸의 Text 를 바꾼 바로 다음에 불러야 한다. obj 를 그대로 돌려준다
function Kit.full(obj, ...)
	if not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then
		return obj
	end
	local short = obj.Text
	if obj:GetAttribute("FullHovered") and obj:GetAttribute("LongText") == short then
		short = obj:GetAttribute("ShortText") or short
	end
	local long = short
	for _, n in { ... } do
		long = plainReplace(long, Format.Number(n), Format.Full(n))
	end
	obj:SetAttribute("ShortText", short)
	obj:SetAttribute("LongText", long)
	if obj:GetAttribute("FullHovered") then
		obj.Text = long
	end
	if not obj:GetAttribute("FullHooked") then
		obj:SetAttribute("FullHooked", true)
		obj.MouseEnter:Connect(function()
			obj:SetAttribute("FullHovered", true)
			obj.Text = obj:GetAttribute("LongText") or obj.Text
		end)
		obj.MouseLeave:Connect(function()
			obj:SetAttribute("FullHovered", false)
			obj.Text = obj:GetAttribute("ShortText") or obj.Text
		end)
	end
	return obj
end

Kit.LocalPlayer = Players.LocalPlayer

return Kit
