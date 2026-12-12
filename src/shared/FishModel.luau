--!nocheck
-- 물고기 임시 모델 (레고 블록). 머리는 -Z 방향.
-- 종류(Kind)마다 모양이 다르다: 물고기, 복어, 해마, 상어, 고래, 용, 리바이어던, 크라켄, 아귀, 황새치,
--   장어, 해파리, 문어, 게, 거북, 가오리, 정령, 수호자, 불사조, 심연의 눈
-- 보통 물고기는 이름마다 몸 비율, 무늬(띠, 점, 줄), 꼬리 모양, 등지느러미가 달라서 다 다르게 생겼다.
-- 얕은 곳의 흔한 물고기는 장식 없이 자연스럽고, 깊은 바이옴 + 좋은 등급일수록 (fancyOf)
-- 지느러미 끝 색, 흐르는 꼬리, 등 가시, 뿔, 갑옷, 날개, 후광, 왕관이 하나씩 붙는다 (모두 몸에 붙어 있음).
-- 나중에 진짜 모델로 바꾸려면 ReplicatedStorage.FishModels 폴더에
-- 물고기 이름과 같은 이름의 Model 을 넣으면 그 모델을 쓴다. (PrimaryPart 지정, 머리는 -Z)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Rarities = require(script.Parent.Rarities)
local Baits = require(script.Parent.Baits)
local Lego = require(script.Parent.Lego)

local FishModel = {}

local BLACK = Color3.fromRGB(20, 20, 25)
local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 205, 50)
local RAINBOW = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 230, 60), Color3.fromRGB(80, 220, 100), Color3.fromRGB(70, 160, 255), Color3.fromRGB(170, 90, 255) }

local function darker(c, a)
	return c:Lerp(Color3.new(0, 0, 0), a)
end
local function lighter(c, a)
	return c:Lerp(WHITE, a)
end

