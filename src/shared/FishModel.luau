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
	if opts.Block then
		p:SetAttribute("KeepBlock", true) -- 둥글게 바꾸지 않음 (수정 결정처럼 각진 것)
	end
	if opts.Role then
		p:SetAttribute("Role", opts.Role) -- Body / Belly / Fin / Pattern / Eye (바이옴 테마가 재질을 바꿀 때 씀)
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
		P(model, Vector3.new(0.2, 0.38, 0.38) * s * size, cf * CFrame.new(side * spread * s, 0, 0), WHITE, { Role = "Eye" })
		P(model, Vector3.new(0.22, 0.2, 0.2) * s * size, cf * CFrame.new(side * spread * s, 0, -0.05 * s), if glow then Color3.fromRGB(255, 60, 60) else BLACK, { Glow = glow, Role = "Eye" })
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

-- 바이옴 테마 (바이옴 Id → 그 바이옴다운 모습). 물고기 몸 자체를 그 재질/색으로 만든다.
--   Patterns: 자주 나오는 무늬, Accent: 무늬 색 고르는 방법, Fins: 지느러미 느낌
local THEMES = {
	Reef = { Patterns = { "bands", "stripe", "spots", "bands", "none" }, Accent = "white" },
	Kelp = { Patterns = { "mottled", "stripe", "back", "mottled" }, Accent = "dark" },
	Anemone = { Patterns = { "spots", "bands", "tiger", "spots" }, Accent = "pastel", Frilly = true },
	Wreck = { Patterns = { "back", "mottled", "none" }, Accent = "dark", Dull = 0.25 },
	Pearl = { Patterns = { "none", "back", "spots" }, Accent = "pearl", Pearl = true },
	Ice = { Patterns = { "none", "stripe", "spots" }, Accent = "white", Glass = 0.35 },
	Glow = { Patterns = { "dots", "dots", "stripe" }, Accent = "neon", Neon = 0.3 },
	Crystal = { Patterns = { "none", "dots" }, Accent = "white", Glass = 0.15, Shards = true },
	Abyss = { Patterns = { "dots", "none" }, Accent = "neon", Dark = 0.55, GlowEyes = true },
	Vent = { Patterns = { "mottled", "spots" }, Accent = "sulfur", Dark = 0.35 },
	Lava = { Patterns = { "cracks" }, Accent = "lava", Basalt = true },
	Bone = { Patterns = { "none" }, Accent = "white", Ghost = true },
	Ruins = { Patterns = { "bands", "back" }, Accent = "gold", Marble = true },
	Storm = { Patterns = { "lightning" }, Accent = "neon", Dark = 0.35, Electric = true },
	Void = { Patterns = { "none", "dots" }, Accent = "neon", Shell = Color3.fromRGB(190, 70, 255), Black = true },
	Cosmic = { Patterns = { "stars" }, Accent = "neon", Shell = Color3.fromRGB(255, 120, 230), Space = true },
}
FishModel.THEMES = THEMES

local function themeOf(f)
	return THEMES[f.BiomeId or ""] or THEMES.Reef
end

-- 보통 물고기의 몸매 10가지 (이름마다 하나)
local SILHOUETTES = {
	{ Name = "oval", L = { 2.5, 2.9 }, H = { 1.2, 1.45 }, W = { 0.75, 0.9 } },
	{ Name = "disc", L = { 1.9, 2.2 }, H = { 1.8, 2.2 }, W = { 0.5, 0.6 } },
	{ Name = "torpedo", L = { 3.1, 3.5 }, H = { 0.95, 1.1 }, W = { 0.85, 1.0 } },
	{ Name = "chubby", L = { 2.1, 2.4 }, H = { 1.5, 1.7 }, W = { 1.1, 1.25 } },
	{ Name = "snout", L = { 2.8, 3.1 }, H = { 0.8, 0.95 }, W = { 0.65, 0.75 } },
	{ Name = "hump", L = { 2.7, 3.0 }, H = { 1.45, 1.65 }, W = { 0.85, 0.95 } },
	{ Name = "veil", L = { 1.9, 2.2 }, H = { 1.0, 1.15 }, W = { 0.65, 0.75 } },
	{ Name = "lion", L = { 2.2, 2.5 }, H = { 1.25, 1.4 }, W = { 0.75, 0.85 } },
	{ Name = "mola", L = { 1.5, 1.7 }, H = { 2.2, 2.5 }, W = { 0.45, 0.55 } },
	{ Name = "flat", L = { 2.3, 2.6 }, H = { 0.38, 0.45 }, W = { 1.7, 1.9 } },
}
local TAILS = { "fork", "fan", "lunate", "round", "point" }
local DORSALS = { "leaf", "sail", "spiny", "double" }

-- 지느러미 한 장 (얇은 타원 = 나뭇잎 모양). root 에서 뻗고, 뿌리 쪽은 몸 안에 살짝 묻힘
local function leaf(m, root: CFrame, len: number, wide: number, thick: number, color, opts)
	opts = opts or {}
	opts.Role = opts.Role or "Fin"
	return P(m, Vector3.new(thick, wide, len), root * CFrame.new(0, 0, len * 0.42), color, opts)
end

