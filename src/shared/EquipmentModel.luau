--!nocheck
-- 운동기구 = 아령 (20단계). 업그레이드해도 아령은 그대로이고 디자인(재질·색·효과)만 바뀐다.
--   나무 -> 돌 -> 철 -> 구리 -> 은 -> 금 -> 루비 -> 사파이어 -> 에메랄드 -> 자수정
--   -> 다이아몬드 -> 흑요석 -> 용암 -> 얼음 수정 -> 번개 -> 무지개 -> 네온 -> 은하 -> 별빛 -> 우주
-- 운동할 때 손에 드는 아령도 같은 디자인 (WorkoutAnimator 에서 Styles 사용)
local CollectionService = game:GetService("CollectionService")
local Lego = require(script.Parent.Lego)

local EquipmentModel = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Handle: 손잡이, Weight: 원판, Accent: 원판 테두리·받침대 장식
-- Glow: 테두리가 빛남(네온), Sparkle: 반짝이, Light: 빛, Orbit: 떠다니는 별, Rainbow: 원판마다 다른 색
EquipmentModel.Styles = {
	{ Name = "나무", Handle = rgb(160, 110, 65), Weight = rgb(120, 80, 45), Accent = rgb(90, 60, 35) },
	{ Name = "돌", Handle = rgb(130, 130, 125), Weight = rgb(105, 105, 100), Accent = rgb(80, 80, 78) },
	{ Name = "철", Handle = rgb(160, 165, 175), Weight = rgb(60, 62, 70), Accent = rgb(40, 40, 45) },
	{ Name = "구리", Handle = rgb(200, 120, 70), Weight = rgb(185, 95, 50), Accent = rgb(120, 60, 30) },
	{ Name = "은", Handle = rgb(225, 228, 235), Weight = rgb(190, 195, 205), Accent = rgb(140, 145, 155), Sparkle = true },
	{ Name = "금", Handle = rgb(255, 215, 80), Weight = rgb(245, 185, 30), Accent = rgb(200, 140, 20), Sparkle = true },
	{ Name = "루비", Handle = rgb(240, 230, 230), Weight = rgb(215, 30, 50), Accent = rgb(255, 90, 110), Glow = true, Sparkle = true },
	{ Name = "사파이어", Handle = rgb(230, 235, 245), Weight = rgb(30, 70, 210), Accent = rgb(90, 140, 255), Glow = true, Sparkle = true },
	{ Name = "에메랄드", Handle = rgb(235, 245, 235), Weight = rgb(20, 160, 80), Accent = rgb(90, 255, 150), Glow = true, Sparkle = true },
	{ Name = "자수정", Handle = rgb(240, 230, 250), Weight = rgb(130, 60, 200), Accent = rgb(200, 130, 255), Glow = true, Sparkle = true },
	{ Name = "다이아몬드", Handle = rgb(200, 245, 255), Weight = rgb(150, 230, 255), Accent = rgb(220, 255, 255), Glow = true, Sparkle = true, Light = true, Glass = true },
	{ Name = "흑요석", Handle = rgb(50, 40, 60), Weight = rgb(25, 20, 30), Accent = rgb(170, 70, 255), Glow = true, Sparkle = true, Light = true },
	{ Name = "용암", Handle = rgb(60, 35, 30), Weight = rgb(45, 25, 20), Accent = rgb(255, 100, 20), Glow = true, Sparkle = true, Light = true },
	{ Name = "얼음 수정", Handle = rgb(220, 245, 255), Weight = rgb(170, 225, 255), Accent = rgb(120, 200, 255), Glow = true, Sparkle = true, Light = true, Glass = true },
	{ Name = "번개", Handle = rgb(60, 60, 80), Weight = rgb(255, 230, 40), Accent = rgb(255, 255, 150), Glow = true, Sparkle = true, Light = true },
	{ Name = "무지개", Handle = rgb(255, 255, 255), Weight = rgb(255, 80, 80), Accent = rgb(255, 255, 255), Glow = true, Sparkle = true, Light = true, Rainbow = true },
	{ Name = "네온", Handle = rgb(30, 30, 40), Weight = rgb(255, 60, 200), Accent = rgb(60, 255, 240), Glow = true, Sparkle = true, Light = true },
	{ Name = "은하", Handle = rgb(40, 30, 90), Weight = rgb(30, 20, 80), Accent = rgb(140, 110, 255), Glow = true, Sparkle = true, Light = true, Orbit = true },
	{ Name = "별빛", Handle = rgb(255, 250, 220), Weight = rgb(255, 240, 160), Accent = rgb(255, 255, 255), Glow = true, Sparkle = true, Light = true, Orbit = true },
	{ Name = "우주", Handle = rgb(25, 15, 45), Weight = rgb(110, 40, 220), Accent = rgb(60, 255, 230), Glow = true, Sparkle = true, Light = true, Orbit = true, Rainbow = true },
}