-- 파트 만들기. glow = true 면 레고 재질 대신 네온으로 빛남
local function P(model, size: Vector3, cf: CFrame, color: Color3, opts)
	opts = opts or {}
	local p = Instance.new(opts.Wedge and "WedgePart" or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	p.CastShadow = false
	if opts.Shape then
		p.Shape = opts.Shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = opts.Transparency or 0
	if opts.Glow then
		p:SetAttribute("Glow", true)
	end
	if opts.Glass then
		p:SetAttribute("Glass", true)
	end
	if opts.Mat then
		p:SetAttribute("Mat", opts.Mat) -- 금속 갑옷 등 (Lego.Apply 가 재질 적용)
	end
	p.Parent = model
	return p
end

local function ball(model, d: number, cf: CFrame, color, opts)
	opts = opts or {}
	opts.Shape = Enum.PartType.Ball
	return P(model, Vector3.one * d, cf, color, opts)
end

local function eyes(model, s, cf: CFrame, spread: number, size: number?, glow: boolean?)
	size = size or 1
	for _, side in { -1, 1 } do
		P(model, Vector3.new(0.2, 0.38, 0.38) * s * size, cf * CFrame.new(side * spread * s, 0, 0), WHITE)
		P(model, Vector3.new(0.22, 0.2, 0.2) * s * size, cf * CFrame.new(side * spread * s, 0, -0.05 * s), if glow then Color3.fromRGB(255, 60, 60) else BLACK, { Glow = glow })
	end
end

-- 이름마다 정해진 무작위 (같은 물고기는 항상 같은 모양)
local function hashOf(str: string): number
	local h = 7
	for i = 1, #str do
		h = (h * 31 + string.byte(str, i)) % 1000003
	end
	return h
end
local function styleRng(f)
	return Random.new(hashOf(f.BaseId or f.Id or f.Name or "fish"))
end

-- 꾸밈 정도: 깊은 바이옴 + 좋은 등급일수록 크다 (0 = 얕은 곳 흔한 물고기 → 장식 없음, 13 = 끝판왕)
local function fancyOf(f): number
	return (f.Biome - 1) + (f.Rarity - 1) * 0.55
end
FishModel.FancyOf = fancyOf

-- 색 조금 돌리기 (같은 계열의 포인트 색)
local function shiftHue(c: Color3, dh: number, ds: number?, dv: number?)
	local h, sat, v = c:ToHSV()
	return Color3.fromHSV((h + dh) % 1, math.clamp(sat + (ds or 0), 0, 1), math.clamp(v + (dv or 0), 0, 1))
end

-- 지느러미 한 장: root 에 붙어서 dir 방향(로컬 -> CFrame) 으로 뻗는다. 앞 끝이 root 에 딱 붙음
local function finBlade(m, root: CFrame, len: number, wide: number, thick: number, color, opts)
	return P(m, Vector3.new(thick, wide, len), root * CFrame.new(0, 0, len / 2 - thick * 0.5), color, opts)
end

-- 꼬리지느러미. root = 꼬리 자루 끝 (뒤 = +Z). style: fork / fan / lunate / round
local function tailFin(m, c, tip, s, root: CFrame, style: string, height: number, len: number, fancy: number)
	local blades = {}
	local thick = 0.12 * s
	-- 자루와 꼬리를 잇는 뿌리
	P(m, Vector3.new(thick * 1.6, height * 0.35, 0.3 * s), root * CFrame.new(0, 0, 0.1 * s), c)
	if style == "fork" then
		for _, side in { -1, 1 } do
			table.insert(blades, { CFrame.Angles(math.rad(-side * 38), 0, 0), len, height * 0.32 })
		end
		table.insert(blades, { CFrame.new(), len * 0.45, height * 0.3 })
	elseif style == "lunate" then
		for _, side in { -1, 1 } do
			table.insert(blades, { CFrame.Angles(math.rad(-side * 52), 0, 0), len * 1.15, height * 0.2 })
		end
	elseif style == "fan" then
		for k = -2, 2 do
			table.insert(blades, { CFrame.Angles(math.rad(-k * 17), 0, 0), len * (0.85 - math.abs(k) * 0.05), height * 0.26 })
		end
	else -- round
		for k = -1, 1 do
			table.insert(blades, { CFrame.Angles(math.rad(-k * 24), 0, 0), len * 0.8, height * 0.42 })
		end
	end
	for _, b in blades do
		local cf = root * b[1]
		finBlade(m, cf, b[2], b[3], thick, c)
		-- 끝부분 색 (조금 꾸민 물고기부터)
		if fancy >= 2 then
			finBlade(m, cf * CFrame.new(0, 0, b[2] * 0.62), b[2] * 0.4, b[3] * 0.92, thick * 1.1, tip, { Glow = fancy >= 7 })
		end
		-- 흐르는 긴 꼬리 (많이 꾸민 물고기): 꼬리 끝에서 이어서 아래로 살짝 처짐
		if fancy >= 4.5 then
			local tipCf = cf * CFrame.new(0, 0, b[2] - thick) * CFrame.Angles(math.rad(8), 0, 0)
			finBlade(m, tipCf, b[2] * 0.7, b[3] * 0.75, thick * 0.8, tip, { Transparency = 0.25, Glow = fancy >= 8 })
		end
	end
end

-- 옛 꼬리 (다른 종류에서 씀): 꼬리지느러미로 대신
local function tail(model, c, s, z: number, height: number, _fork: number)
	tailFin(model, c, lighter(c, 0.3), s, CFrame.new(0, 0, (z - 0.5) * s), "fork", height * s, 1.1 * s, 0)
end

-- 삼각 지느러미 (WedgePart): 앞쪽이 낮고 뒤쪽이 높다
local function wedgeFin(model, size: Vector3, cf: CFrame, color, glow)
	return P(model, size, cf, color, { Wedge = true, Glow = glow })
end

-------------------------------------------------------------------------------
-- 종류별 모양. 반환: body, info { Head = 머리 위 CFrame, Back = { 등 위 CFrame 들 }, Side = 옆구리 표면 CFrame, Len = 길이 }
-------------------------------------------------------------------------------
local B = {}

-- 보통 물고기: 이름마다 몸 비율, 무늬, 꼬리, 등지느러미가 다르다.
-- 몸은 앞뒤로 5조각 (가운데가 가장 두껍고 끝으로 갈수록 가늘어짐) → 블록이지만 유선형
local SHAPES = {
	{ L = { 2.4, 2.9 }, H = { 1.2, 1.5 }, W = { 0.8, 0.95 } }, -- 보통
	{ L = { 1.9, 2.3 }, H = { 1.7, 2.1 }, W = { 0.6, 0.75 } }, -- 납작하고 높은 원반 (나비고기, 쥐치)
	{ L = { 2.9, 3.4 }, H = { 0.95, 1.15 }, W = { 0.85, 1.0 } }, -- 길쭉한 어뢰 (참치, 고등어)
	{ L = { 2.2, 2.6 }, H = { 1.3, 1.6 }, W = { 0.95, 1.15 } }, -- 통통
}
local PATTERNS = { "none", "bands", "spots", "stripe", "back", "bands", "spots" }
local TAILS = { "fork", "fan", "lunate", "round" }
local DORSALS = { "wedge", "sail", "spiny", "ridge" }

function B.fish(m, c, s, f)
	local rng = styleRng(f)
	local fancy = fancyOf(f)
	local shape = SHAPES[rng:NextInteger(1, #SHAPES)]
	local L = rng:NextNumber(shape.L[1], shape.L[2])
	local H = rng:NextNumber(shape.H[1], shape.H[2])
	local W = rng:NextNumber(shape.W[1], shape.W[2])
	local pattern = PATTERNS[rng:NextInteger(1, #PATTERNS)]
	local tailStyle = TAILS[rng:NextInteger(1, #TAILS)]
	local dorsalStyle = DORSALS[rng:NextInteger(1, #DORSALS)]
	local accent = if rng:NextNumber() < 0.35 then WHITE else shiftHue(c, rng:NextNumber(-0.12, 0.12), -0.05, -0.25)
	local finColor = if rng:NextNumber() < 0.5 then darker(c, 0.18) else shiftHue(c, rng:NextNumber(-0.08, 0.08), 0.05, -0.1)
	local tipColor = if fancy >= 6 then lighter(Rarities.List[f.Rarity].Color, 0.2) else shiftHue(accent, 0, 0.1, 0.1)
	local belly = lighter(c, 0.5)

	-- 몸 5조각 (앞 → 뒤)
	local HF = { 0.62, 0.9, 1, 0.88, 0.58 }
	local WF = { 0.78, 0.96, 1, 0.9, 0.66 }
	local seg = L / 5
	local slices = {}
	local body
	for i = 1, 5 do
		local z = (-L / 2 + seg * (i - 0.5)) * s
		local h, w = H * HF[i] * s, W * WF[i] * s
		local p = P(m, Vector3.new(w, h, seg * 1.04 * s), CFrame.new(0, (i == 1 and -0.04 or 0) * H * s, z), c)
		P(m, Vector3.new(w * 1.02, h * 0.34, seg * 1.02 * s), CFrame.new(0, -h * 0.33, z), belly)
		if pattern == "back" then
			P(m, Vector3.new(w * 1.02, h * 0.3, seg * 1.02 * s), CFrame.new(0, h * 0.35, z), darker(c, 0.3))
		end
		slices[i] = { Z = z, H = h, W = w, Part = p }
		if i == 3 then
			body = p
		end
	end
	-- 주둥이 + 입
	local nose = slices[1]
	P(m, Vector3.new(nose.W * 0.7, nose.H * 0.55, 0.3 * s), CFrame.new(0, -nose.H * 0.1, nose.Z - seg * 0.5 * s - 0.1 * s), c)
	P(m, Vector3.new(nose.W * 0.5, 0.1 * s, 0.12 * s), CFrame.new(0, -nose.H * 0.22, nose.Z - seg * 0.5 * s - 0.24 * s), darker(c, 0.45))
	-- 무늬 (몸 표면에 딱 붙음)
	if pattern == "bands" then
		for _, i in { 2, 4 } do
			local sl = slices[i]
			P(m, Vector3.new(sl.W * 1.04, sl.H * 1.02, 0.22 * s), CFrame.new(0, 0, sl.Z), accent)
			P(m, Vector3.new(sl.W * 1.03, sl.H * 1.01, 0.32 * s), CFrame.new(0, 0, sl.Z), darker(c, 0.5))
		end
	elseif pattern == "spots" then
		for i = 2, 5 do
			local sl = slices[i]
			for _, side in { -1, 1 } do
				for k = 1, 2 do
					local y = rng:NextNumber(-0.15, 0.35) * sl.H
					local z = sl.Z + rng:NextNumber(-0.3, 0.3) * seg * s
					P(m, Vector3.new(0.04 * s, 0.17 * s, 0.17 * s), CFrame.new(side * (sl.W / 2 + 0.01 * s), y, z) * CFrame.Angles(math.rad(45 * (k - 1)), 0, 0), accent)
				end
			end
		end
	elseif pattern == "stripe" then
		for i = 1, 5 do
			local sl = slices[i]
			P(m, Vector3.new(sl.W * 1.03, 0.13 * s, seg * 1.02 * s), CFrame.new(0, sl.H * 0.06, sl.Z), accent)
		end
	end
	-- 꼬리 자루 + 꼬리
	local last = slices[5]
	local pedLen = 0.45 * s
	local pedZ = last.Z + seg * 0.5 * s + pedLen / 2 - 0.05 * s
	P(m, Vector3.new(last.W * 0.6, last.H * 0.55, pedLen), CFrame.new(0, 0, pedZ), c)
	local tailRoot = CFrame.new(0, 0, pedZ + pedLen / 2 - 0.05 * s)
	tailFin(m, finColor, tipColor, s, tailRoot, tailStyle, H * 1.25 * s, (0.9 + H * 0.25) * s * (if fancy >= 4.5 then 1.15 else 1), fancy)

	-- 등지느러미 (몸 위에 딱 붙음)
	local mid = slices[3]
	local topY = mid.H / 2 - 0.06 * s
	if dorsalStyle == "wedge" then
		local h = H * 0.5 * s
		wedgeFin(m, Vector3.new(0.14 * s, h, L * 0.45 * s), CFrame.new(0, topY + h / 2, mid.Z - 0.1 * s), finColor)
	elseif dorsalStyle == "sail" then
		local h = H * 0.85 * s
		wedgeFin(m, Vector3.new(0.12 * s, h, L * 0.55 * s), CFrame.new(0, topY + h / 2, mid.Z + 0.1 * s) * CFrame.Angles(0, math.rad(180), 0), finColor)
		P(m, Vector3.new(0.13 * s, 0.12 * s, L * 0.55 * s), CFrame.new(0, topY + 0.06 * s, mid.Z + 0.1 * s), tipColor)
	elseif dorsalStyle == "spiny" then
		-- 가시 여러 개 + 사이 막
		for k = 0, 4 do
			local sl = slices[2 + math.floor(k / 2)]
			local h = H * (0.75 - math.abs(k - 1.5) * 0.12) * s
			local z = (-L * 0.25 + k * L * 0.13) * s
			P(m, Vector3.new(0.08 * s, h, 0.08 * s), CFrame.new(0, sl.H / 2 - 0.06 * s + h / 2, z) * CFrame.Angles(math.rad(18), 0, 0), darker(finColor, 0.2))
		end
		P(m, Vector3.new(0.06 * s, H * 0.45 * s, L * 0.6 * s), CFrame.new(0, topY + H * 0.2 * s, 0), finColor, { Transparency = 0.3 })
	else -- ridge: 등을 따라 길고 낮게
		for i = 2, 5 do
			local sl = slices[i]
			P(m, Vector3.new(0.12 * s, 0.32 * H * s, seg * 1.02 * s), CFrame.new(0, sl.H / 2 + 0.1 * H * s, sl.Z), finColor)
		end
	end
	-- 뒷지느러미 (배 아래, 뒤쪽)
	local s4 = slices[4]
	wedgeFin(m, Vector3.new(0.12 * s, H * 0.3 * s, seg * 1.2 * s), CFrame.new(0, -s4.H / 2 - H * 0.12 * s, s4.Z) * CFrame.Angles(0, 0, math.rad(180)), finColor)
	-- 가슴지느러미 (옆구리에 뿌리가 붙음)
	local s2 = slices[2]
	for _, side in { -1, 1 } do
		local root = CFrame.new(side * s2.W / 2, -s2.H * 0.12, s2.Z + 0.1 * s) * CFrame.Angles(0, math.rad(side * 35), math.rad(side * 20))
		finBlade(m, root, 0.75 * s, 0.32 * s, 0.08 * s, finColor)
	end
	-- 눈 (머리 옆면)
	local eyeY = nose.H * 0.15
	local eyeScale = math.clamp(H * 0.75, 0.8, 1.3)
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.1 * s, 0.36 * s * eyeScale, 0.36 * s * eyeScale), CFrame.new(side * nose.W / 2, eyeY, nose.Z - 0.05 * s), WHITE)
		P(m, Vector3.new(0.12 * s, 0.2 * s * eyeScale, 0.2 * s * eyeScale), CFrame.new(side * (nose.W / 2 + 0.01 * s), eyeY, nose.Z - 0.1 * s), if fancy >= 9 then Rarities.List[f.Rarity].Color else BLACK, { Glow = fancy >= 9 })
	end

	return body, {
		Head = CFrame.new(0, nose.H / 2, nose.Z),
		Back = { CFrame.new(0, slices[2].H / 2, slices[2].Z), CFrame.new(0, mid.H / 2, mid.Z), CFrame.new(0, slices[4].H / 2, slices[4].Z) },
		Side = CFrame.new(mid.W / 2, 0, 0),
		Len = (L + 0.5) * s,
		Height = mid.H,
		Tail = tailRoot,
	}
end

function B.puffer(m, c, s)
	local body = ball(m, 2.2 * s, CFrame.new(), c)
	ball(m, 1.6 * s, CFrame.new(0, -0.35 * s, -0.2 * s), lighter(c, 0.5))
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local b = (i % 3 - 1) * 0.6
		local dir = Vector3.new(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
		P(m, Vector3.new(0.18, 0.18, 0.7) * s, CFrame.lookAt(dir * 1.15 * s, dir * 3 * s), darker(c, 0.3))
	end
	P(m, Vector3.new(0.18, 0.9, 0.6) * s, CFrame.new(0, 0, 1.3 * s), darker(c, 0.15))
	P(m, Vector3.new(0.5, 0.3, 0.2) * s, CFrame.new(0, -0.2 * s, -1.1 * s), Color3.fromRGB(240, 140, 140))
	eyes(m, s, CFrame.new(0, 0.35 * s, -0.85 * s), 0.55, 1.3)
	return body, { Head = CFrame.new(0, 1.1 * s, -0.3 * s), Back = { CFrame.new(0, 1.1 * s, 0.3 * s) }, Side = CFrame.new(1 * s, 0, 0), Len = 2.2 * s }
end

function B.seahorse(m, c, s)
	local body = P(m, Vector3.new(0.9, 1.4, 1) * s, CFrame.new(0, 0, 0), c)
	P(m, Vector3.new(0.85, 0.9, 1) * s, CFrame.new(0, 1.05 * s, -0.2 * s), c)
	P(m, Vector3.new(0.4, 0.35, 0.9) * s, CFrame.new(0, 1 * s, -0.9 * s), darker(c, 0.1))
	P(m, Vector3.new(0.8, 0.9, 0.8) * s, CFrame.new(0, -0.95 * s, 0.1 * s), c)
	P(m, Vector3.new(0.6, 0.7, 0.6) * s, CFrame.new(0, -1.6 * s, 0.35 * s), darker(c, 0.1))
	P(m, Vector3.new(0.45, 0.45, 0.8) * s, CFrame.new(0, -2 * s, 0.15 * s), darker(c, 0.2))
	P(m, Vector3.new(0.4, 0.4, 0.4) * s, CFrame.new(0, -1.85 * s, -0.25 * s), darker(c, 0.2))
	wedgeFin(m, Vector3.new(0.15, 0.8, 0.6) * s, CFrame.new(0, 0.1 * s, 0.7 * s) * CFrame.Angles(0, math.rad(180), 0), lighter(c, 0.3))
	for i = 0, 2 do
		P(m, Vector3.new(0.2, 0.3, 0.2) * s, CFrame.new(0, (1.6 - i * 0.6) * s, (0.35 + i * 0.12) * s), lighter(c, 0.4))
	end
	eyes(m, s, CFrame.new(0, 1.2 * s, -0.4 * s), 0.45)
	return body, { Head = CFrame.new(0, 1.55 * s, -0.2 * s), Back = { CFrame.new(0, 0.5 * s, 0.55 * s) }, Side = CFrame.new(0.5 * s, 0.3 * s, 0), Len = 2 * s }
end

function B.shark(m, c, s, f)
	local body = P(m, Vector3.new(1.4, 1.6, 4.2) * s, CFrame.new(), c)
	P(m, Vector3.new(1.42, 0.6, 3.6) * s, CFrame.new(0, -0.55 * s, 0), lighter(c, 0.55))
	wedgeFin(m, Vector3.new(1.2, 0.9, 1.2) * s, CFrame.new(0, 0.05 * s, -2.6 * s) * CFrame.Angles(0, math.rad(180), 0), c)
	P(m, Vector3.new(1.0, 0.25, 0.6) * s, CFrame.new(0, -0.45 * s, -2.5 * s), WHITE)
	wedgeFin(m, Vector3.new(0.25, 1.6, 1.6) * s, CFrame.new(0, 1.55 * s, 0.2 * s), darker(c, 0.15))
	P(m, Vector3.new(0.7, 0.8, 1.4) * s, CFrame.new(0, 0, 2.7 * s), c)
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.2, 2, 0.8) * s, CFrame.new(0, side * 0.75 * s, 3.5 * s) * CFrame.Angles(math.rad(side * -35), 0, 0), darker(c, 0.15))
		P(m, Vector3.new(1.6, 0.18, 0.9) * s, CFrame.new(side * 1.3 * s, -0.5 * s, -0.4 * s) * CFrame.Angles(0, math.rad(side * 25), math.rad(side * -15)), darker(c, 0.1))
		for g = 0, 2 do
			P(m, Vector3.new(0.05, 0.7, 0.1) * s, CFrame.new(side * 0.71 * s, 0.05 * s, (-1.2 + g * 0.25) * s), darker(c, 0.4))
		end
	end
	eyes(m, s, CFrame.new(0, 0.35 * s, -1.9 * s), 0.7, 0.9, f.Rarity >= 8)
	return body, { Head = CFrame.new(0, 0.8 * s, -1.8 * s), Back = { CFrame.new(0, 0.8 * s, -1 * s), CFrame.new(0, 0.8 * s, 1.2 * s), CFrame.new(0, 0.6 * s, 2.2 * s) }, Side = CFrame.new(0.7 * s, 0.2 * s, -0.4 * s), Len = 4.2 * s }
end

function B.whale(m, c, s, f)
	local body = P(m, Vector3.new(2.8, 2.6, 5.4) * s, CFrame.new(), c)
	P(m, Vector3.new(2.6, 0.9, 5) * s, CFrame.new(0, -1 * s, -0.2 * s), lighter(c, 0.6))
	P(m, Vector3.new(2.6, 2.2, 1.4) * s, CFrame.new(0, 0, -3.2 * s), c)
	for i = 0, 3 do
		P(m, Vector3.new(2.4, 0.1, 0.12) * s, CFrame.new(0, -1.25 * s, (-2.8 + i * 0.35) * s), darker(c, 0.2))
	end
	P(m, Vector3.new(1.6, 1.5, 2) * s, CFrame.new(0, 0.2 * s, 3.4 * s), c)
	P(m, Vector3.new(1, 1, 1.4) * s, CFrame.new(0, 0.3 * s, 4.8 * s), c)
	for _, side in { -1, 1 } do
		P(m, Vector3.new(2.4, 0.3, 1.4) * s, CFrame.new(side * 1.3 * s, 0.4 * s, 5.6 * s) * CFrame.Angles(0, math.rad(side * -20), 0), darker(c, 0.1))
		P(m, Vector3.new(2, 0.3, 1) * s, CFrame.new(side * 1.9 * s, -0.8 * s, -1.2 * s) * CFrame.Angles(0, math.rad(side * 30), math.rad(side * -20)), darker(c, 0.1))
	end
	wedgeFin(m, Vector3.new(0.3, 0.7, 1) * s, CFrame.new(0, 1.6 * s, 1.5 * s), darker(c, 0.1))
	if string.find(f.Name, "일각", 1, true) then
		P(m, Vector3.new(0.3, 0.3, 4) * s, CFrame.new(0.3 * s, 0.4 * s, -5.6 * s), Color3.fromRGB(245, 240, 220))
	end
	if string.find(f.Name, "범고래", 1, true) then
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.1, 0.6, 1) * s, CFrame.new(side * 1.41 * s, 0.6 * s, -2.4 * s), WHITE)
		end
		wedgeFin(m, Vector3.new(0.3, 2, 1.4) * s, CFrame.new(0, 2.2 * s, 0.6 * s), c)
	end
	eyes(m, s, CFrame.new(0, 0.1 * s, -3.2 * s), 1.32, 1.1, f.Rarity >= 8)
	return body, { Head = CFrame.new(0, 1.3 * s, -2.8 * s), Back = { CFrame.new(0, 1.3 * s, -1.4 * s), CFrame.new(0, 1.3 * s, 0), CFrame.new(0, 1.3 * s, 1.4 * s), CFrame.new(0, 1 * s, 3 * s) }, Side = CFrame.new(1.4 * s, 0.3 * s, -0.5 * s), Len = 6 * s }
end

-- 뱀처럼 긴 몸 (장어, 용, 리바이어던)
local function serpent(m, c, s, segments: number, thick: number, f, opts)
	local body = P(m, Vector3.new(1.1, 1.1, 1.4) * s * thick, CFrame.new(), c)
	local back = {}
	local positions = {}
	for i = 1, segments do
		local w = (1 - i / (segments + 2)) * thick
		local pos = Vector3.new(math.sin(i * 0.9) * 0.6 * s, math.cos(i * 0.7) * 0.25 * s, (0.3 + i * 1.15) * s * thick)
		table.insert(positions, pos)
		P(m, Vector3.new(w, w, 1.3 * thick) * s, CFrame.new(pos), if i % 2 == 0 then c else darker(c, 0.12))
		P(m, Vector3.new(w * 0.95, w * 0.35, 1.2 * thick) * s, CFrame.new(pos + Vector3.new(0, -w * 0.35 * s, 0)), lighter(c, 0.4))
		table.insert(back, CFrame.new(pos + Vector3.new(0, w * 0.5 * s, 0)))
	end
	-- 머리
	local headCf = CFrame.new(0, 0.15 * s * thick, -1.4 * s * thick)
	P(m, Vector3.new(1.25, 1.1, 1.5) * s * thick, headCf, c)
	P(m, Vector3.new(0.9, 0.5, 1.2) * s * thick, headCf * CFrame.new(0, -0.05 * s * thick, -1.1 * s * thick), c)
	P(m, Vector3.new(0.85, 0.35, 1.3) * s * thick, headCf * CFrame.new(0, -0.6 * s * thick, -0.8 * s * thick) * CFrame.Angles(math.rad(-12), 0, 0), lighter(c, 0.35))
	if opts.Teeth then
		for _, x in { -0.3, 0, 0.3 } do
			P(m, Vector3.new(0.12, 0.25, 0.12) * s * thick, headCf * CFrame.new(x * s * thick, -0.38 * s * thick, -1.55 * s * thick), WHITE)
		end
	end
	if opts.Horns then
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.2, 0.2, 1.4) * s * thick, headCf * CFrame.new(side * 0.45 * s * thick, 0.75 * s * thick, 0.4 * s * thick) * CFrame.Angles(math.rad(35), math.rad(side * 15), 0), lighter(c, 0.6))
			-- 수염
			P(m, Vector3.new(0.08, 0.08, 1.6) * s * thick, headCf * CFrame.new(side * 0.55 * s * thick, -0.2 * s * thick, -1.2 * s * thick) * CFrame.Angles(math.rad(10), math.rad(side * 30), 0), lighter(c, 0.5))
		end
	end
	if opts.Mane then
		for i = 1, math.min(segments, 6) do
			wedgeFin(m, Vector3.new(0.15, 0.7, 0.9) * s * thick, CFrame.new(positions[i] + Vector3.new(0, 0.75 * s * thick, 0)), opts.ManeColor or lighter(c, 0.3), opts.ManeGlow)
		end
	end
	if opts.Legs then
		for _, side in { -1, 1 } do
			for _, idx in { 1, math.max(2, segments - 2) } do
				local pos = positions[idx]
				P(m, Vector3.new(0.3, 0.9, 0.3) * s * thick, CFrame.new(pos + Vector3.new(side * 0.6 * s * thick, -0.55 * s * thick, 0)) * CFrame.Angles(0, 0, math.rad(side * 25)), darker(c, 0.15))
			end
		end
	end
	-- 꼬리 지느러미
	local last = positions[#positions]
	P(m, Vector3.new(0.15, 1.2, 1) * s * thick, CFrame.new(last + Vector3.new(0, 0, 0.9 * s * thick)), lighter(c, 0.3), { Glow = opts.ManeGlow })
	eyes(m, s * thick, headCf * CFrame.new(0, 0.3 * s * thick, -0.5 * s * thick), 0.6, 1, opts.GlowEyes or f.Rarity >= 8)
	return body, { Head = headCf * CFrame.new(0, 0.55 * s * thick, 0), Back = back, Side = CFrame.new(0.6 * s * thick, 0, 0), Len = (segments * 1.15 + 3) * s * thick }
end

function B.eel(m, c, s, f)
	return serpent(m, c, s, 5, 0.9, f, { Teeth = f.Rarity >= 5, Mane = true, ManeColor = lighter(c, 0.3) })
end

function B.dragon(m, c, s, f)
	return serpent(m, c, s, 7, 1.05, f, { Teeth = true, Horns = true, Mane = true, Legs = true, ManeColor = lighter(c, 0.45), ManeGlow = f.Rarity >= 9 })
end

function B.leviathan(m, c, s, f)
	local body, info = serpent(m, c, s, 9, 1.25, f, { Teeth = true, Horns = true, Mane = true, ManeColor = darker(c, 0.35), GlowEyes = true, ManeGlow = f.Rarity >= 10 })
	-- 몸 옆 큰 지느러미
	for _, side in { -1, 1 } do
		P(m, Vector3.new(2.6, 0.25, 1.6) * s, CFrame.new(side * 1.8 * s, 0, 2 * s) * CFrame.Angles(0, math.rad(side * -25), math.rad(side * -15)), lighter(c, 0.25))
	end
	return body, info
end

function B.kraken(m, c, s, f)
	local body = P(m, Vector3.new(2.4, 3.2, 2.4) * s, CFrame.new(0, 1.2 * s, 0.4 * s), c)
	P(m, Vector3.new(1.8, 1, 1.8) * s, CFrame.new(0, 3.1 * s, 0.6 * s), darker(c, 0.1))
	P(m, Vector3.new(2.5, 1.2, 2.5) * s, CFrame.new(0, -0.6 * s, 0), lighter(c, 0.15))
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		for k = 1, 4 do
			local w = (0.7 - k * 0.12) * s
			local pos = dir * (1 + k * 0.9) * s + Vector3.new(0, (-1.2 - k * 0.55 + math.sin(k + i) * 0.4) * s, 0)
			P(m, Vector3.new(w, w, 1.1 * s), CFrame.lookAt(pos, pos + dir + Vector3.new(0, -0.4, 0)), if k % 2 == 0 then c else darker(c, 0.15))
			if k == 2 then
				ball(m, 0.25 * s, CFrame.new(pos + Vector3.new(0, -w * 0.5, 0)), lighter(c, 0.6))
			end
		end
	end
	eyes(m, s, CFrame.new(0, 0.6 * s, -0.85 * s), 0.7, 1.6, f.Rarity >= 8)
	return body, { Head = CFrame.new(0, 3.5 * s, 0.6 * s), Back = { CFrame.new(0, 2.8 * s, 1.5 * s) }, Side = CFrame.new(1.2 * s, 1.2 * s, 0), Len = 6 * s }
end

function B.angler(m, c, s, f)
	local body = P(m, Vector3.new(1.8, 1.8, 2.2) * s, CFrame.new(), c)
	P(m, Vector3.new(1.9, 0.8, 1.2) * s, CFrame.new(0, -0.7 * s, -1.2 * s), darker(c, 0.2))
	for _, x in { -0.6, -0.2, 0.2, 0.6 } do
		P(m, Vector3.new(0.14, 0.45, 0.14) * s, CFrame.new(x * s, -0.2 * s, -1.85 * s), WHITE)
		P(m, Vector3.new(0.14, 0.4, 0.14) * s, CFrame.new((x + 0.1) * s, -0.75 * s, -1.85 * s), WHITE)
	end
	-- 머리 위 초롱 (빛나는 미끼)
	P(m, Vector3.new(0.12, 0.12, 1.6) * s, CFrame.new(0, 1.4 * s, -1 * s) * CFrame.Angles(math.rad(-40), 0, 0), darker(c, 0.2))
	local lure = ball(m, 0.55 * s, CFrame.new(0, 1.75 * s, -1.75 * s), Color3.fromRGB(120, 255, 240), { Glow = true })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(120, 255, 240)
	light.Range = 8 * s
	light.Brightness = 2
	light.Parent = lure
	P(m, Vector3.new(0.5, 0.6, 0.6) * s, CFrame.new(0, 0, 1.4 * s), c)
	tail(m, darker(c, 0.2), s, 1.9, 1.4, 20)
	eyes(m, s, CFrame.new(0, 0.5 * s, -0.8 * s), 0.85, 0.8, true)
	return body, { Head = CFrame.new(0, 0.95 * s, -0.6 * s), Back = { CFrame.new(0, 0.95 * s, 0.4 * s) }, Side = CFrame.new(0.9 * s, 0, 0), Len = 3 * s }
end

function B.swordfish(m, c, s, f)
	local body, info = B.fish(m, c, s * 1.1, f)
	P(m, Vector3.new(0.2, 0.2, 3) * s, CFrame.new(0, 0, -3 * s), lighter(c, 0.3))
	wedgeFin(m, Vector3.new(0.18, 2, 2.4) * s, CFrame.new(0, 1.7 * s, -0.2 * s), darker(c, 0.1))
	return body, info
end

function B.jelly(m, c, s, f)
	local body = ball(m, 2.2 * s, CFrame.new(), c, { Transparency = 0.2, Glow = f.Biome >= 5 })
	P(m, Vector3.new(2.3, 0.35, 2.3) * s, CFrame.new(0, -0.45 * s, 0), lighter(c, 0.4), { Transparency = 0.15 })
	ball(m, 1 * s, CFrame.new(0, 0.1 * s, 0), lighter(c, 0.5), { Transparency = 0.1 })
	local count = 6 + math.floor(f.Rarity / 2)
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2
		local len = 2 + (i % 3) * 0.8 + f.Rarity * 0.15
		P(m, Vector3.new(0.16, len, 0.16) * s, CFrame.new(math.cos(a) * 0.7 * s, (-0.6 - len / 2) * s, math.sin(a) * 0.7 * s) * CFrame.Angles(math.sin(i) * 0.2, 0, math.cos(i) * 0.2), lighter(c, 0.3), { Transparency = 0.15 })
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 8 * s
	light.Brightness = 1
	light.Parent = body
	return body, { Head = CFrame.new(0, 1.1 * s, 0), Back = {}, Side = CFrame.new(1 * s, 0, 0), Len = 2.2 * s }
end

function B.octo(m, c, s, f)
	local body = ball(m, 2.2 * s, CFrame.new(0, 0.6 * s, 0.3 * s), c)
	P(m, Vector3.new(1.6, 1, 1.6) * s, CFrame.new(0, 1.5 * s, 0.6 * s), c)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		for k = 1, 2 do
			local pos = Vector3.new(math.cos(a) * (0.6 + k * 0.55) * s, (-0.5 - k * 0.45) * s, math.sin(a) * (0.6 + k * 0.55) * s)
			P(m, Vector3.new(0.35, 0.35, 0.9) * s, CFrame.lookAt(pos, pos + Vector3.new(math.cos(a), -0.6, math.sin(a))), if k == 1 then darker(c, 0.1) else lighter(c, 0.15))
		end
	end
	eyes(m, s, CFrame.new(0, 0.55 * s, -0.75 * s), 0.45, 1.2, f.Rarity >= 8)
	return body, { Head = CFrame.new(0, 2 * s, 0.5 * s), Back = {}, Side = CFrame.new(1 * s, 0.6 * s, 0), Len = 2.5 * s }
end

function B.crab(m, c, s, f)
	local body = P(m, Vector3.new(2.4, 0.9, 1.8) * s, CFrame.new(), c)
	P(m, Vector3.new(2, 0.4, 1.4) * s, CFrame.new(0, 0.6 * s, 0.1 * s), lighter(c, 0.15))
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.35, 0.35, 0.9) * s, CFrame.new(side * 1.2 * s, 0, -1 * s), c)
		P(m, Vector3.new(0.9, 0.7, 0.9) * s, CFrame.new(side * 1.35 * s, 0.15 * s, -1.6 * s), darker(c, 0.1))
		P(m, Vector3.new(0.35, 0.3, 0.7) * s, CFrame.new(side * 1.15 * s, 0.25 * s, -2.1 * s), darker(c, 0.2))
		for i = -1, 1 do
			P(m, Vector3.new(1, 0.22, 0.22) * s, CFrame.new(side * 1.55 * s, -0.4 * s, i * 0.5 * s) * CFrame.Angles(0, 0, math.rad(side * -30)), darker(c, 0.2))
		end
		P(m, Vector3.new(0.15, 0.6, 0.15) * s, CFrame.new(side * 0.4 * s, 0.75 * s, -0.7 * s), c)
		ball(m, 0.35 * s, CFrame.new(side * 0.4 * s, 1.1 * s, -0.7 * s), BLACK)
	end
	if string.find(f.Name, "보물", 1, true) then
		P(m, Vector3.new(1.4, 0.8, 1) * s, CFrame.new(0, 1.2 * s, 0.2 * s), Color3.fromRGB(140, 90, 50))
		P(m, Vector3.new(1.45, 0.2, 1.05) * s, CFrame.new(0, 1.3 * s, 0.2 * s), GOLD)
	end
	return body, { Head = CFrame.new(0, 0.9 * s, -0.4 * s), Back = { CFrame.new(0, 0.9 * s, 0.3 * s) }, Side = CFrame.new(1.2 * s, 0.3 * s, 0), Len = 2.6 * s }
end

function B.turtle(m, c, s, f)
	local body = P(m, Vector3.new(2.4, 0.9, 2.8) * s, CFrame.new(), darker(c, 0.2))
	P(m, Vector3.new(2, 0.6, 2.4) * s, CFrame.new(0, 0.7 * s, 0), c)
	P(m, Vector3.new(1.3, 0.4, 1.6) * s, CFrame.new(0, 1.15 * s, 0), lighter(c, 0.2))
	for _, x in { -0.6, 0.6 } do
		for _, z in { -0.6, 0.6 } do
			P(m, Vector3.new(0.5, 0.1, 0.5) * s, CFrame.new(x * s, 1.38 * s, z * s), darker(c, 0.25))
		end
	end
	P(m, Vector3.new(0.9, 0.8, 1) * s, CFrame.new(0, 0.15 * s, -1.85 * s), lighter(c, 0.35))
	for _, side in { -1, 1 } do
		P(m, Vector3.new(1.6, 0.2, 0.7) * s, CFrame.new(side * 1.5 * s, -0.1 * s, -0.8 * s) * CFrame.Angles(0, math.rad(side * 25), 0), lighter(c, 0.35))
		P(m, Vector3.new(0.9, 0.2, 0.6) * s, CFrame.new(side * 1.2 * s, -0.1 * s, 1.1 * s) * CFrame.Angles(0, math.rad(side * -25), 0), lighter(c, 0.35))
	end
	eyes(m, s, CFrame.new(0, 0.35 * s, -2.1 * s), 0.35)
	return body, { Head = CFrame.new(0, 0.6 * s, -1.8 * s), Back = { CFrame.new(0, 1.4 * s, -0.5 * s), CFrame.new(0, 1.4 * s, 0.5 * s) }, Side = CFrame.new(1.1 * s, 0.4 * s, 0), Len = 3 * s }
end

function B.ray(m, c, s, f)
	local body = P(m, Vector3.new(1.4, 0.5, 2) * s, CFrame.new(), c)
	for _, side in { -1, 1 } do
		P(m, Vector3.new(1.6, 0.3, 1.6) * s, CFrame.new(side * 1 * s, 0, 0.1 * s) * CFrame.Angles(0, math.rad(45), 0), c)
		P(m, Vector3.new(1, 0.25, 1) * s, CFrame.new(side * 1.9 * s, 0.05 * s, 0.3 * s) * CFrame.Angles(0, math.rad(45), math.rad(side * -10)), darker(c, 0.15))
	end
	P(m, Vector3.new(1.2, 0.52, 1.6) * s, CFrame.new(0, -0.02 * s, 0), lighter(c, 0.4))
	P(m, Vector3.new(0.15, 0.15, 3.2) * s, CFrame.new(0, 0, 2.6 * s), darker(c, 0.2))
	for i = 0, 2 do
		P(m, Vector3.new(0.6, 0.1, 0.2) * s, CFrame.new(0, 0.28 * s, (-0.4 + i * 0.4) * s), lighter(c, 0.5))
	end
	eyes(m, s, CFrame.new(0, 0.3 * s, -0.8 * s), 0.35, 1, f.Rarity >= 8)
	return body, { Head = CFrame.new(0, 0.4 * s, -0.7 * s), Back = { CFrame.new(0, 0.4 * s, 0.3 * s) }, Side = CFrame.new(1.4 * s, 0, 0), Len = 4 * s }
end

-- 빛나는 정령: 반투명 몸 + 빛나는 핵 + 물결 지느러미
function B.spirit(m, c, s, f)
	local body, info = B.fish(m, c, s, f)
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			d.Transparency = 0.35
		end
	end
	local core = ball(m, 0.9 * s, CFrame.new(0, 0.1 * s, 0), lighter(c, 0.5), { Glow = true })
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 10 * s
	light.Brightness = 2
	light.Parent = core
	for _, side in { -1, 1 } do
		P(m, Vector3.new(1.6, 0.1, 1.2) * s, CFrame.new(side * 1.2 * s, 0.4 * s, 0.4 * s) * CFrame.Angles(0, 0, math.rad(side * 25)), lighter(c, 0.4), { Glow = true, Transparency = 0.3 })
	end
	return body, info
end

-- 갑옷 수호자: 물고기 + 투구와 갑옷 판
function B.guardian(m, c, s, f)
	local body, info = B.fish(m, c, s * 1.1, f)
	local metal = if string.find(f.Name, "녹슨", 1, true) then Color3.fromRGB(150, 90, 50) else Color3.fromRGB(200, 205, 215)
	P(m, Vector3.new(1.2, 0.5, 1.4) * s, CFrame.new(0, 0.9 * s, -1.1 * s), metal)
	P(m, Vector3.new(0.2, 0.6, 1.2) * s, CFrame.new(0, 1.35 * s, -1.1 * s), Color3.fromRGB(220, 40, 40))
	for i = 0, 2 do
		P(m, Vector3.new(1.16, 1.2, 0.35) * s, CFrame.new(0, 0.1 * s, (-0.2 + i * 0.55) * s), metal)
	end
	return body, info
end

-- 불사조: 불꽃 날개 물고기
function B.phoenix(m, c, s, f)
	local body, info = B.fish(m, c, s * 1.15, f)
	for _, side in { -1, 1 } do
		for k = 0, 2 do
			P(m, Vector3.new(1.4 - k * 0.3, 0.12, 0.5) * s, CFrame.new(side * (1.2 + k * 0.3) * s, (0.5 + k * 0.35) * s, (0.2 + k * 0.35) * s) * CFrame.Angles(0, math.rad(side * -20), math.rad(side * (25 + k * 15))), if k == 0 then Color3.fromRGB(255, 200, 40) elseif k == 1 then Color3.fromRGB(255, 120, 30) else Color3.fromRGB(255, 60, 20), { Glow = true })
		end
	end
	for k = 0, 2 do
		P(m, Vector3.new(0.12, 0.5, 1.4) * s, CFrame.new((k - 1) * 0.25 * s, (k - 1) * 0.3 * s, 2.6 * s) * CFrame.Angles(math.rad((k - 1) * 20), 0, 0), Color3.fromRGB(255, 150 - k * 40, 30), { Glow = true })
	end
	return body, info
end

-- 심연의 눈: 거대한 눈알 + 촉수
function B.eye(m, c, s, f)
	local body = ball(m, 3 * s, CFrame.new(), Color3.fromRGB(235, 230, 225))
	ball(m, 1.6 * s, CFrame.new(0, 0, -0.85 * s), c, { Glow = true })
	ball(m, 0.8 * s, CFrame.new(0, 0, -1.45 * s), BLACK)
	for i = 0, 3 do
		P(m, Vector3.new(2.6, 0.06, 0.06) * s, CFrame.new(0, (i - 1.5) * 0.5 * s, -0.9 * s) * CFrame.Angles(0, math.rad(20 + i * 15), math.rad(i * 30)), Color3.fromRGB(200, 60, 60))
	end
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local dir = Vector3.new(math.cos(a), math.sin(a), 0.9).Unit
		for k = 1, 3 do
			local pos = dir * (1.4 + k * 0.7) * s
			P(m, Vector3.new(0.4 - k * 0.08, 0.4 - k * 0.08, 0.9) * s, CFrame.lookAt(pos, pos + dir), darker(c, 0.4))
		end
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 12 * s
	light.Brightness = 2
	light.Parent = body
	return body, { Head = CFrame.new(0, 1.5 * s, 0), Back = { CFrame.new(0, 1.4 * s, 0.5 * s) }, Side = CFrame.new(1.5 * s, 0, 0), Len = 3 * s }
end

-------------------------------------------------------------------------------
-- 바이옴 장식 (깊을수록 화려하게)
-------------------------------------------------------------------------------
local function addLight(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
	return l
end

local function biomeAccent(m, f, s, info)
	if fancyOf(f) < 3.5 or #info.Back == 0 then
		return
	end
	local biome = f.Biome
	for i, cf in info.Back do
		if i % 2 == 1 then
			if biome == 2 then -- 해초 숲: 해초 가닥
				P(m, Vector3.new(0.15, 0.9, 0.15) * s, cf * CFrame.new(0, 0.45 * s, 0), Color3.fromRGB(60, 170, 70))
			elseif biome == 3 then -- 난파선: 따개비, 동전
				ball(m, 0.35 * s, cf * CFrame.new(0.2 * s, 0.1 * s, 0), Color3.fromRGB(180, 170, 150))
			elseif biome == 4 then -- 얼음: 얼음 결정
				P(m, Vector3.new(0.35, 1.1, 0.35) * s, cf * CFrame.new(0, 0.5 * s, 0) * CFrame.Angles(0, math.rad(45), math.rad(12)), Color3.fromRGB(190, 240, 255), { Glass = true, Transparency = 0.2 })
			elseif biome == 5 then -- 해파리 동굴: 빛 점
				ball(m, 0.35 * s, cf * CFrame.new(0, 0.15 * s, 0), Color3.fromRGB(120, 255, 230), { Glow = true })
			elseif biome == 6 then -- 심해: 빛나는 점선
				ball(m, 0.25 * s, cf * CFrame.new(0, 0.1 * s, 0), Color3.fromRGB(80, 220, 255), { Glow = true })
			elseif biome == 7 then -- 용암: 불꽃
				P(m, Vector3.new(0.3, 0.9, 0.3) * s, cf * CFrame.new(0, 0.4 * s, 0), Color3.fromRGB(255, 110, 20), { Glow = true })
			elseif biome == 8 then -- 잃어버린 도시: 금 장식
				P(m, Vector3.new(0.6, 0.3, 0.6) * s, cf * CFrame.new(0, 0.1 * s, 0), GOLD)
			end
		end
	end
	if biome == 7 then
		-- 용암 갈라짐 줄무늬
		P(m, Vector3.new(0.1, 0.1, info.Len * 0.6), info.Side * CFrame.new(0.05 * s, 0, 0), Color3.fromRGB(255, 90, 20), { Glow = true })
	elseif biome == 5 then
		P(m, Vector3.new(0.08, 0.08, info.Len * 0.6), info.Side * CFrame.new(0.05 * s, 0, 0), Color3.fromRGB(150, 255, 240), { Glow = true })
	elseif biome == 8 and f.Rarity >= 5 then
		P(m, Vector3.new(0.12, 0.4, info.Len * 0.4), info.Side * CFrame.new(0.06 * s, 0, 0), GOLD)
	end
end

-------------------------------------------------------------------------------
-- 꾸밈 장식: 얕은 곳의 흔한 물고기는 아무것도 없이 자연스럽게,
-- 깊은 바이옴 + 좋은 등급일수록 (fancyOf) 하나씩 더 붙어서 멋있어진다.
-- 장식은 모두 몸 표면(머리 위, 등, 옆구리)에 뿌리가 붙어 있다 (둥둥 떠다니지 않음).
--   2~   : 지느러미 끝 색 (꼬리지느러미 안에서)
--   3~   : 은은한 반짝이
--   4.5~ : 길게 흐르는 꼬리 (꼬리지느러미 안에서)
--   5~   : 등 가시, 빛
--   6~   : 머리 뿔
--   7~   : 오라, 지느러미 끝이 빛남
--   8~   : 금속 갑옷 (머리, 옆구리)
--   9~   : 깃털 날개, 빛나는 눈
--   10~  : 후광 (머리 위 빛 고리), 반짝이
--   11~  : 왕관, 불꽃 (천상 등급 이상)
--   무한 : 모든 장식이 무지개
-------------------------------------------------------------------------------
local function rarityOrnaments(m, f, s, info, c, body)
	local r = f.Rarity
	local fancy = fancyOf(f)
	local rc = Rarities.List[r].Color
	local rainbow = r >= 12
	local function colorAt(i)
		return if rainbow then RAINBOW[(i - 1) % #RAINBOW + 1] else rc
	end
	local head = info.Head
	local sideX = math.abs(info.Side.Position.X)
	local sideY = info.Side.Position.Y
	local _, size = m:GetBoundingBox()
	local H = info.Height or size.Y * 0.6

	if fancy >= 3 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "Shimmer"
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(rc)
		sparkle.LightEmission = 0.8
		sparkle.Rate = 2 + fancy
		sparkle.Lifetime = NumberRange.new(0.5, 1)
		sparkle.Speed = NumberRange.new(0.3, 1)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + s * 0.08), NumberSequenceKeypoint.new(1, 0) })
		sparkle.Parent = body
	end

	-- 등 가시: 등 표면에서 자라남 (깊을수록 크리스탈)
	if fancy >= 5 then
		for i, cf in info.Back do
			local h = (0.5 + fancy * 0.06) * s
			local crystal = fancy >= 8
			P(m, Vector3.new(0.26 * s, h, 0.26 * s), cf * CFrame.new(0, h * 0.42, 0) * CFrame.Angles(math.rad(-15), math.rad(45), 0), if crystal then colorAt(i) else darker(c, 0.3), { Glass = crystal, Transparency = if crystal then 0.15 else 0 })
			if crystal then
				P(m, Vector3.new(0.1 * s, h * 0.8, 0.1 * s), cf * CFrame.new(0, h * 0.42, 0) * CFrame.Angles(math.rad(-15), 0, 0), lighter(colorAt(i), 0.5), { Glow = true })
			end
		end
		if not body:FindFirstChildOfClass("PointLight") then
			addLight(body, rc, 8 + s * 2, 1 + fancy * 0.1)
		end
	end

	-- 머리 뿔: 머리 위에서 뒤로 휘어짐
	if fancy >= 6 then
		for _, side in { -1, 1 } do
			local cf = head * CFrame.new(side * 0.22 * s, -0.05 * s, 0.05 * s) * CFrame.Angles(math.rad(40), math.rad(side * 18), 0)
			for seg = 1, 3 do
				local len = (0.35 + fancy * 0.02) * s
				local t = (0.24 - seg * 0.05) * s
				P(m, Vector3.new(t, t, len), cf * CFrame.new(0, 0, len / 2), if seg == 3 then lighter(rc, 0.4) else lighter(c, 0.7), { Glow = seg == 3 and fancy >= 8 })
				cf = cf * CFrame.new(0, 0, len * 0.9) * CFrame.Angles(math.rad(-22), 0, 0)
			end
		end
	end

	if fancy >= 7 then
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "Aura"
		aura.LightEmission = 1
		aura.Color = if rainbow then ColorSequence.new({ ColorSequenceKeypoint.new(0, RAINBOW[1]), ColorSequenceKeypoint.new(0.33, RAINBOW[3]), ColorSequenceKeypoint.new(0.66, RAINBOW[5]), ColorSequenceKeypoint.new(1, RAINBOW[6]) }) else ColorSequence.new(rc)
		aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * s), NumberSequenceKeypoint.new(1, 0) })
		aura.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		aura.Lifetime = NumberRange.new(0.8, 1.6)
		aura.Speed = NumberRange.new(0.3, 1.2)
		aura.SpreadAngle = Vector2.new(180, 180)
		aura.Rate = 3 + (fancy - 7) * 3
		aura.Parent = body
	end

	-- 금속 갑옷: 머리 위 판 + 옆구리 판 (몸에 딱 붙음)
	if fancy >= 8 then
		local metal = if f.Biome == 8 or fancy >= 11 then GOLD else Color3.fromRGB(190, 195, 210)
		P(m, Vector3.new(sideX * 1.6, 0.16 * s, 0.8 * s), head * CFrame.new(0, 0.04 * s, 0.1 * s), metal, { Mat = "Foil" })
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.08 * s, H * 0.55, 0.6 * s), CFrame.new(side * (sideX + 0.03 * s), sideY + H * 0.05, -info.Len * 0.18), metal, { Mat = "Foil" })
			P(m, Vector3.new(0.09 * s, H * 0.12, 0.62 * s), CFrame.new(side * (sideX + 0.04 * s), sideY + H * 0.28, -info.Len * 0.18), colorAt(side + 2), { Glow = true })
		end
	end

	-- 깃털 날개: 옆구리 표면에 뿌리
	if fancy >= 9 then
		local wingScale = 0.8 + (fancy - 9) * 0.15
		for _, side in { -1, 1 } do
			local root = CFrame.new(side * sideX * 0.9, sideY + H * 0.25, -info.Len * 0.05)
			for layer = 0, 1 do
				for k = 0, 4 do
					local len = (1.2 + k * 0.3 - layer * 0.3) * s * wingScale
					local cf = root * CFrame.Angles(0, 0, side * math.rad(18 + k * 13 + layer * 6)) * CFrame.Angles(math.rad(-6 + k * 6), 0, 0)
					local color = if layer == 0 then WHITE else colorAt(k + 1)
					P(m, Vector3.new(len, 0.06 * s, (0.4 - layer * 0.08) * s), cf * CFrame.new(side * len / 2, layer * 0.07 * s, layer * 0.12 * s), color, { Glow = layer == 1 and fancy >= 10, Transparency = layer * 0.1 })
				end
			end
		end
	end

	-- 후광: 머리 위의 빛 고리 (신비한 빛이라 떠 있어도 됨)
	if fancy >= 10 then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			P(m, Vector3.new(0.2, 0.08, 0.36) * s, head * CFrame.new(math.cos(a) * 0.6 * s, 0.9 * s, math.sin(a) * 0.6 * s) * CFrame.Angles(0, -a, 0), if rainbow then colorAt(i) else Color3.fromRGB(255, 245, 180), { Glow = true })
		end
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rc
		sparkles.Parent = body
	end

	-- 왕관 (머리 위에 얹음) + 불꽃
	if fancy >= 11 then
		P(m, Vector3.new(0.9 * s, 0.14 * s, 0.7 * s), head * CFrame.new(0, 0.07 * s, -0.05 * s), GOLD, { Mat = "Foil" })
		for i = 0, 4 do
			local a = (i - 2) * 0.4
			wedgeFin(m, Vector3.new(0.1 * s, (0.35 + (if i == 2 then 0.2 else 0)) * s, 0.22 * s), head * CFrame.new(math.sin(a) * 0.4 * s, 0.3 * s + (if i == 2 then 0.1 * s else 0), -math.cos(a) * 0.25 * s) * CFrame.Angles(0, a, 0), GOLD, false)
		end
		ball(m, 0.2 * s, head * CFrame.new(0, 0.2 * s, -0.42 * s), colorAt(3), { Glow = true })
		if r >= 10 then
			local fire = Instance.new("Fire")
			fire.Color = rc
			fire.SecondaryColor = lighter(rc, 0.6)
			fire.Size = 2 + s * 1.2
			fire.Heat = 5
			fire.Parent = body
		end
	end

	-- 바이옴 특별 효과 (깊고 좋은 물고기)
	if fancy >= 8 then
		if f.Biome == 7 and fancy < 11 then
			local fire = Instance.new("Fire")
			fire.Color = Color3.fromRGB(255, 120, 30)
			fire.SecondaryColor = Color3.fromRGB(255, 220, 80)
			fire.Size = 1.5 + s
			fire.Heat = 4
			fire.Parent = body
		elseif f.Biome == 4 and fancy < 11 then
			-- 얼음 왕관 (머리 위에 박힘)
			for i = 0, 5 do
				local a = i / 6 * math.pi * 2
				P(m, Vector3.new(0.22, 0.8, 0.22) * s, head * CFrame.new(math.cos(a) * 0.35 * s, 0.32 * s, math.sin(a) * 0.35 * s) * CFrame.Angles(math.cos(a) * 0.3, 0, math.sin(a) * 0.3), Color3.fromRGB(200, 245, 255), { Glass = true, Transparency = 0.1 })
			end
		elseif f.Biome == 6 then
			local smoke = Instance.new("Smoke")
			smoke.Color = Color3.fromRGB(40, 20, 70)
			smoke.Opacity = 0.15
			smoke.RiseVelocity = 1
			smoke.Size = 1 + s
			smoke.Parent = body
		end
	end
