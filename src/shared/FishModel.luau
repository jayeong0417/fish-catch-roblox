--!nocheck
-- 물고기 임시 모델 (레고 블록). 머리는 -Z 방향.
-- 종류(Kind)마다 모양이 다르다: 물고기, 복어, 해마, 상어, 고래, 용, 리바이어던, 크라켄, 아귀, 황새치,
--   장어, 해파리, 문어, 게, 거북, 가오리, 정령, 수호자, 불사조, 심연의 눈
-- 깊은 바이옴일수록 바이옴 장식이 붙고(얼음 결정, 용암 빛, 금 갑옷 ...),
-- 좋은 등급일수록 뿔, 등 가시, 빛나는 눈, 날개 지느러미, 왕관 고리가 붙어 신화 속 괴물처럼 된다.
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

-- 꼬리: 두 갈래 (fork 가 클수록 갈라짐)
local function tail(model, c, s, z: number, height: number, fork: number)
	for _, side in { -1, 1 } do
		P(model, Vector3.new(0.18, height * 0.6, 0.9) * s, CFrame.new(0, side * height * 0.22 * s, z * s) * CFrame.Angles(math.rad(side * -fork), 0, 0), c)
	end
end

-- 삼각 지느러미 (WedgePart)
local function wedgeFin(model, size: Vector3, cf: CFrame, color, glow)
	return P(model, size, cf, color, { Wedge = true, Glow = glow })
end

-------------------------------------------------------------------------------
-- 종류별 모양. 반환: body, info { Head = 머리 위 CFrame, Back = { 등 위 CFrame 들 }, Side = 옆 지느러미 CFrame, Len = 길이 }
-------------------------------------------------------------------------------
local B = {}