-- 타원체 표면 위의 점 (몸통 파트 기준). dir 은 로컬 방향
local function onSurface(cf: CFrame, size: Vector3, dir: Vector3, out: number?)
	local d = dir.Unit
	local local_ = Vector3.new(d.X * size.X / 2, d.Y * size.Y / 2, d.Z * size.Z / 2)
	return cf * CFrame.new(local_ + d * (out or 0))
end

function B.fish(m, c, s, f)
	local rng = styleRng(f)
	local fancy = fancyOf(f)
	local theme = themeOf(f)
	local sil = SILHOUETTES[rng:NextInteger(1, #SILHOUETTES)]
	local kindName = sil.Name
	local L = rng:NextNumber(sil.L[1], sil.L[2]) * s
	local H = rng:NextNumber(sil.H[1], sil.H[2]) * s
	local W = rng:NextNumber(sil.W[1], sil.W[2]) * s
	local pattern = theme.Patterns[rng:NextInteger(1, #theme.Patterns)]
	local tailStyle = TAILS[rng:NextInteger(1, #TAILS)]
	local dorsalStyle = DORSALS[rng:NextInteger(1, #DORSALS)]
	if kindName == "veil" then
		tailStyle = "veil"
	elseif kindName == "torpedo" then
		tailStyle = "lunate"
	elseif kindName == "mola" then
		tailStyle = "clavus"
	elseif kindName == "lion" then
		dorsalStyle = "spiny"
	end

	-- 색
	local accent
	if theme.Accent == "white" then
		accent = if rng:NextNumber() < 0.6 then WHITE else shiftHue(c, 0.5, -0.2, 0.2)
	elseif theme.Accent == "dark" then
		accent = darker(c, 0.45)
	elseif theme.Accent == "pastel" then
		accent = lighter(shiftHue(c, rng:NextNumber(-0.2, 0.2)), 0.45)
	elseif theme.Accent == "pearl" then
		accent = Color3.fromRGB(255, 235, 250)
	elseif theme.Accent == "sulfur" then
		accent = Color3.fromRGB(235, 205, 60)
	elseif theme.Accent == "lava" then
		accent = Color3.fromRGB(255, 110, 20)
	elseif theme.Accent == "gold" then
		accent = GOLD
	else -- neon
		accent = lighter(shiftHue(c, rng:NextNumber(-0.1, 0.1), 0.2, 0.3), 0.25)
	end
	local finColor = if rng:NextNumber() < 0.5 then darker(c, 0.15) else shiftHue(c, rng:NextNumber(-0.1, 0.1), 0.05, -0.05)
	if theme.Frilly then
		finColor = lighter(finColor, 0.35)
	end
	local tipColor = if fancy >= 6 then lighter(Rarities.List[f.Rarity].Color, 0.2) else accent
	local belly = lighter(c, 0.55)
	local finT = if theme.Neon or theme.Glass then 0.45 else (if theme.Frilly or kindName == "veil" then 0.25 else 0.1)

	-- 몸통: 겹친 타원체들 (머리, 가운데, 뒤, 꼬리 자루) → 매끈한 유선형
	local body = P(m, Vector3.new(W, H, L * 0.78), CFrame.new(), c, { Role = "Body" })
	local headZ = -L * 0.3
	local headSize = Vector3.new(W * 0.92, H * 0.82, L * 0.42)
	local headCf = CFrame.new(0, -H * 0.02, headZ)
	P(m, headSize, headCf, c, { Role = "Body" })
	if kindName ~= "mola" then
		P(m, Vector3.new(W * 0.72, H * 0.62, L * 0.45), CFrame.new(0, 0, L * 0.27), c, { Role = "Body" })
		P(m, Vector3.new(W * 0.38, H * 0.3, L * 0.26), CFrame.new(0, 0, L * 0.45), c, { Role = "Body" })
	end
	if kindName ~= "flat" then
		P(m, Vector3.new(W * 1.02, H * 0.58, L * 0.66), CFrame.new(0, -H * 0.22, -L * 0.05), belly, { Role = "Belly" })
	end
	if kindName == "hump" then
		P(m, Vector3.new(W * 0.8, H * 0.5, L * 0.28), CFrame.new(0, H * 0.36, headZ + L * 0.02), lighter(c, 0.1), { Role = "Body" })
	elseif kindName == "snout" then
		P(m, Vector3.new(W * 0.26, H * 0.2, L * 0.5), CFrame.new(0, -H * 0.05, headZ - L * 0.35), c, { Role = "Body" })
	elseif kindName == "chubby" then
		-- 큰 입술
		P(m, Vector3.new(W * 0.6, H * 0.2, L * 0.12), CFrame.new(0, -H * 0.12, headZ - L * 0.2), lighter(c, 0.3), { Role = "Belly" })
	end

	-- 등 표면 높이 (가운데 몸통 기준)
	local function topY(z)
		local k = math.clamp(z / (L * 0.39), -0.95, 0.95)
		return H / 2 * math.sqrt(1 - k * k)
	end
	local function bandAt(z, color, thick)
		local k = math.clamp(z / (L * 0.39), -0.95, 0.95)
		local r = math.sqrt(1 - k * k)
		P(m, Vector3.new(W * 1.04 * r, H * 1.03 * r, thick), CFrame.new(0, 0, z), color, { Role = "Pattern" })
	end
	local function sideSpot(y, z, d, color, opts)
		local k = (z / (L * 0.39)) ^ 2 + (2 * y / H) ^ 2
		if k >= 0.92 then
			return
		end
		local x = W / 2 * math.sqrt(1 - k)
		for _, side in { -1, 1 } do
			local o = table.clone(opts or {})
			o.Role = o.Role or "Pattern"
			P(m, Vector3.new(0.06 * s, d, d), CFrame.new(side * (x - 0.01 * s), y, z), color, o)
		end
	end

	-- 무늬
	if pattern == "bands" then
		for _, z in { -0.22, 0.1 } do
			bandAt(z * L, darker(c, 0.5), L * 0.11)
			bandAt(z * L, accent, L * 0.07)
		end
	elseif pattern == "tiger" then
		for i = 0, 4 do
			bandAt((-0.25 + i * 0.12) * L, darker(c, 0.45), L * 0.035)
		end
	elseif pattern == "spots" or pattern == "mottled" then
		local n = if pattern == "mottled" then 12 else 7
		for _ = 1, n do
			local d = (if pattern == "mottled" then rng:NextNumber(0.18, 0.4) else rng:NextNumber(0.12, 0.22)) * s
			sideSpot(rng:NextNumber(-0.25, 0.35) * H, rng:NextNumber(-0.32, 0.32) * L, d, if pattern == "mottled" and rng:NextNumber() < 0.5 then lighter(c, 0.25) else accent)
		end
	elseif pattern == "stripe" then
		P(m, Vector3.new(W * 1.03, H * 0.1, L * 0.74), CFrame.new(0, H * 0.06, 0), accent, { Role = "Pattern", Glow = theme.Neon ~= nil })
	elseif pattern == "back" then
		P(m, Vector3.new(W * 1.02, H * 0.5, L * 0.74), CFrame.new(0, H * 0.24, 0), darker(c, 0.3), { Role = "Pattern" })
	elseif pattern == "dots" then
		-- 빛나는 점 한 줄 (발광 기관)
		for i = 0, 6 do
			sideSpot(-H * 0.18, (-0.3 + i * 0.1) * L, 0.12 * s, accent, { Glow = true })
		end
	elseif pattern == "cracks" then
		-- 용암 갈라짐: 옆구리에 빛나는 금
		for _ = 1, 7 do
			local z = rng:NextNumber(-0.3, 0.3) * L
			local y = rng:NextNumber(-0.25, 0.3) * H
			local k = (z / (L * 0.39)) ^ 2 + (2 * y / H) ^ 2
			if k < 0.9 then
				local x = W / 2 * math.sqrt(1 - k)
				for _, side in { -1, 1 } do
					P(m, Vector3.new(0.06 * s, 0.07 * s, rng:NextNumber(0.4, 0.8) * s), CFrame.new(side * (x - 0.01 * s), y, z) * CFrame.Angles(math.rad(rng:NextNumber(-50, 50)), 0, 0), accent, { Glow = true, Role = "Pattern" })
				end
			end
		end
	elseif pattern == "lightning" then
		-- 번개 무늬: 지그재그로 이어진 빛 조각
		local z, y = -0.3 * L, 0.05 * H
		for i = 1, 6 do
			local dz = 0.1 * L
			local dy = (if i % 2 == 0 then 1 else -1) * 0.14 * H
			local k = ((z + dz / 2) / (L * 0.39)) ^ 2 + (2 * (y + dy / 2) / H) ^ 2
			local x = W / 2 * math.sqrt(math.max(0.05, 1 - k))
			for _, side in { -1, 1 } do
				local a = Vector3.new(side * (x - 0.01 * s), y, z)
				local b = Vector3.new(side * (x - 0.01 * s), y + dy, z + dz)
				P(m, Vector3.new(0.06 * s, 0.08 * s, (b - a).Magnitude + 0.06 * s), CFrame.lookAt((a + b) / 2, b), accent, { Glow = true, Role = "Pattern" })
			end
			z += dz
			y += dy
		end
	elseif pattern == "stars" then
		for _ = 1, 14 do
			sideSpot(rng:NextNumber(-0.35, 0.4) * H, rng:NextNumber(-0.35, 0.35) * L, rng:NextNumber(0.06, 0.13) * s, if rng:NextNumber() < 0.7 then WHITE else accent, { Glow = true })
		end
	end

	-- 꼬리
	local tailRoot = CFrame.new(0, 0, L * 0.55)
	local th = 0.06 * s
	local tlen = (0.75 + H / s * 0.25) * s * (if fancy >= 4.5 then 1.15 else 1)
	local function blade(angle, len, wide)
		local cf = tailRoot * CFrame.Angles(math.rad(angle), 0, 0)
		leaf(m, cf, len, wide, th, finColor, { Transparency = finT })
		if fancy >= 2 then
			leaf(m, cf * CFrame.new(0, 0, len * 0.55), len * 0.5, wide * 0.75, th * 1.2, tipColor, { Transparency = finT, Glow = fancy >= 7 or theme.Neon ~= nil })
		end
	end
	if tailStyle == "fork" then
		blade(-35, tlen, H * 0.3)
		blade(35, tlen, H * 0.3)
	elseif tailStyle == "lunate" then
		blade(-50, tlen * 1.15, H * 0.2)
		blade(50, tlen * 1.15, H * 0.2)
	elseif tailStyle == "fan" then
		blade(0, tlen * 0.9, H * 0.75)
	elseif tailStyle == "round" then
		blade(-15, tlen * 0.8, H * 0.5)
		blade(15, tlen * 0.8, H * 0.5)
	elseif tailStyle == "point" then
		blade(0, tlen * 1.1, H * 0.35)
	elseif tailStyle == "veil" then
		-- 베타처럼 크게 늘어지는 꼬리
		for k = -2, 2 do
			local cf = tailRoot * CFrame.Angles(math.rad(k * 16 + 12), 0, 0)
			leaf(m, cf, tlen * 1.9, H * 0.75, th, if k % 2 == 0 then finColor else lighter(finColor, 0.25), { Transparency = 0.2 })
		end
	elseif tailStyle == "clavus" then
		-- 개복치: 꼬리 대신 둥근 주름
		P(m, Vector3.new(0.08 * s, H * 0.85, L * 0.35), CFrame.new(0, 0, L * 0.38), finColor, { Role = "Fin", Transparency = finT })
	end

	-- 등지느러미 / 뒷지느러미
	local dz = -L * 0.05
	if kindName == "mola" or kindName == "disc" then
		-- 위아래로 길게 뻗은 지느러미
		leaf(m, CFrame.new(0, topY(L * 0.12) - 0.1 * s, L * 0.12) * CFrame.Angles(math.rad(-70), 0, 0), H * 0.7, L * 0.3, th, finColor, { Transparency = finT })
		leaf(m, CFrame.new(0, -topY(L * 0.12) + 0.1 * s, L * 0.12) * CFrame.Angles(math.rad(70), 0, 0), H * 0.7, L * 0.3, th, finColor, { Transparency = finT })
	elseif kindName == "flat" then
		-- 넙치: 몸 둘레를 따라 얇은 지느러미
		P(m, Vector3.new(W * 1.15, 0.05 * s, L * 0.9), CFrame.new(0, 0, 0), finColor, { Role = "Fin", Transparency = finT })
	elseif dorsalStyle == "leaf" then
		leaf(m, CFrame.new(0, topY(dz) - 0.12 * s, dz) * CFrame.Angles(math.rad(-75), 0, 0), H * 0.55, L * 0.35, th, finColor, { Transparency = finT })
	elseif dorsalStyle == "sail" then
		leaf(m, CFrame.new(0, topY(dz) - 0.12 * s, dz) * CFrame.Angles(math.rad(-80), 0, 0), H * 0.95, L * 0.55, th, finColor, { Transparency = finT })
	elseif dorsalStyle == "double" then
		leaf(m, CFrame.new(0, topY(-L * 0.15) - 0.1 * s, -L * 0.15) * CFrame.Angles(math.rad(-70), 0, 0), H * 0.45, L * 0.22, th, finColor, { Transparency = finT })
		leaf(m, CFrame.new(0, topY(L * 0.15) - 0.1 * s, L * 0.15) * CFrame.Angles(math.rad(-65), 0, 0), H * 0.35, L * 0.2, th, finColor, { Transparency = finT })
	else -- spiny: 가시 + 얇은 막
		for k = 0, 5 do
			local z = (-0.22 + k * 0.08) * L
			local h = H * (if kindName == "lion" then 0.95 else 0.6) * (1 - math.abs(k - 2) * 0.1)
			P(m, Vector3.new(0.05 * s, h, 0.05 * s), CFrame.new(0, topY(z) + h * 0.4, z) * CFrame.Angles(math.rad(22), 0, 0), if k % 2 == 0 then darker(finColor, 0.3) else accent, { Role = "Fin" })
		end
		leaf(m, CFrame.new(0, topY(0) - 0.1 * s, -L * 0.22) * CFrame.Angles(math.rad(-80), 0, 0), H * 0.45, L * 0.45, th * 0.8, finColor, { Transparency = 0.45 })
	end
	if kindName ~= "mola" and kindName ~= "disc" and kindName ~= "flat" then
		leaf(m, CFrame.new(0, -topY(L * 0.2) + 0.1 * s, L * 0.2) * CFrame.Angles(math.rad(75), 0, 0), H * 0.35, L * 0.2, th, finColor, { Transparency = finT })
	end

	-- 가슴지느러미 (쏠배감펭은 깃털처럼 여러 가닥)
	for _, side in { -1, 1 } do
		local root = CFrame.new(side * W * 0.4, -H * 0.12, -L * 0.12)
		if kindName == "lion" then
			for k = 0, 4 do
				local cf = root * CFrame.Angles(0, math.rad(side * (25 + k * 8)), math.rad(side * (-20 + k * 14)))
				leaf(m, cf, (0.9 + k * 0.12) * s, 0.14 * s, 0.04 * s, if k % 2 == 0 then finColor else accent, { Transparency = 0.15 })
			end
		elseif kindName ~= "flat" then
			local cf = root * CFrame.Angles(0, math.rad(side * 40), math.rad(side * 25))
			leaf(m, cf, (0.5 + H / s * 0.1) * s, 0.3 * s, 0.05 * s, finColor, { Transparency = finT })
		end
	end

	-- 눈 (머리 표면) / 입
	local eyeD = math.clamp(H / s * 0.28, 0.24, 0.42) * s * (if f.BiomeId == "Abyss" or f.BiomeId == "Void" then 1.35 else 1)
	local eyeGlow = theme.GlowEyes or fancy >= 9 or theme.Neon ~= nil or theme.Ghost
	local pupil = if theme.Ghost then Color3.fromRGB(120, 255, 230) elseif eyeGlow then lighter(Rarities.List[f.Rarity].Color, 0.2) else BLACK
	if kindName == "flat" then
		for _, x in { -0.14, 0.14 } do
			P(m, Vector3.new(eyeD, eyeD * 0.6, eyeD), CFrame.new(x * W, H * 0.45, headZ - L * 0.05), WHITE, { Role = "Eye" })
			P(m, Vector3.new(eyeD * 0.5, eyeD * 0.5, eyeD * 0.5), CFrame.new(x * W, H * 0.6, headZ - L * 0.05), pupil, { Role = "Eye", Glow = eyeGlow })
		end
	else
		local ey, ez = headSize.Y * 0.18, headZ - headSize.Z * 0.22
		local k = (ey / (headSize.Y / 2)) ^ 2 + ((ez - headZ) / (headSize.Z / 2)) ^ 2
		local ex = headSize.X / 2 * math.sqrt(math.max(0.05, 1 - k))
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.08 * s, eyeD, eyeD), CFrame.new(side * (ex - 0.02 * s), ey - H * 0.02, ez), WHITE, { Role = "Eye" })
			P(m, Vector3.new(0.1 * s, eyeD * 0.55, eyeD * 0.55), CFrame.new(side * (ex + 0.01 * s), ey - H * 0.02, ez - 0.02 * s), pupil, { Role = "Eye", Glow = eyeGlow })
		end
		P(m, Vector3.new(W * 0.32, H * 0.07, 0.12 * s), CFrame.new(0, -H * 0.14, headZ - headSize.Z * 0.47), darker(c, 0.5), { Role = "Eye" })
	end
	-- 심해 물고기: 턱 밑 빛나는 수염
	if f.BiomeId == "Abyss" or f.BiomeId == "Void" then
		local chin = CFrame.new(0, -H * 0.3, headZ - headSize.Z * 0.3)
		P(m, Vector3.new(0.04 * s, 0.04 * s, 0.8 * s), chin * CFrame.Angles(math.rad(-60), 0, 0) * CFrame.new(0, 0, 0.4 * s), darker(c, 0.3), { Role = "Fin" })
		ball(m, 0.18 * s, chin * CFrame.Angles(math.rad(-60), 0, 0) * CFrame.new(0, 0, 0.8 * s), accent, { Glow = true, Role = "Pattern" })
	end

	return body, {
		Head = CFrame.new(0, headSize.Y / 2 - H * 0.04, headZ),
		Back = { CFrame.new(0, topY(-L * 0.18), -L * 0.18), CFrame.new(0, topY(0), 0), CFrame.new(0, topY(L * 0.18), L * 0.18) },
		Side = CFrame.new(W / 2, 0, 0),
		Len = L * 1.15,
		Height = H,
		Width = W,
		Tail = tailRoot,
		Fish = true,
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
	local body = ball(m, 2.2 * s, CFrame.new(), c, { Transparency = 0.2, Glow = f.Biome >= 7 })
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

-------------------------------------------------------------------------------
-- 둥글게: 네모 블록 파트를 타원체로 (SpecialMesh 구) 바꿔 네모네모하지 않게
-------------------------------------------------------------------------------
local function roundParts(model)
	for _, d in model:GetDescendants() do
		if d.ClassName == "Part" and d.Shape == Enum.PartType.Block and not d:GetAttribute("KeepBlock") and not d:FindFirstChildOfClass("SpecialMesh") then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = d
		end
	end
end

-- 파트 역할 (B.fish 는 Role 을 붙이고, 다른 종류는 크기/색으로 짐작)
local function roleOf(p: BasePart, s: number, biggest: number)
	local role = p:GetAttribute("Role")
	if role then
		return role
	end
	if p.Color == WHITE or p.Color == BLACK then
		return "Eye"
	end
	local size = p.Size
	local minDim = math.min(size.X, size.Y, size.Z)
	if minDim < 0.2 * s then
		return "Fin"
	end
	if size.X * size.Y * size.Z >= biggest * 0.12 then
		return "Body"
	end
	return "Pattern"
end

-------------------------------------------------------------------------------
-- 바이옴 테마: 물고기 몸 자체를 그 바이옴다운 재질로 (빛나는 물고기는 몸이 빛나게, 얼음은 유리 몸...)
-------------------------------------------------------------------------------
local function applyTheme(model, f, s, info, body)
	local theme = themeOf(f)
	local rng = styleRng(f)
	local parts = {}
	local biggest = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			biggest = math.max(biggest, d.Size.X * d.Size.Y * d.Size.Z)
		end
	end
	local bodies = {}
	for _, p in parts do
		local role = roleOf(p, s, biggest)
		p:SetAttribute("Role", role)
		if role == "Body" then
			table.insert(bodies, p)
		end
		if p:GetAttribute("Glow") or role == "Eye" then
			continue
		end
		if theme.Dull then
			p.Color = p.Color:Lerp(Color3.fromRGB(120, 115, 105), theme.Dull)
		end
		if theme.Dark and role ~= "Pattern" then
			p.Color = darker(p.Color, theme.Dark)
		end
		if theme.Black and (role == "Body" or role == "Belly") then
			p.Color = Color3.fromRGB(22, 12, 34)
		end
		if theme.Space and (role == "Body" or role == "Belly") then
			p.Color = Color3.fromRGB(22, 22, 60):Lerp(p.Color, 0.15)
			p.Material = Enum.Material.SmoothPlastic
		end
		if theme.Basalt and (role == "Body") then
			p.Color = Color3.fromRGB(48, 32, 30)
			p.Material = Enum.Material.Slate
		end
		if theme.Basalt and (role == "Belly" or role == "Fin") then
			-- 배와 지느러미는 마그마처럼 빛남
			p.Color = if role == "Belly" then Color3.fromRGB(255, 120, 30) else Color3.fromRGB(255, 80, 20)
			p.Material = Enum.Material.Neon
			p.Transparency = if role == "Fin" then 0.25 else 0
		end
		if theme.Marble then
			if role == "Body" or role == "Belly" then
				p.Color = p.Color:Lerp(Color3.fromRGB(245, 242, 235), 0.55)
				p.Material = Enum.Material.Marble
			elseif role == "Fin" then
				p.Color = GOLD
				p.Material = Enum.Material.Foil
			end
		end
		if theme.Pearl and (role == "Body" or role == "Belly") then
			p.Material = Enum.Material.SmoothPlastic
			p.Reflectance = 0.25
		end
		if theme.Glass then
			p.Material = Enum.Material.Glass
			p.Color = lighter(p.Color, 0.3)
			p.Transparency = math.max(p.Transparency, if role == "Fin" then theme.Glass + 0.2 else theme.Glass)
			if theme.Shards then
				p.Reflectance = 0.3
			end
		end
		if theme.Neon then
			-- 처음부터 빛나는 몸 (반투명 네온)
			p.Material = Enum.Material.Neon
			p.Transparency = math.max(p.Transparency, if role == "Fin" then 0.5 else theme.Neon)
		end
		if theme.Ghost then
			if role == "Body" or role == "Belly" or role == "Fin" then
				p.Color = Color3.fromRGB(170, 255, 235)
				p.Material = Enum.Material.Glass
				p.Transparency = if role == "Fin" then 0.75 else 0.6
			end
		end
		if (theme.Electric or theme.Black or theme.Space) and role == "Fin" then
			p.Material = Enum.Material.Neon
			p.Color = if theme.Electric then Color3.fromRGB(120, 220, 255) elseif theme.Black then Color3.fromRGB(170, 60, 255) else lighter(p.Color, 0.2)
			p.Transparency = math.max(p.Transparency, 0.45)
		end
	end

	local main = body
	local mainSize = body.Size
	-- 테마별 덧붙이는 것 (모두 몸 표면에 붙음)
	if theme.Ghost then
		-- 투명한 몸 안에 뼈: 등뼈 + 갈비뼈
		local len = info.Len * 0.8
		P(model, Vector3.new(0.12 * s, 0.12 * s, len), main.CFrame, Color3.fromRGB(240, 235, 220), { Role = "Bone" })
		for i = 0, 4 do
			local z = (-0.3 + i * 0.13) * len
			local k = math.clamp(z / (mainSize.Z / 2), -0.9, 0.9)
			local h = mainSize.Y * 0.8 * math.sqrt(1 - k * k)
			P(model, Vector3.new(mainSize.X * 0.7 * math.sqrt(1 - k * k), h, 0.08 * s), main.CFrame * CFrame.new(0, 0, z), Color3.fromRGB(240, 235, 220), { Role = "Bone", Transparency = 0.1 })
		end
		local spirit = Instance.new("ParticleEmitter")
		spirit.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spirit.Color = ColorSequence.new(Color3.fromRGB(150, 255, 230))
		spirit.LightEmission = 1
		spirit.Rate = 6
		spirit.Lifetime = NumberRange.new(0.8, 1.4)
		spirit.Speed = NumberRange.new(0.3, 0.8)
		spirit.Acceleration = Vector3.new(0, 1.5, 0)
		spirit.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 * s), NumberSequenceKeypoint.new(1, 0) })
		spirit.Parent = main
		addLight(main, Color3.fromRGB(150, 255, 230), 8, 1)
	end
	if theme.Shell then
		-- 몸을 감싸는 빛 껍질 (일렁이는 포스필드)
		for _, b in bodies do
			local shell = b:Clone()
			for _, child in shell:GetChildren() do
				if not child:IsA("SpecialMesh") then
					child:Destroy()
				end
			end
			shell.Size = b.Size * 1.1
			shell.Material = Enum.Material.ForceField
			shell.Color = theme.Shell
			shell.Transparency = 0
			shell:SetAttribute("NoMutate", true)
			shell:SetAttribute("Role", "Shell")
			shell.Parent = model
		end
		addLight(main, theme.Shell, 10, 1.5)
	end
	if theme.Shards and info.Back then
		for i, cf in info.Back do
			local h = (0.6 + rng:NextNumber() * 0.5) * s
			P(model, Vector3.new(0.3 * s, h, 0.3 * s), cf * CFrame.new(0, h * 0.35, 0) * CFrame.Angles(math.rad(-15 + i * 8), math.rad(45), 0), lighter(f.Color, 0.4), { Block = true, Glass = true, Transparency = 0.15, Role = "Shard" })
		end
	end
	if theme.Neon or theme.Electric then
		addLight(main, f.Color, 10, 1.5)
	end
	if theme.Electric then
		local zap = Instance.new("ParticleEmitter")
		zap.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		zap.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 240, 80))
		zap.LightEmission = 1
		zap.Rate = 10
		zap.Lifetime = NumberRange.new(0.1, 0.25)
		zap.Speed = NumberRange.new(6, 10)
		zap.SpreadAngle = Vector2.new(180, 180)
		zap.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4 * s), NumberSequenceKeypoint.new(1, 0) })
		zap.Parent = main
	end
	if f.BiomeId == "Wreck" then
		-- 따개비 (등과 옆구리에 붙음)
		for _ = 1, 6 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.2, 1), rng:NextNumber(-0.6, 0.6))
			ball(model, rng:NextNumber(0.15, 0.28) * s, onSurface(main.CFrame, mainSize, dir), Color3.fromRGB(200, 195, 180), { Role = "Pattern" })
		end
	elseif f.BiomeId == "Vent" then
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(70, 65, 60)
		smoke.Opacity = 0.12
		smoke.RiseVelocity = 1.5
		smoke.Size = 0.8 + s
		smoke.Parent = main
	elseif f.BiomeId == "Lava" then
		addLight(main, Color3.fromRGB(255, 110, 30), 10, 1.6)
	elseif f.BiomeId == "Cosmic" and not info.Fish then
		for _ = 1, 10 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1))
			ball(model, rng:NextNumber(0.08, 0.16) * s, onSurface(main.CFrame, mainSize, dir), WHITE, { Glow = true, Role = "Pattern" })
		end
	elseif f.BiomeId == "Ice" then
		local frost = Instance.new("ParticleEmitter")
		frost.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		frost.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
		frost.LightEmission = 0.6
		frost.Rate = 3
		frost.Lifetime = NumberRange.new(0.8, 1.4)
		frost.Speed = NumberRange.new(0.2, 0.6)
		frost.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 * s), NumberSequenceKeypoint.new(1, 0) })
		frost.Parent = main
	end
	roundParts(model) -- 새로 붙인 뼈 등도 둥글게