end

-------------------------------------------------------------------------------
-- 색 특성 모습
--   금: 노랑 + 진한 노랑 금속          다이아: 하늘색 + 파랑 보석       에메랄드: 연두 + 초록 보석
--   다크: 보라색 + 보라 기운 이펙트    빛: 네온 노랑 + 네온 하양 + 빛    무지개: 빨주노초파남보 순서대로 빛이 흐름
--   천상: 하얀 빛 몸 + 날개 + 머리 위 노란 링 + 빛
-------------------------------------------------------------------------------
local ROYGBIV = {
	Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 230, 0), Color3.fromRGB(40, 220, 60),
	Color3.fromRGB(30, 110, 255), Color3.fromRGB(40, 40, 170), Color3.fromRGB(150, 40, 220),
}
FishModel.ROYGBIV = ROYGBIV

local function emitter(parent, color: ColorSequence, rate, size, speed, lifetime)
	local e = Instance.new("ParticleEmitter")
	e.Name = "MutationFx"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	e.Color = color
	e.Rate = rate
	e.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = parent
	return e
end


-- 천상 특성: 하얀 깃털 날개 + 머리 위 노란 링
local function celestialWings(m, s, info)
	local boxCf, size = m:GetBoundingBox()
	local ctr = boxCf.Position
	local sideX = math.max(math.abs(info.Side.Position.X), size.X * 0.35)
	for _, side in { -1, 1 } do
		local root = CFrame.new(side * sideX, ctr.Y + size.Y * 0.25, -info.Len * 0.05)
		for layer = 0, 1 do
			for k = 0, 5 do
				local len = (1.6 + k * 0.4 - layer * 0.4) * s
				local cf = root * CFrame.Angles(0, 0, side * math.rad(20 + k * 13 + layer * 5)) * CFrame.Angles(math.rad(-6 + k * 5), 0, 0)
				local feather = P(m, Vector3.new(len, 0.07 * s, (0.5 - layer * 0.1) * s), cf * CFrame.new(side * len / 2, layer * 0.1 * s, layer * 0.12 * s), if layer == 0 then WHITE else Color3.fromRGB(255, 240, 170))
				feather:SetAttribute("NoMutate", true)
				feather.Material = if layer == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
	end
	-- 노란 링 (후광)
	local head = info.Head
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local tile = P(m, Vector3.new(0.2, 0.14, 0.42) * s, head * CFrame.new(math.cos(a) * 0.85 * s, 1.3 * s, math.sin(a) * 0.85 * s) * CFrame.Angles(0, -a, 0), Color3.fromRGB(255, 220, 40))
		tile:SetAttribute("NoMutate", true)
		tile.Material = Enum.Material.Neon
	end