function B.fish(m, c, s, f)
	local body = P(m, Vector3.new(1, 1.5, 2.4) * s, CFrame.new(), c)
	P(m, Vector3.new(1.04, 0.5, 2) * s, CFrame.new(0, -0.5 * s, 0.05 * s), lighter(c, 0.45))
	P(m, Vector3.new(0.85, 1, 0.55) * s, CFrame.new(0, -0.05 * s, -1.4 * s), c)
	P(m, Vector3.new(1.06, 1.3, 0.3) * s, CFrame.new(0, 0.05 * s, -0.55 * s), lighter(c, 0.7))
	if f.Rarity >= 3 then
		P(m, Vector3.new(1.06, 1.2, 0.25) * s, CFrame.new(0, 0.05 * s, 0.45 * s), darker(c, 0.25))
	end
	P(m, Vector3.new(0.5, 0.7, 0.5) * s, CFrame.new(0, 0, 1.4 * s), c)
	tail(m, darker(c, 0.15), s, 1.95, 1.6 + f.Rarity * 0.05, 18 + f.Rarity * 2)
	wedgeFin(m, Vector3.new(0.2, 0.8, 1.4) * s, CFrame.new(0, 1.1 * s, 0.1 * s), darker(c, 0.15))
	for _, side in { -1, 1 } do
		P(m, Vector3.new(0.5, 0.15, 0.7) * s, CFrame.new(side * 0.7 * s, -0.3 * s, -0.3 * s) * CFrame.Angles(0, 0, math.rad(side * -20)), darker(c, 0.15))
	end
	eyes(m, s, CFrame.new(0, 0.25 * s, -0.95 * s), 0.5)
	return body, { Head = CFrame.new(0, 0.75 * s, -1 * s), Back = { CFrame.new(0, 0.8 * s, -0.4 * s), CFrame.new(0, 0.8 * s, 0.5 * s) }, Side = CFrame.new(0.55 * s, 0.1 * s, 0), Len = 2.4 * s }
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
local function biomeAccent(m, f, s, info)
	if f.Rarity < 3 or #info.Back == 0 then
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
-- 등급 장식: 좋을수록 신화 / 전설 속 괴물처럼 (뽑으면 소리 지를 만큼)
--   일반~   : 옆구리 비늘 무늬
--   고급~   : 빛나는 줄무늬, 흩날리는 꼬리 리본, 긴 수염
--   에픽~   : 뿔, 등을 따라 불꽃 갈기, 빛 오라
--   신화~   : 크리스탈 가시, 금속 갑옷, 몸을 감싸는 룬 고리
--   고대~   : 깃털 날개 (3겹), 머리 위 후광, 반짝이
--   천상~   : 불꽃에 휩싸임, 황금 왕관, 둥둥 떠 있는 빛 구슬
--   무한    : 모든 장식이 무지개, 룬 고리 2개, 무지개 오라
-------------------------------------------------------------------------------
local function rarityOrnaments(m, f, s, info, c, body)
	local r = f.Rarity
	local rc = Rarities.List[r].Color
	local rainbow = r >= 12
	local function colorAt(i)
		return if rainbow then RAINBOW[(i - 1) % #RAINBOW + 1] else rc
	end
	local boxCf, size = m:GetBoundingBox()
	local ctr = boxCf.Position
	local L, H, W = size.Z, size.Y, size.X
	local head = info.Head
	local sideX = math.max(math.abs(info.Side.Position.X), W * 0.35)
	local sideY = info.Side.Position.Y
	local front = ctr.Z - L / 2
	local back = ctr.Z + L / 2

	-- 고급~: 옆구리 비늘 (마름모 타일)
	if r >= 1 then
		local cols = math.clamp(math.floor(info.Len / (0.55 * s)), 2, 6)
		for _, side in { -1, 1 } do
			for row = -1, 1 do
				for col = 0, cols - 1 do
					local z = -info.Len * 0.3 + (col + (if row == 0 then 0.5 else 0)) * (info.Len * 0.6 / cols)
					local pos = Vector3.new(side * (sideX + 0.03 * s), sideY + row * 0.3 * s, z)
					P(m, Vector3.new(0.05, 0.26, 0.26) * s, CFrame.new(pos) * CFrame.Angles(math.rad(45), 0, 0), if (row + col) % 2 == 0 then lighter(c, 0.3) else darker(c, 0.12))
				end
			end
		end
	end

	-- 고급~: 빛나는 줄무늬, 꼬리 리본, 수염
	if r >= 2 then
		for _, side in { -1, 1 } do
			for k, dy in { 0.42, -0.42 } do
				P(m, Vector3.new(0.06, 0.07, info.Len * 0.6), CFrame.new(side * (sideX + 0.06 * s), sideY + dy * s, 0), colorAt(k + (if side > 0 then 2 else 0)), { Glow = true })
			end
		end
		-- 흩날리는 꼬리 리본 3가닥
		for k = -1, 1 do
			local cf = CFrame.new(0, ctr.Y + k * 0.35 * s, back - 0.2 * s)
			local len = (1.2 + r * 0.08) * s
			for seg = 1, 3 do
				local w = (0.5 - seg * 0.12) * s
				cf = cf * CFrame.Angles(math.rad(k * 14 + (if seg % 2 == 0 then 10 else -10)), math.rad(k * 8), 0)
				P(m, Vector3.new(0.05, w, len), cf * CFrame.new(0, 0, len / 2), if seg % 2 == 1 then colorAt(k + 2) else lighter(c, 0.4), { Glow = seg % 2 == 1, Transparency = 0.15 + seg * 0.1 })
				cf = cf * CFrame.new(0, 0, len)
			end
		end
		-- 긴 수염 2가닥
		for _, side in { -1, 1 } do
			local cf = CFrame.new(side * W * 0.3, ctr.Y - H * 0.15, front + 0.3 * s) * CFrame.Angles(0, math.rad(side * 35), 0)
			for seg = 1, 3 do
				local len = 0.7 * s
				cf = cf * CFrame.Angles(math.rad(-12), math.rad(side * 15), 0)
				P(m, Vector3.new(0.07, 0.07, len) * Vector3.new(s, s, 1), cf * CFrame.new(0, 0, -len / 2), lighter(rc, 0.3), { Glow = seg == 3 })
				cf = cf * CFrame.new(0, 0, -len)
			end
		end
	end

	-- 에픽~: 뿔, 불꽃 갈기, 오라
	if r >= 4 then
		for _, side in { -1, 1 } do
			local cf = head * CFrame.new(side * 0.32 * s, 0.15 * s, 0.1 * s) * CFrame.Angles(math.rad(35), math.rad(side * 22), 0)
			for seg = 1, 3 do
				local len = (0.5 + r * 0.03) * s
				local t = 0.26 - seg * 0.06
				P(m, Vector3.new(t, t, len) * Vector3.new(s, s, 1), cf * CFrame.new(0, 0, len / 2), if seg == 3 then lighter(rc, 0.5) else lighter(c, 0.75), { Glow = seg == 3 })
				cf = cf * CFrame.new(0, 0, len) * CFrame.Angles(math.rad(-25), 0, 0)
			end
		end
		-- 등을 따라 불꽃 갈기
		local n = math.clamp(math.floor(info.Len / (0.45 * s)), 4, 10)
		for i = 0, n - 1 do
			local z = -info.Len * 0.4 + i * (info.Len * 0.8 / (n - 1))
			local h = (0.5 + 0.5 * math.sin(i / (n - 1) * math.pi)) * (0.8 + r * 0.06) * s
			wedgeFin(m, Vector3.new(0.12 * s, h, 0.5 * s), CFrame.new(0, ctr.Y + H / 2 - 0.1 * s + h / 2, z), colorAt(i), true)
		end
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "Aura"
		aura.LightEmission = 1
		aura.Color = if rainbow then ColorSequence.new({ ColorSequenceKeypoint.new(0, RAINBOW[1]), ColorSequenceKeypoint.new(0.33, RAINBOW[3]), ColorSequenceKeypoint.new(0.66, RAINBOW[5]), ColorSequenceKeypoint.new(1, RAINBOW[6]) }) else ColorSequence.new(rc)
		aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4 * s), NumberSequenceKeypoint.new(1, 0) })
		aura.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		aura.Lifetime = NumberRange.new(0.8, 1.6)
		aura.Speed = NumberRange.new(0.5, 2)
		aura.SpreadAngle = Vector2.new(180, 180)
		aura.Rate = 4 + (r - 4) * 3
		aura.Parent = body
	end

	-- 신화~: 크리스탈 가시, 금속 갑옷, 룬 고리
	if r >= 6 then
		for i, cf in info.Back do
			local h = (1 + r * 0.08) * s
			P(m, Vector3.new(0.35 * s, h, 0.35 * s), cf * CFrame.new(0, h * 0.45, 0) * CFrame.Angles(0, math.rad(45), math.rad((i % 2 - 0.5) * 20)), colorAt(i), { Glass = true, Transparency = 0.15 })
			P(m, Vector3.new(0.12 * s, h * 0.8, 0.12 * s), cf * CFrame.new(0, h * 0.45, 0) * CFrame.Angles(0, 0, math.rad((i % 2 - 0.5) * 20)), lighter(colorAt(i), 0.5), { Glow = true })
		end
		-- 머리 갑옷 (금속)
		P(m, Vector3.new(W * 0.8, 0.18 * s, 0.9 * s), head * CFrame.new(0, -0.05 * s, 0), if f.Biome == 8 or r >= 10 then GOLD else Color3.fromRGB(190, 195, 210), { Mat = "Foil" })
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.1 * s, H * 0.5, 0.7 * s), CFrame.new(side * (sideX + 0.1 * s), sideY, -info.Len * 0.35), if f.Biome == 8 or r >= 10 then GOLD else Color3.fromRGB(190, 195, 210), { Mat = "Foil" })
		end
		-- 몸을 감싸는 룬 고리 (가로 고리, 무한은 세로 고리도)
		local radius = math.max(W, H) * 0.62 + 0.5 * s
		local rings = if rainbow then 2 else 1
		for ring = 1, rings do
			local tiles = 16
			for i = 0, tiles - 1 do
				local a = i / tiles * math.pi * 2
				local pos, look
				if ring == 1 then
					pos = ctr + Vector3.new(math.cos(a) * radius, math.sin(a) * radius, 0)
				else
					pos = ctr + Vector3.new(math.cos(a) * radius * 1.15, 0, math.sin(a) * radius * 1.15)
				end
				look = CFrame.lookAt(pos, ctr)
				P(m, Vector3.new(0.5 * s, 0.12 * s, 0.06 * s), look * CFrame.Angles(0, 0, math.rad(90)), colorAt(i), { Glow = i % 2 == 0, Transparency = if i % 2 == 0 then 0.1 else 0.4 })
			end
		end
	end

	-- 고대~: 깃털 날개 3겹, 후광, 반짝이
	if r >= 8 then
		local wingScale = 1 + (r - 8) * 0.18
		for _, side in { -1, 1 } do
			local root = CFrame.new(side * sideX, ctr.Y + H * 0.2, -info.Len * 0.1)
			for layer = 0, 2 do
				for k = 0, 4 do
					local len = (1.4 + k * 0.35 - layer * 0.3) * s * wingScale
					local angle = math.rad(15 + k * 14 + layer * 6)
					local cf = root * CFrame.Angles(0, 0, side * angle) * CFrame.Angles(math.rad(-8 + k * 6), 0, 0)
					local color = if layer == 0 then WHITE else colorAt(k + layer)
					P(m, Vector3.new(len, 0.06 * s, (0.45 - layer * 0.08) * s), cf * CFrame.new(side * len / 2, layer * 0.08 * s, layer * 0.15 * s), color, { Glow = layer == 1, Glass = layer == 2, Transparency = layer * 0.15 })
				end
			end
		end
		-- 머리 위 후광
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			P(m, Vector3.new(0.22, 0.1, 0.4) * s, head * CFrame.new(math.cos(a) * 0.75 * s, 1.1 * s, math.sin(a) * 0.75 * s) * CFrame.Angles(0, -a, 0), if rainbow then colorAt(i) else Color3.fromRGB(255, 245, 180), { Glow = true })
		end
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rc
		sparkles.Parent = body
	end

	-- 천상~: 불꽃, 황금 왕관, 빛 구슬
	if r >= 10 then
		local fire = Instance.new("Fire")
		fire.Color = rc
		fire.SecondaryColor = lighter(rc, 0.6)
		fire.Size = 2 + s * 1.5
		fire.Heat = 6
		fire.Parent = body
		for i = 0, 4 do
			local a = (i - 2) * 0.35
			wedgeFin(m, Vector3.new(0.15 * s, (0.6 + (if i == 2 then 0.4 else 0)) * s, 0.35 * s), head * CFrame.new(math.sin(a) * 0.5 * s, 0.45 * s, -math.cos(a) * 0.2 * s) * CFrame.Angles(0, a, 0), GOLD, false)
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			ball(m, 0.4 * s, CFrame.new(ctr + Vector3.new(math.cos(a) * (W * 0.9 + s), H * 0.6, math.sin(a) * (L * 0.45 + 0.5 * s))), colorAt(i), { Glow = true })
		end
	end

	-- 바이옴 특별 효과 (좋은 등급)
	if r >= 7 then
		if f.Biome == 7 and r < 10 then
			local fire = Instance.new("Fire")
			fire.Color = Color3.fromRGB(255, 120, 30)
			fire.SecondaryColor = Color3.fromRGB(255, 220, 80)
			fire.Size = 1.5 + s
			fire.Heat = 4
			fire.Parent = body
		elseif f.Biome == 4 then
			-- 얼음 왕관
			for i = 0, 5 do
				local a = i / 6 * math.pi * 2
				P(m, Vector3.new(0.25, 0.9, 0.25) * s, head * CFrame.new(math.cos(a) * 0.45 * s, 0.4 * s, math.sin(a) * 0.45 * s) * CFrame.Angles(math.cos(a) * 0.3, 0, math.sin(a) * 0.3), Color3.fromRGB(200, 245, 255), { Glass = true, Transparency = 0.1 })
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

