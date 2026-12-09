--!nocheck
-- 미끼가 물을 가르며 내려갈 때 이펙트.
-- 얕을 때는 거품 몇 개로 단순하게, 깊이 내려갈수록 점점 화려해진다.
--   0m~      거품
--   30m~     하얀 물살 꼬리 (Trail)
--   70m~     미끼 둘레로 퍼지는 물결 고리
--   180m~    바이옴 색으로 빛나는 꼬리 + 빛 + 반짝이
--   330m~    미끼 둘레를 빙글빙글 도는 빛 구슬 3개 + 큰 충격파 고리
--   410m~    무지개 색으로 바뀌며 더 크고 빠르게
local TweenService = game:GetService("TweenService")

local DiveFx = {}
DiveFx.__index = DiveFx

local RAINBOW = {
	Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 240, 80),
	Color3.fromRGB(80, 230, 110), Color3.fromRGB(80, 170, 255), Color3.fromRGB(180, 100, 255),
}

local function rainbow(t)
	local n = #RAINBOW
	local x = (t * 1.5) % n
	local i = math.floor(x)
	return RAINBOW[i + 1]:Lerp(RAINBOW[(i + 1) % n + 1], x - i)
end

local function fxPart(folder, shape, size, color, neon)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = folder
	return p
end

local function trail(parent, a0, a1, color, width, lifetime, emission)
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = ColorSequence.new(color)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	tr.Lifetime = lifetime
	tr.LightEmission = emission or 0
	tr.FaceCamera = true
	tr.Enabled = false
	tr.Parent = parent
	a0.Position = Vector3.new(-width / 2, 0, 0)
	a1.Position = Vector3.new(width / 2, 0, 0)
	return tr
end

-- bait: 미끼 Model (PrimaryPart 있음), folder: 이펙트를 넣을 폴더
function DiveFx.new(bait, folder)
	local self = setmetatable({}, DiveFx)
	self.Folder = folder
	self.Root = bait.PrimaryPart
	local root = self.Root

	local center = Instance.new("Attachment")
	center.Name = "DiveCenter"
	center.Parent = root
	-- 거품 (위로 올라감)
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Color = ColorSequence.new(Color3.fromRGB(220, 245, 255))
	bubbles.LightEmission = 0.3
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.5) })
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	bubbles.Lifetime = NumberRange.new(0.5, 1)
	bubbles.Speed = NumberRange.new(4, 9)
	bubbles.SpreadAngle = Vector2.new(35, 35)
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Rate = 0
	bubbles.Parent = center
	self.Bubbles = bubbles
	-- 반짝이 (깊을 때)
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Lifetime = NumberRange.new(0.4, 0.8)
	sparkles.Speed = NumberRange.new(2, 6)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Rate = 0
	sparkles.Parent = center
	self.Sparkles = sparkles

	-- 물살 꼬리 2개 (하얀 꼬리, 빛나는 꼬리)
	self.WhiteTrail = trail(root, Instance.new("Attachment", root), Instance.new("Attachment", root), Color3.new(1, 1, 1), 1.4, 0.35, 0.2)
	self.GlowTrail = trail(root, Instance.new("Attachment", root), Instance.new("Attachment", root), Color3.new(1, 1, 1), 2.6, 0.6, 1)

	local light = Instance.new("PointLight")
	light.Range = 0
	light.Brightness = 2
	light.Shadows = false
	light.Parent = root
	self.Light = light

	self.Orbs = {}
	self.NextRing = 0
	self.Time = 0
	return self
end

-- 미끼 둘레로 퍼지는 고리
function DiveFx:ring(pos, color, size, neon)
	local r = fxPart(self.Folder, Enum.PartType.Cylinder, Vector3.new(0.15, 1.5, 1.5), color, neon)
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	r.Transparency = 0.25
	TweenService:Create(r, TweenInfo.new(0.55, Enum.EasingStyle.Quad), { Size = Vector3.new(0.15, size, size), Transparency = 1 }):Play()
	task.delay(0.6, function()
		r:Destroy()
	end)
end