end

local function applyMutation(model, body, mutationId, s, info)
	if mutationId == "Celestial" then
		celestialWings(model, s, info)
	end
	local _, size = model:GetBoundingBox()
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Color ~= BLACK and d.Color ~= WHITE and not d:GetAttribute("NoMutate") then
			table.insert(parts, d)
		end
	end
	for i, d in parts do
		local alt = i % 2 == 0
		local neon = d.Material == Enum.Material.Neon
		if mutationId == "Gold" then
			d.Color = if alt then Color3.fromRGB(255, 215, 30) else Color3.fromRGB(205, 150, 0)
			d.Material = if neon then Enum.Material.Neon else Enum.Material.Foil
		elseif mutationId == "Diamond" then
			d.Color = if alt then Color3.fromRGB(140, 215, 255) else Color3.fromRGB(30, 110, 255)
			if not neon then
				d.Material = Enum.Material.Glass
				d.Transparency = math.max(d.Transparency, 0.2)
			end
		elseif mutationId == "Emerald" then
			d.Color = if alt then Color3.fromRGB(160, 255, 80) else Color3.fromRGB(20, 170, 60)
			if not neon then
				d.Material = Enum.Material.Glass
				d.Transparency = math.max(d.Transparency, 0.1)
			end
		elseif mutationId == "Dark" then
			if neon then
				d.Color = Color3.fromRGB(190, 70, 255)
			else
				d.Color = if alt then Color3.fromRGB(95, 35, 150) else Color3.fromRGB(50, 15, 85)
				d.Material = Enum.Material.SmoothPlastic
			end
		elseif mutationId == "Light" then
			d.Color = if alt then Color3.fromRGB(255, 240, 70) else Color3.fromRGB(255, 255, 245)
			d.Material = Enum.Material.Neon
		elseif mutationId == "Rainbow" then
			-- 머리에서 꼬리 방향으로 빨주노초파남보 (화면에서 순서대로 흐르게 RainbowIndex 저장)
			local z = d.Position.Z
			local band = math.clamp(math.floor((z + size.Z / 2) / math.max(0.01, size.Z) * 7), 0, 6)
			d:SetAttribute("RainbowIndex", band)
			d.Color = ROYGBIV[band + 1]
			d.Material = Enum.Material.Neon
		elseif mutationId == "Celestial" then
			if not neon then
				d.Color = if alt then Color3.fromRGB(255, 250, 235) else Color3.fromRGB(255, 230, 150)
				d.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	-- 이펙트
	if mutationId == "Gold" then
		emitter(body, ColorSequence.new(Color3.fromRGB(255, 215, 40)), 6, 0.35 * s, 1.5, 1)
	elseif mutationId == "Diamond" then
		emitter(body, ColorSequence.new(Color3.fromRGB(170, 230, 255)), 8, 0.35 * s, 1.5, 1)
	elseif mutationId == "Emerald" then
		emitter(body, ColorSequence.new(Color3.fromRGB(120, 255, 120)), 8, 0.35 * s, 1.5, 1)
	elseif mutationId == "Dark" then
		-- 보라 기운: 몸에서 피어오르는 보라 연기 + 보라 빛가루
		local aura = emitter(body, ColorSequence.new(Color3.fromRGB(150, 50, 255), Color3.fromRGB(60, 10, 110)), 18, 1.1 * s, 1.2, 1.6)
		aura.LightEmission = 0.6
		aura.Acceleration = Vector3.new(0, 2, 0)
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(110, 30, 170)
		smoke.Opacity = 0.25
		smoke.RiseVelocity = 1.5
		smoke.Size = 1 + s
		smoke.Parent = body
		addLight(body, Color3.fromRGB(160, 60, 255), 10, 1.5)
	elseif mutationId == "Light" then
		emitter(body, ColorSequence.new(Color3.fromRGB(255, 250, 200), Color3.fromRGB(255, 255, 255)), 20, 0.5 * s, 2.5, 1)
		addLight(body, Color3.fromRGB(255, 245, 190), 16, 3)
	elseif mutationId == "Rainbow" then
		local kps = {}
		for i, c in ROYGBIV do
			table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#ROYGBIV - 1), c))
		end
		emitter(body, ColorSequence.new(kps), 16, 0.45 * s, 2, 1.2)
		addLight(body, Color3.fromRGB(255, 180, 220), 14, 2)
		CollectionService:AddTag(model, "RainbowFish")
	elseif mutationId == "Celestial" then
		emitter(body, ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 255, 255)), 22, 0.5 * s, 2, 1.4)
		addLight(body, Color3.fromRGB(255, 235, 160), 18, 3)
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 230, 120)
		sparkles.Parent = body
	end