end

-- 테마에 맞는 장식 재질/색 (뿔, 가시, 날개)
local function ornamentStyle(f, rc)
	local id = f.BiomeId
	if id == "Ice" or id == "Crystal" then
		return { Color = Color3.fromRGB(200, 245, 255), Glass = true, Transparency = 0.15 }
	elseif id == "Lava" or id == "Vent" then
		return { Color = Color3.fromRGB(255, 110, 30), Glow = true }
	elseif id == "Bone" then
		return { Color = Color3.fromRGB(240, 235, 220) }
	elseif id == "Ruins" or id == "Pearl" then
		return { Color = if id == "Ruins" then GOLD else Color3.fromRGB(255, 240, 250), Mat = if id == "Ruins" then "Foil" else nil }
	elseif id == "Glow" or id == "Storm" or id == "Void" or id == "Cosmic" or id == "Abyss" then
		return { Color = lighter(f.Color, 0.3), Glow = true, Transparency = 0.2 }
	end
	return { Color = lighter(rc, 0.35) }
end

-------------------------------------------------------------------------------
-- 꾸밈 장식: 얕은 곳의 흔한 물고기는 아무것도 없이 자연스럽게,
-- 깊은 바이옴 + 좋은 등급일수록 (fancyOf) 하나씩 더 붙는다. 재질과 색은 바이옴 테마를 따른다.
-- 장식은 모두 몸 표면(머리 위, 등, 옆구리)에 뿌리가 붙어 있다.
--   2~ 지느러미 끝 색 / 3~ 반짝이 / 4.5~ 긴 꼬리 / 5~ 등 가시 / 6~ 뿔 / 7~ 오라
--   8~ 머리 볏 / 9~ 날개 / 10~ 후광 / 11~ 왕관, 불꽃 / 무한: 무지개
-------------------------------------------------------------------------------
local function rarityOrnaments(m, f, s, info, _c, body)
	local r = f.Rarity
	local fancy = fancyOf(f)
	local rc = Rarities.List[r].Color
	local rainbow = r >= 12
	local st = ornamentStyle(f, rc)
	local function colorAt(i)
		return if rainbow then RAINBOW[(i - 1) % #RAINBOW + 1] else st.Color
	end
	local function opts(extra)
		local o = { Glow = st.Glow, Glass = st.Glass, Transparency = st.Transparency, Mat = st.Mat, Role = "Ornament" }
		for k, v in extra or {} do
			o[k] = v
		end
		return o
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
		sparkle.Color = ColorSequence.new(st.Color, rc)
		sparkle.LightEmission = 0.8
		sparkle.Rate = 2 + fancy
		sparkle.Lifetime = NumberRange.new(0.5, 1)
		sparkle.Speed = NumberRange.new(0.3, 1)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + s * 0.08), NumberSequenceKeypoint.new(1, 0) })
		sparkle.Parent = body
	end

	-- 등 가시: 등 표면에서 뒤로 누운 가시 (뿌리가 몸 안)
	if fancy >= 5 then
		for i, cf in info.Back do
			local h = (0.45 + fancy * 0.05) * s
			P(m, Vector3.new(0.16 * s, h, 0.3 * s), cf * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, h * 0.35, 0), colorAt(i), opts())
		end
		if not body:FindFirstChildOfClass("PointLight") then
			addLight(body, st.Color, 8 + s * 2, 1 + fancy * 0.08)
		end
	end

	-- 머리 뿔: 머리 위에서 뒤로 휘어짐 (세 마디)
	if fancy >= 6 then
		for _, side in { -1, 1 } do
			local cf = head * CFrame.new(side * 0.2 * s, -0.06 * s, 0.05 * s) * CFrame.Angles(math.rad(45), math.rad(side * 18), 0)
			for seg = 1, 3 do
				local len = (0.32 + fancy * 0.02) * s
				local t = (0.22 - seg * 0.05) * s
				P(m, Vector3.new(t, t, len * 1.15), cf * CFrame.new(0, 0, len / 2), colorAt(seg), opts())
				cf = cf * CFrame.new(0, 0, len * 0.85) * CFrame.Angles(math.rad(-25), 0, 0)
			end
		end
	end

	if fancy >= 7 then
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "Aura"
		aura.LightEmission = 1
		aura.Color = if rainbow then ColorSequence.new({ ColorSequenceKeypoint.new(0, RAINBOW[1]), ColorSequenceKeypoint.new(0.33, RAINBOW[3]), ColorSequenceKeypoint.new(0.66, RAINBOW[5]), ColorSequenceKeypoint.new(1, RAINBOW[6]) }) else ColorSequence.new(st.Color, rc)
		aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * s), NumberSequenceKeypoint.new(1, 0) })
		aura.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		aura.Lifetime = NumberRange.new(0.8, 1.6)
		aura.Speed = NumberRange.new(0.3, 1.2)
		aura.SpreadAngle = Vector2.new(180, 180)
		aura.Rate = 3 + (fancy - 7) * 3
		aura.Parent = body
	end

	-- 머리 볏 (부채처럼 펼친 얇은 지느러미 3장)
	if fancy >= 8 then
		for k = -1, 1 do
			local cf = head * CFrame.new(0, -0.08 * s, 0.1 * s) * CFrame.Angles(math.rad(-60 + k * 22), 0, 0)
			P(m, Vector3.new(0.05 * s, 0.35 * s, (0.7 + (1 - math.abs(k)) * 0.3) * s), cf * CFrame.new(0, 0, 0.35 * s), colorAt(k + 2), opts({ Transparency = math.max(st.Transparency or 0, 0.15) }))
		end
	end

	-- 날개: 옆구리 표면에 뿌리 (테마 재질)
	if fancy >= 9 then
		local wingScale = 0.8 + (fancy - 9) * 0.15
		for _, side in { -1, 1 } do
			local root = CFrame.new(side * sideX * 0.85, sideY + H * 0.2, -info.Len * 0.05)
			for k = 0, 4 do
				local len = (1.1 + k * 0.28) * s * wingScale
				local cf = root * CFrame.Angles(0, 0, side * math.rad(18 + k * 13)) * CFrame.Angles(math.rad(-6 + k * 6), 0, 0)
				P(m, Vector3.new(len, 0.06 * s, 0.42 * s), cf * CFrame.new(side * len * 0.45, 0, 0), if k % 2 == 0 then colorAt(k + 1) else lighter(colorAt(k + 1), 0.4), opts({ Transparency = math.max(st.Transparency or 0, 0.1) }))
			end
		end
	end

	-- 후광: 머리 위의 빛 고리
	if fancy >= 10 then
		for i = 0, 13 do
			local a = i / 14 * math.pi * 2
			P(m, Vector3.new(0.18, 0.08, 0.34) * s, head * CFrame.new(math.cos(a) * 0.6 * s, 0.9 * s, math.sin(a) * 0.6 * s) * CFrame.Angles(0, -a, 0), if rainbow then colorAt(i) else Color3.fromRGB(255, 245, 180), { Glow = true, Role = "Ornament" })
		end
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rc
		sparkles.Parent = body
	end

	-- 왕관 (머리 위에 얹음) + 불꽃
	if fancy >= 11 then
		P(m, Vector3.new(0.85 * s, 0.16 * s, 0.7 * s), head * CFrame.new(0, 0.06 * s, -0.05 * s), GOLD, { Mat = "Foil", Role = "Ornament", Block = true })
		for i = 0, 4 do
			local a = (i - 2) * 0.4
			wedgeFin(m, Vector3.new(0.1 * s, (0.35 + (if i == 2 then 0.2 else 0)) * s, 0.22 * s), head * CFrame.new(math.sin(a) * 0.38 * s, 0.3 * s + (if i == 2 then 0.1 * s else 0), -math.cos(a) * 0.25 * s) * CFrame.Angles(0, a, 0), GOLD, false)
		end
		ball(m, 0.2 * s, head * CFrame.new(0, 0.22 * s, -0.42 * s), colorAt(3), { Glow = true, Role = "Ornament" })
		if r >= 10 then
			local fire = Instance.new("Fire")
			fire.Color = rc
			fire.SecondaryColor = lighter(rc, 0.6)
			fire.Size = 2 + s * 1.2
			fire.Heat = 5
			fire.Parent = body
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
		rarityOrnaments(model, fish, scale, info, fish.Color, body)
		model.PrimaryPart = body
		roundParts(model)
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
		applyTheme(model, fish, scale, info, body)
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