-- 매 프레임: depth = 지금 깊이, color = 지금 바이옴 색
function DiveFx:Update(depth, dt, color)
	self.Time += dt
	local t = self.Time
	local root = self.Root
	if not root or not root.Parent then
		return
	end
	local pos = root.Position
	local power = math.clamp(depth / 500, 0, 1)
	local deep = depth >= 410
	local c = if deep then rainbow(t) else color

	-- 거품: 처음엔 조금, 깊을수록 많이
	self.Bubbles.Rate = 12 + 90 * power
	-- 하얀 물살 꼬리
	self.WhiteTrail.Enabled = depth >= 30
	-- 빛나는 꼬리 + 빛 + 반짝이
	local glow = depth >= 180
	self.GlowTrail.Enabled = glow
	if glow then
		self.GlowTrail.Color = ColorSequence.new(c)
		self.Light.Color = c
		self.Light.Range = 10 + 10 * power
		self.Sparkles.Color = ColorSequence.new(c)
		self.Sparkles.Rate = 20 + 60 * power
	end

	-- 물결 고리 (깊을수록 크고 자주, 330m 부터는 빛나는 충격파)
	if depth >= 70 and t >= self.NextRing then
		local strong = depth >= 330
		self.NextRing = t + (if strong then 0.16 else 0.3)
		self:ring(pos, if glow then c else Color3.fromRGB(230, 248, 255), 4 + 10 * power, glow)
		if strong then
			self:ring(pos + Vector3.new(0, 1.5, 0), c:Lerp(Color3.new(1, 1, 1), 0.4), 9 + 12 * power, true)
		end
	end

	-- 빙글빙글 빛 구슬 3개
	if depth >= 330 then
		if #self.Orbs == 0 then
			for i = 1, 3 do
				local orb = fxPart(self.Folder, Enum.PartType.Ball, Vector3.one * 0.7, c, true)
				local a0 = Instance.new("Attachment", orb)
				local a1 = Instance.new("Attachment", orb)
				local tr = trail(orb, a0, a1, c, 0.6, 0.35, 1)
				tr.Enabled = true
				self.Orbs[i] = { Part = orb, Trail = tr }
			end
		end
		local radius = 2.2 + 1.5 * power
		local speed = if deep then 14 else 10
		for i, o in self.Orbs do
			local a = t * speed + i * (math.pi * 2 / 3)
			o.Part.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * radius, math.sin(t * 6 + i) * 0.8, math.sin(a) * radius))
			o.Part.Color = if deep then rainbow(t + i * 0.5) else c
			o.Trail.Color = ColorSequence.new(o.Part.Color)
		end
	end
end

-- 내려가기 끝: 이펙트 끄기 (이미 나온 고리/거품은 자연스럽게 사라짐)
function DiveFx:Stop()
	if self.Bubbles then
		self.Bubbles.Rate = 0
		self.Sparkles.Rate = 0
		self.WhiteTrail.Enabled = false
		self.GlowTrail.Enabled = false
		self.Light.Range = 0
	end
	for _, o in self.Orbs do
		o.Part:Destroy()
	end
	self.Orbs = {}
end

function DiveFx:Destroy()
	self:Stop()
end

-- 물에 들어갈 때 첨벙 (power 0~1: 세게 던질수록 크게)
function DiveFx.Splash(folder, pos, power)
	local count = 4 + math.floor(10 * power)
	for _ = 1, count do
		local drop = fxPart(folder, Enum.PartType.Ball, Vector3.one * (0.3 + 0.4 * math.random()), Color3.fromRGB(200, 240, 255), false)
		drop.Transparency = 0.15
		drop.CFrame = CFrame.new(pos)
		local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(1, 0, 0)
		local up = 3 + 7 * power * math.random() + 2
		local goal = pos + dir * (1.5 + 3 * power) + Vector3.new(0, up, 0)
		TweenService:Create(drop, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(goal) }):Play()
		task.delay(0.35, function()
			TweenService:Create(drop, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(goal - Vector3.new(0, up, 0) + dir), Transparency = 1 }):Play()
		end)
		task.delay(0.75, function()
			drop:Destroy()
		end)
	end
	-- 물기둥
	local column = fxPart(folder, Enum.PartType.Cylinder, Vector3.new(1, 1.5, 1.5), Color3.fromRGB(210, 245, 255), false)
	column.Transparency = 0.3
	column.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	local h = 3 + 8 * power
	TweenService:Create(column, TweenInfo.new(0.25), { Size = Vector3.new(h, 2 + power * 2, 2 + power * 2), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.25, function()
		TweenService:Create(column, TweenInfo.new(0.35), { Size = Vector3.new(0.5, 3, 3), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 }):Play()
	end)
	task.delay(0.65, function()
		column:Destroy()
	end)
end

return DiveFx