end

function FishModel.Build(fish, showLabel: boolean?)
	local rarity = Rarities.List[fish.Rarity]
	local scale = fish.Scale

	local custom = ReplicatedStorage:FindFirstChild("FishModels")
	custom = custom and custom:FindFirstChild(fish.Name)
	local model
	if custom and custom:IsA("Model") and custom.PrimaryPart then
		model = custom:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
	else
		model = Instance.new("Model")
		local builder = B[fish.Kind] or B.fish
		local body, info = builder(model, fish.Color, scale, fish)
		biomeAccent(model, fish, scale, info)
		rarityOrnaments(model, fish, scale, info, fish.Color, body)
		model.PrimaryPart = body
		Lego.Apply(model)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				if d:GetAttribute("Glow") then
					d.Material = Enum.Material.Neon
				elseif d:GetAttribute("Glass") then
					d.Material = Enum.Material.Glass
				end
			end
		end
		if fish.Mutation then
			applyMutation(model, body, fish.Mutation, scale, info)
		end
	end

	model.Name = fish.Name
	model:SetAttribute("FishId", fish.Id)

	if showLabel ~= false then
		local primary = model.PrimaryPart
		local _, size = model:GetBoundingBox()
		local bb = Instance.new("BillboardGui")
		bb.Name = "Label"
		bb.Size = UDim2.fromOffset(150, 40)
		bb.StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 1, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 150
		bb.Parent = primary
		local nameLabel = Instance.new("TextLabel")
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
		nameLabel.Font = Enum.Font.FredokaOne
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextStrokeTransparency = 0.3
		nameLabel.Text = fish.Name
		nameLabel.Parent = bb
		local rarityLabel = nameLabel:Clone()
		rarityLabel.Name = "Rarity"
		rarityLabel.Position = UDim2.new(0, 0, 0.55, 0)
		rarityLabel.Size = UDim2.new(1, 0, 0.45, 0)
		rarityLabel.TextColor3 = rarity.Color
		rarityLabel.Text = rarity.Name
		rarityLabel.Parent = bb
	end

	return model