local function addLight(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
	return l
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
		if fish.Rarity >= 5 and not body:FindFirstChildOfClass("PointLight") then
			local light = Instance.new("PointLight")
			light.Color = rarity.Color
			light.Range = 10 + scale * 2
			light.Brightness = 2
			light.Parent = body
		end
		if fish.Rarity >= 3 then
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparkle.Color = ColorSequence.new(rarity.Color)
			sparkle.Rate = 4 + fish.Rarity * 2
			sparkle.Lifetime = NumberRange.new(0.6, 1.2)
			sparkle.Speed = NumberRange.new(1, 3)
			sparkle.Size = NumberSequence.new(0.3 + scale * 0.1)
			sparkle.Parent = body
		end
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
-- 미끼 모델 (미끼마다 모양이 다름). Model 을 돌려준다 (PrimaryPart = 가운데)
-------------------------------------------------------------------------------
function FishModel.BuildBait(baitId: string)
	local bait = Baits.Get(baitId) or Baits.Get(Baits.Default)
	local m = Instance.new("Model")
	m.Name = "Bait_" .. bait.Id
	local c = bait.Color
	local glow = bait.Neon
	local s = bait.Size
	local core
	if bait.Id == "worm" or bait.Id == "goldWorm" then
		-- 꿈틀 지렁이: 마디 5개
		for i = 0, 4 do
			local p = P(m, Vector3.new(0.4, 0.4, 0.5) * s, CFrame.new(math.sin(i * 1.2) * 0.25 * s, math.cos(i * 0.9) * 0.15 * s, (i - 2) * 0.42 * s), if i % 2 == 0 then c else darker(c, 0.12), { Glow = glow and i % 2 == 0 })
			if i == 2 then
				core = p
			end
		end
		P(m, Vector3.new(0.44, 0.44, 0.15) * s, CFrame.new(0, 0, -0.2 * s), lighter(c, 0.3))
	elseif bait.Id == "shrimp" or bait.Id == "rainbowShrimp" then
		for i = 0, 4 do
			local col = if bait.Id == "rainbowShrimp" then RAINBOW[i + 1] else (if i % 2 == 0 then c else lighter(c, 0.25))
			local p = P(m, Vector3.new(0.6 - i * 0.07, 0.55 - i * 0.06, 0.4) * s, CFrame.new(0, -i * i * 0.04 * s, (i - 2) * 0.35 * s) * CFrame.Angles(math.rad(-i * 12), 0, 0), col, { Glow = glow })
			if i == 2 then
				core = p
			end
		end
		P(m, Vector3.new(0.6, 0.1, 0.35) * s, CFrame.new(0, -0.7 * s, 0.9 * s) * CFrame.Angles(math.rad(-60), 0, 0), lighter(c, 0.2))
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.04, 0.04, 1.2) * s, CFrame.new(side * 0.15 * s, 0.2 * s, -1.3 * s) * CFrame.Angles(math.rad(20), math.rad(side * 15), 0), darker(c, 0.2))
			ball(m, 0.14 * s, CFrame.new(side * 0.18 * s, 0.25 * s, -0.75 * s), BLACK)
		end
	elseif bait.Id == "squid" then
		core = P(m, Vector3.new(0.6, 0.6, 1) * s, CFrame.new(), c)
		wedgeFin(m, Vector3.new(0.1, 0.4, 0.5) * s, CFrame.new(0, 0.3 * s, 0.3 * s), lighter(c, 0.2))
		for i = 0, 3 do
			P(m, Vector3.new(0.1, 0.1, 0.7) * s, CFrame.new((i - 1.5) * 0.14 * s, -0.1 * s, -0.8 * s) * CFrame.Angles(math.rad(-10 + i * 6), 0, 0), Color3.fromRGB(240, 200, 200))
		end
	elseif bait.Id == "spoon" then
		core = ball(m, 1 * s, CFrame.new(), c, { Glow = true })
		core.Size = Vector3.new(0.7, 0.25, 1.1) * s
		core.Shape = Enum.PartType.Block
		P(m, Vector3.new(0.5, 0.27, 0.8) * s, CFrame.new(), Color3.fromRGB(255, 80, 80))
		P(m, Vector3.new(0.06, 0.06, 0.5) * s, CFrame.new(0, -0.1 * s, 0.8 * s), Color3.fromRGB(80, 80, 90))
		P(m, Vector3.new(0.06, 0.4, 0.06) * s, CFrame.new(0, -0.3 * s, 1.05 * s), Color3.fromRGB(80, 80, 90))
	elseif bait.Id == "starLure" then
		core = ball(m, 0.6 * s, CFrame.new(), lighter(c, 0.4), { Glow = true })
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			P(m, Vector3.new(0.25, 0.25, 0.7) * s, CFrame.lookAt(Vector3.zero, Vector3.new(math.cos(a), math.sin(a), 0)) * CFrame.new(0, 0, -0.45 * s), c, { Glow = true })
		end
	else -- 우주 진주
		core = ball(m, 1 * s, CFrame.new(), c, { Glow = true })
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			P(m, Vector3.new(0.12, 0.12, 0.12) * s, CFrame.new(math.cos(a) * 0.8 * s, math.sin(a) * 0.15 * s, math.sin(a) * 0.8 * s), WHITE, { Glow = true })
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
		end
	end
	m.PrimaryPart = core
	-- 미끼는 레고 느낌 없이 매끈하게 (반짝이는 미끼는 살짝 금속 느낌)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Material = if bait.Id == "spoon" then Enum.Material.Metal else Enum.Material.SmoothPlastic
			d.TopSurface = Enum.SurfaceType.Smooth
			d.BottomSurface = Enum.SurfaceType.Smooth
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Glow") then
			d.Material = Enum.Material.Neon
		end
	end
	if glow then
		local light = Instance.new("PointLight")
		light.Color = c
		light.Range = 6
		light.Brightness = 1.5
		light.Parent = core
	end
	return m
end

return FishModel