local RAINBOW = { rgb(255, 80, 80), rgb(255, 170, 40), rgb(255, 230, 60), rgb(80, 220, 100), rgb(70, 160, 255), rgb(170, 90, 255) }

function EquipmentModel.StyleOf(level: number)
	level = math.clamp(level, 1, #EquipmentModel.Styles)
	return EquipmentModel.Styles[level], 0.9 + level * 0.03
end

local function newPart(model, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	for k, v in props do
		p[k] = v
	end
	p.Parent = model
	return p
end

local function cylX(model, cf, length, diameter, color)
	return newPart(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(length, diameter, diameter), Color = color, CFrame = cf })
end

-- 아령 하나 (cf 가운데, X 방향이 손잡이). parent 가 Model 이면 거기에 만든다.
-- glowParts 에는 빛나야 하는 파트를 모아 둔다 (레고 재질을 입힌 뒤 Neon 으로 바꿈)
function EquipmentModel.Dumbbell(model, cf: CFrame, style, s: number, glowParts)
	glowParts = glowParts or {}
	local length = 2.4 * s
	cylX(model, cf, length, 0.32 * s, style.Handle)
	for i, side in { -1, 1 } do
		local plateColor = if style.Rainbow then RAINBOW[(i * 2) % #RAINBOW + 1] else style.Weight
		local plate = cylX(model, cf * CFrame.new(side * length * 0.38, 0, 0), 0.45 * s, 1.35 * s, plateColor)
		local plate2 = cylX(model, cf * CFrame.new(side * length * 0.5, 0, 0), 0.3 * s, 1.05 * s, if style.Rainbow then RAINBOW[(i * 2 + 1) % #RAINBOW + 1] else style.Weight)
		local rim = cylX(model, cf * CFrame.new(side * length * 0.38, 0, 0), 0.5 * s, 1.15 * s, style.Accent)
		rim.Size = Vector3.new(0.5 * s, 1.42 * s, 1.42 * s)
		rim.Transparency = 0
		-- 테두리는 원판보다 살짝 크게, 가운데만 보이게 원판을 앞에
		plate.Size = Vector3.new(0.55 * s, 1.35 * s, 1.35 * s)
		if style.Glow then
			table.insert(glowParts, rim)
		end
		if style.Glass then
			plate.Transparency = 0.25
			plate2.Transparency = 0.25
		end
		cylX(model, cf * CFrame.new(side * length * 0.6, 0, 0), 0.12 * s, 0.5 * s, style.Accent)
	end
	return glowParts
end

-- level: 1~20, base: 바닥 가운데 CFrame (앞쪽이 -Z)
function EquipmentModel.Build(level: number, base: CFrame, dim: boolean?)
	local style, s = EquipmentModel.StyleOf(level)
	local model = Instance.new("Model")
	model.Name = "Equipment"
	local glow = {}

	-- 받침 (단계 색 테두리)
	local pad = newPart(model, { Name = "Pad", Size = Vector3.new(11, 0.4, 11), CFrame = base * CFrame.new(0, 0.2, 0), Color = style.Accent:Lerp(Color3.new(0, 0, 0), 0.45) })
	local rim = newPart(model, { Size = Vector3.new(11.6, 0.3, 11.6), CFrame = base * CFrame.new(0, 0.05, 0), Color = style.Accent })
	if style.Glow then
		table.insert(glow, rim)
	end
	-- 아령 거치대 (아령 3개 + 가운데 큰 아령)
	local b = base * CFrame.new(0, 0.4, 0)
	newPart(model, { Size = Vector3.new(8, 0.8, 3) * s, CFrame = b * CFrame.new(0, 2.4 * s, 0), Color = style.Handle:Lerp(style.Accent, 0.5) })
	for _, x in { -3.6, 3.6 } do
		newPart(model, { Size = Vector3.new(0.7, 2.4, 2.6) * s, CFrame = b * CFrame.new(x * s, 1.2 * s, 0), Color = style.Accent:Lerp(Color3.new(0, 0, 0), 0.2) })
	end
	for i = -1, 1 do
		EquipmentModel.Dumbbell(model, b * CFrame.new(i * 2.6 * s, 3.5 * s, 0) * CFrame.Angles(0, math.rad(90), 0), style, s * 0.8, glow)
	end
	-- 위에 떠 있는 큰 대표 아령 (클라이언트가 빙글빙글 돌리고 둥실둥실 띄움 → GymFx)
	local hero = Instance.new("Model")
	hero.Name = "HeroDumbbell"
	hero.Parent = model
	EquipmentModel.Dumbbell(hero, b * CFrame.new(0, 6.2 * s, 0) * CFrame.Angles(0, 0, math.rad(12)), style, s * 1.3, glow)
	hero.PrimaryPart = hero:FindFirstChildWhichIsA("BasePart")
	hero:SetAttribute("Level", level)
	if not dim then
		CollectionService:AddTag(hero, "HeroDumbbell")
	end

	if not dim then
		if style.Sparkle then
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparkle.Color = ColorSequence.new(style.Accent)
			sparkle.Rate = 4 + level
			sparkle.Lifetime = NumberRange.new(0.8, 1.5)
			sparkle.Speed = NumberRange.new(1, 3)
			sparkle.Size = NumberSequence.new(0.5)
			sparkle.SpreadAngle = Vector2.new(60, 60)
			sparkle.Parent = pad
		end
		if style.Light then
			local light = Instance.new("PointLight")
			light.Color = style.Accent
			light.Range = 16
			light.Brightness = 2
			light.Parent = pad
		end
		-- 단계가 오를수록 기구 주변 이펙트가 화려해진다
		if level >= 5 then
			-- 바닥에서 피어오르는 기운
			local rise = Instance.new("ParticleEmitter")
			rise.Name = "Energy"
			rise.LightEmission = 1
			rise.Color = ColorSequence.new(style.Accent, style.Weight)
			rise.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
			rise.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
			rise.Lifetime = NumberRange.new(1, 2)
			rise.Speed = NumberRange.new(2, 4 + level * 0.2)
			rise.EmissionDirection = Enum.NormalId.Top
			rise.SpreadAngle = Vector2.new(15, 15)
			rise.Rate = 2 + level
			rise.Parent = pad
		end
		if level >= 7 then
			-- 받침 둘레의 빛 고리 (돌아감 → GymFx)
			local ring = Instance.new("Model")
			ring.Name = "SpinRing"
			ring.Parent = model
			local n = 16
			for i = 0, n - 1 do
				local a = i / n * math.pi * 2
				local tile = newPart(ring, { Size = Vector3.new(1.1, 0.25, 0.4), CFrame = base * CFrame.new(math.cos(a) * 6.6, 0.4, math.sin(a) * 6.6) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = if style.Rainbow then RAINBOW[i % #RAINBOW + 1] elseif i % 2 == 0 then style.Accent else style.Weight })
				table.insert(glow, tile)
			end
			ring.PrimaryPart = ring:FindFirstChildWhichIsA("BasePart")
			ring:SetAttribute("Center", base.Position)
			CollectionService:AddTag(ring, "SpinRing")
		end
		if style.Orbit then
			local orbit = Instance.new("Model")
			orbit.Name = "Orbit"
			orbit.Parent = model
			for i = 0, 5 do
				local angle = math.rad(i * 60)
				local star = newPart(orbit, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = base * CFrame.new(math.cos(angle) * 5, 9.5, math.sin(angle) * 5), Color = if style.Rainbow then RAINBOW[i % #RAINBOW + 1] else style.Accent })
				table.insert(glow, star)
			end
			orbit.PrimaryPart = orbit:FindFirstChildWhichIsA("BasePart")
			orbit:SetAttribute("Center", base.Position)
			CollectionService:AddTag(orbit, "SpinRing")
		end
	end

	model.PrimaryPart = pad
	Lego.Apply(model)
	for _, p in glow do
		p.Material = Enum.Material.Neon
	end
	if dim then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = math.max(d.Transparency, 0.5)
			end
		end
	end
	return model
end

-- 운동할 때 서는 자리: 아령 거치대 앞에 서서 거치대를 봄 (기구는 +Z 쪽을 보고 있음)
function EquipmentModel.StandCFrame(_level: number, equipCenter: Vector3): CFrame
	local pos = equipCenter + Vector3.new(0, 3, 6.5)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
end

return EquipmentModel