end

-------------------------------------------------------------------------------
-- 미끼 모델 (미끼 모양 Style 마다 다름). Model 을 돌려준다 (PrimaryPart = 가운데)
-------------------------------------------------------------------------------
local BAIT_BUILD = {}

function BAIT_BUILD.worm(m, c, s, glow, col)
	local core
	for i = 0, 5 do
		local p = P(m, Vector3.new(0.38, 0.38, 0.45) * s, CFrame.new(math.sin(i * 1.2) * 0.25 * s, math.cos(i * 0.9) * 0.15 * s, (i - 2.5) * 0.38 * s), col(i, if i % 2 == 0 then c else darker(c, 0.15)), { Glow = glow and i % 2 == 0 })
		if i == 3 then
			core = p
		end
	end
	P(m, Vector3.new(0.43, 0.43, 0.15) * s, CFrame.new(0, 0, -0.3 * s), lighter(c, 0.3))
	return core
end

function BAIT_BUILD.dough(m, c, s)
	local core = ball(m, 0.9 * s, CFrame.new(), c)
	ball(m, 0.55 * s, CFrame.new(0.3 * s, 0.25 * s, 0.1 * s), lighter(c, 0.2))
	ball(m, 0.5 * s, CFrame.new(-0.3 * s, -0.15 * s, 0.2 * s), darker(c, 0.08))
	return core
end

function BAIT_BUILD.corn(m, c, s)
	local core = P(m, Vector3.new(0.5, 0.5, 0.5) * s, CFrame.new(), c)
	for i = 0, 2 do
		P(m, Vector3.new(0.45, 0.45, 0.45) * s, CFrame.new((i - 1) * 0.5 * s, 0.1 * s * (i % 2), 0.35 * s) * CFrame.Angles(0, i, 0), lighter(c, 0.1 * i))
	end
	return core
end

function BAIT_BUILD.shrimp(m, c, s, glow, col)
	local core
	for i = 0, 4 do
		local p = P(m, Vector3.new(0.6 - i * 0.07, 0.55 - i * 0.06, 0.4) * s, CFrame.new(0, -i * i * 0.04 * s, (i - 2) * 0.35 * s) * CFrame.Angles(math.rad(-i * 12), 0, 0), col(i, if i % 2 == 0 then c else lighter(c, 0.25)), { Glow = glow })
		if i == 2 then
			core = p
		end
	end
	P(m, Vector3.new(0.6, 0.1, 0.35) * s, CFrame.new(0, -0.7 * s, 0.9 * s) * CFrame.Angles(math.rad(-60), 0, 0), lighter(c, 0.2))
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.04, 0.04, 1.2) * s, CFrame.new(side * 0.15 * s, 0.2 * s, -1.3 * s) * CFrame.Angles(math.rad(20), math.rad(side * 15), 0), darker(c, 0.2))
		ball(m, 0.14 * s, CFrame.new(side * 0.18 * s, 0.25 * s, -0.75 * s), BLACK)
	end
	return core
end

function BAIT_BUILD.bug(m, c, s)
	local core = P(m, Vector3.new(0.45, 0.4, 0.9) * s, CFrame.new(), c)
	ball(m, 0.4 * s, CFrame.new(0, 0.05 * s, -0.55 * s), darker(c, 0.2))
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.06, 0.6, 0.06) * s, CFrame.new(side * 0.3 * s, -0.1 * s, 0.25 * s) * CFrame.Angles(math.rad(-40), 0, math.rad(side * 30)), darker(c, 0.3))
		P(m, Vector3.new(0.03, 0.03, 0.8) * s, CFrame.new(side * 0.1 * s, 0.2 * s, -1 * s) * CFrame.Angles(math.rad(25), math.rad(side * 20), 0), darker(c, 0.3))
		P(m, Vector3.new(0.05, 0.25, 0.7) * s, CFrame.new(side * 0.2 * s, 0.2 * s, 0.1 * s), lighter(c, 0.2), { Transparency = 0.3 })
	end
	return core
end

function BAIT_BUILD.roe(m, c, s, glow, col)
	local core = ball(m, 0.4 * s, CFrame.new(), c, { Glow = glow })
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		ball(m, 0.36 * s, CFrame.new(math.cos(a) * 0.32 * s, math.sin(i * 1.7) * 0.15 * s, math.sin(a) * 0.32 * s), col(i, lighter(c, 0.15)), { Transparency = 0.15, Glow = glow and i % 2 == 0 })
	end
	return core
end

function BAIT_BUILD.squid(m, c, s)
	local core = P(m, Vector3.new(0.6, 0.6, 1) * s, CFrame.new(), c)
	wedgeFin(m, Vector3.new(0.1, 0.4, 0.5) * s, CFrame.new(0, 0.3 * s, 0.3 * s), lighter(c, 0.2))
	for i = 0, 3 do
		P(m, Vector3.new(0.1, 0.1, 0.7) * s, CFrame.new((i - 1.5) * 0.14 * s, -0.1 * s, -0.8 * s) * CFrame.Angles(math.rad(-10 + i * 6), 0, 0), lighter(c, 0.3))
	end
	return core
end

function BAIT_BUILD.minnow(m, c, s, glow)
	local core = P(m, Vector3.new(0.4, 0.55, 1.1) * s, CFrame.new(), c, { Glow = glow })
	P(m, Vector3.new(0.42, 0.2, 0.9) * s, CFrame.new(0, -0.2 * s, 0.05 * s), lighter(c, 0.5))
	P(m, Vector3.new(0.3, 0.4, 0.3) * s, CFrame.new(0, 0, -0.65 * s), c)
	P(m, Vector3.new(0.35, 0.08, 0.4) * s, CFrame.new(0, -0.15 * s, -0.95 * s) * CFrame.Angles(math.rad(25), 0, 0), Color3.fromRGB(240, 240, 250), { Transparency = 0.3 })
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.06, 0.4, 0.45) * s, CFrame.new(0, side * 0.15 * s, 0.75 * s) * CFrame.Angles(math.rad(-side * 30), 0, 0), darker(c, 0.15))
		ball(m, 0.16 * s, CFrame.new(side * 0.17 * s, 0.08 * s, -0.55 * s), BLACK)
	end
	return core
end

function BAIT_BUILD.fly(m, c, s, glow, col)
	local core = P(m, Vector3.new(0.3, 0.3, 0.8) * s, CFrame.new(), darker(c, 0.3))
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		P(m, Vector3.new(0.12, 0.12, 1) * s, CFrame.new(0, 0, 0.2 * s) * CFrame.Angles(math.cos(a) * 0.5, math.sin(a) * 0.5, 0) * CFrame.new(0, 0, 0.5 * s), col(i, if i % 2 == 0 then c else lighter(c, 0.4)), { Glow = glow })
	end
	P(m, Vector3.new(0.05, 0.05, 0.4) * s, CFrame.new(0, -0.15 * s, -0.5 * s), Color3.fromRGB(80, 80, 90))
	return core
end

function BAIT_BUILD.spoon(m, c, s, glow)
	local core = P(m, Vector3.new(0.7, 0.2, 1.1) * s, CFrame.new(), c, { Glow = glow, Mat = "Metal" })
	P(m, Vector3.new(0.5, 0.22, 0.8) * s, CFrame.new(), lighter(c, 0.3), { Mat = "Metal" })
	P(m, Vector3.new(0.06, 0.06, 0.5) * s, CFrame.new(0, -0.1 * s, 0.8 * s), Color3.fromRGB(80, 80, 90))
	P(m, Vector3.new(0.06, 0.4, 0.06) * s, CFrame.new(0, -0.3 * s, 1.05 * s), Color3.fromRGB(80, 80, 90))
	return core
end

function BAIT_BUILD.crab(m, c, s)
	local core = P(m, Vector3.new(0.3, 0.3, 1) * s, CFrame.new(), c)
	P(m, Vector3.new(0.5, 0.45, 0.6) * s, CFrame.new(0, 0, -0.7 * s), darker(c, 0.1))
	P(m, Vector3.new(0.18, 0.18, 0.5) * s, CFrame.new(0.12 * s, 0.12 * s, -1.15 * s) * CFrame.Angles(0, math.rad(-15), 0), lighter(c, 0.3))
	P(m, Vector3.new(0.18, 0.18, 0.45) * s, CFrame.new(-0.12 * s, -0.08 * s, -1.1 * s) * CFrame.Angles(0, math.rad(15), 0), lighter(c, 0.3))
	return core
end

function BAIT_BUILD.jig(m, c, s, glow, col)
	local core = ball(m, 0.6 * s, CFrame.new(0, 0, -0.3 * s), c, { Glow = glow })
	ball(m, 0.2 * s, CFrame.new(0.22 * s, 0.1 * s, -0.45 * s), WHITE)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		P(m, Vector3.new(0.08, 0.08, 0.9) * s, CFrame.new(math.cos(a) * 0.18 * s, math.sin(a) * 0.18 * s, 0.35 * s) * CFrame.Angles(math.sin(a) * 0.3, -math.cos(a) * 0.3, 0), col(i, if i % 2 == 0 then lighter(c, 0.3) else darker(c, 0.2)), { Glow = glow and i % 2 == 0 })
	end
	return core
end

function BAIT_BUILD.crystal(m, c, s, glow, col)
	local core = P(m, Vector3.new(0.45, 1.1, 0.45) * s, CFrame.Angles(0, math.rad(45), 0), c, { Glass = true, Transparency = 0.15 })
	P(m, Vector3.new(0.18, 0.9, 0.18) * s, CFrame.new(), lighter(c, 0.5), { Glow = true })
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		P(m, Vector3.new(0.25, 0.6, 0.25) * s, CFrame.new(math.cos(a) * 0.3 * s, -0.25 * s, math.sin(a) * 0.3 * s) * CFrame.Angles(math.sin(a) * 0.6, math.rad(45), -math.cos(a) * 0.6), col(i, lighter(c, 0.2)), { Glass = true, Transparency = 0.2, Glow = glow and i % 2 == 0 })
	end
	return core
end

function BAIT_BUILD.jelly(m, c, s)
	local core = ball(m, 0.9 * s, CFrame.new(), c, { Glow = true, Transparency = 0.25 })
	P(m, Vector3.new(0.95, 0.2, 0.95) * s, CFrame.new(0, -0.2 * s, 0), lighter(c, 0.4), { Transparency = 0.2 })
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		P(m, Vector3.new(0.07, 0.9, 0.07) * s, CFrame.new(math.cos(a) * 0.25 * s, -0.7 * s, math.sin(a) * 0.25 * s), lighter(c, 0.3), { Transparency = 0.2 })
	end
	return core
end

function BAIT_BUILD.shell(m, c, s)
	local core = P(m, Vector3.new(1, 0.2, 0.9) * s, CFrame.new(0, -0.15 * s, 0), c)
	P(m, Vector3.new(1, 0.2, 0.9) * s, CFrame.new(0, 0.2 * s, 0.2 * s) * CFrame.Angles(math.rad(-30), 0, 0), lighter(c, 0.1))
	ball(m, 0.45 * s, CFrame.new(0, 0.05 * s, -0.05 * s), WHITE, { Glow = true })
	return core
end

function BAIT_BUILD.flame(m, c, s)
	local core = ball(m, 0.7 * s, CFrame.new(), c, { Glow = true })
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		P(m, Vector3.new(0.22, 0.7, 0.22) * s, CFrame.new(math.cos(a) * 0.25 * s, 0.35 * s, math.sin(a) * 0.25 * s) * CFrame.Angles(math.sin(a) * 0.4, 0, -math.cos(a) * 0.4), lighter(c, 0.3), { Glow = true })
	end
	P(m, Vector3.new(0.7, 0.35, 0.7) * s, CFrame.new(0, -0.3 * s, 0), darker(c, 0.6))
	local fire = Instance.new("Fire")
	fire.Color = c
	fire.SecondaryColor = lighter(c, 0.5)
	fire.Size = 1.5 * s
	fire.Heat = 4
	fire.Parent = core
	return core
end

function BAIT_BUILD.star(m, c, s, _glow, col)
	local core = ball(m, 0.6 * s, CFrame.new(), lighter(c, 0.4), { Glow = true })
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		P(m, Vector3.new(0.25, 0.25, 0.7) * s, CFrame.lookAt(Vector3.zero, Vector3.new(math.cos(a), math.sin(a), 0)) * CFrame.new(0, 0, -0.45 * s), col(i, c), { Glow = true })
	end
	return core
end

function BAIT_BUILD.orb(m, c, s, _glow, col)
	local core = ball(m, 0.85 * s, CFrame.new(), c, { Glow = c.R + c.G + c.B > 0.6 })
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		P(m, Vector3.new(0.2, 0.06, 0.12) * s, CFrame.new(math.cos(a) * 0.75 * s, 0, math.sin(a) * 0.75 * s) * CFrame.Angles(0, -a, 0), col(i, lighter(c, 0.5)), { Glow = true })
	end
	return core
end

function BAIT_BUILD.lantern(m, c, s)
	local core = ball(m, 0.7 * s, CFrame.new(), c, { Glow = true })
	P(m, Vector3.new(0.5, 0.12, 0.5) * s, CFrame.new(0, 0.4 * s, 0), Color3.fromRGB(70, 60, 50))
	P(m, Vector3.new(0.5, 0.12, 0.5) * s, CFrame.new(0, -0.4 * s, 0), Color3.fromRGB(70, 60, 50))
	P(m, Vector3.new(0.06, 0.6, 0.06) * s, CFrame.new(0, 0.75 * s, 0), Color3.fromRGB(70, 60, 50))
	return core
end

function BAIT_BUILD.gem(m, c, s, glow)
	local core = P(m, Vector3.new(0.7, 0.7, 0.7) * s, CFrame.Angles(math.rad(45), math.rad(45), 0), c, { Glass = true, Transparency = 0.1 })
	P(m, Vector3.new(0.35, 0.35, 0.35) * s, CFrame.Angles(math.rad(45), math.rad(45), 0), lighter(c, 0.5), { Glow = glow })
	P(m, Vector3.new(0.9, 0.12, 0.9) * s, CFrame.Angles(0, math.rad(45), 0), GOLD, { Mat = "Foil" })
	return core
end

function BAIT_BUILD.feather(m, c, s, glow, col)
	local core = P(m, Vector3.new(0.06, 0.06, 1.6) * s, CFrame.new(), darker(c, 0.2))
	for i = 0, 6 do
		local w = (0.5 - math.abs(i - 3) * 0.08) * s
		for _, side in { -1, 1 } do
			P(m, Vector3.new(w, 0.04 * s, 0.18 * s), CFrame.new(side * w / 2, 0, (-0.6 + i * 0.2) * s) * CFrame.Angles(0, math.rad(side * 25), 0), col(i, if i % 2 == 0 then c else lighter(c, 0.35)), { Glow = glow and i % 2 == 0 })
		end
	end
	return core
end

function BAIT_BUILD.trident(m, c, s)
	local core = P(m, Vector3.new(0.12, 0.12, 1.4) * s, CFrame.new(), c, { Mat = "Foil" })
	P(m, Vector3.new(0.6, 0.1, 0.1) * s, CFrame.new(0, 0, -0.7 * s), c, { Mat = "Foil" })
	for _, x in { -0.25, 0, 0.25 } do
		wedgeFin(m, Vector3.new(0.1, 0.12, 0.45) * s, CFrame.new(x * s, 0, -0.95 * s) * CFrame.Angles(math.rad(-90), 0, 0), lighter(c, 0.4), true)
	end
	ball(m, 0.25 * s, CFrame.new(0, 0, -0.55 * s), Color3.fromRGB(90, 220, 255), { Glow = true })
	return core
end

function BAIT_BUILD.pearl(m, c, s)
	local core = ball(m, 1 * s, CFrame.new(), c, { Glow = true })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		P(m, Vector3.new(0.12, 0.12, 0.12) * s, CFrame.new(math.cos(a) * 0.8 * s, math.sin(a) * 0.15 * s, math.sin(a) * 0.8 * s), WHITE, { Glow = true })
	end
	return core
end

function BAIT_BUILD.comet(m, c, s)
	local core = ball(m, 0.7 * s, CFrame.new(), lighter(c, 0.5), { Glow = true })
	for k = 1, 4 do
		ball(m, (0.6 - k * 0.1) * s, CFrame.new(0, 0, k * 0.35 * s), c, { Glow = true, Transparency = k * 0.15 })
	end
	return core
end

function BAIT_BUILD.rune(m, c, s)
	local core = P(m, Vector3.new(0.8, 1, 0.3) * s, CFrame.new(), Color3.fromRGB(110, 105, 120))
	P(m, Vector3.new(0.1, 0.7, 0.32) * s, CFrame.new(0, 0, 0), c, { Glow = true })
	P(m, Vector3.new(0.5, 0.1, 0.32) * s, CFrame.new(0, 0.15 * s, 0) * CFrame.Angles(0, 0, math.rad(30)), c, { Glow = true })
	P(m, Vector3.new(0.5, 0.1, 0.32) * s, CFrame.new(0, -0.2 * s, 0) * CFrame.Angles(0, 0, math.rad(-30)), c, { Glow = true })
	return core
end

function BAIT_BUILD.galaxy(m, c, s, _glow, col)
	local core = ball(m, 0.6 * s, CFrame.new(), WHITE, { Glow = true })
	for arm = 0, 1 do
		for k = 0, 7 do
			local a = arm * math.pi + k * 0.45
			local r = (0.35 + k * 0.1) * s
			ball(m, (0.28 - k * 0.025) * s, CFrame.new(math.cos(a) * r, 0, math.sin(a) * r), col(k + arm * 3, lighter(c, k * 0.05)), { Glow = true })
		end
	end
	return core
end

function FishModel.BuildBait(baitId: string)
	local bait = Baits.Get(baitId) or Baits.Get(Baits.Default)
	local m = Instance.new("Model")
	m.Name = "Bait_" .. bait.Id
	local c = bait.Color
	local function col(i, fallback)
		return if bait.Rainbow then RAINBOW[i % #RAINBOW + 1] else fallback
	end
	local builder = BAIT_BUILD[bait.Style] or BAIT_BUILD.worm
	local core = builder(m, c, bait.Size, bait.Neon, col)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
			-- 미끼는 레고 느낌 없이 매끈하게
			local mat = d:GetAttribute("Mat")
			d.Material = if d:GetAttribute("Glow") then Enum.Material.Neon elseif d:GetAttribute("Glass") then Enum.Material.Glass elseif mat then Enum.Material[mat] else Enum.Material.SmoothPlastic
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
		end
	end
	m.PrimaryPart = core
	if bait.Neon then
		local light = Instance.new("PointLight")
		light.Color = c
		light.Range = 6 + bait.Tier * 0.5
		light.Brightness = 1.5
		light.Parent = core
	end
	return m
end

return FishModel
