--!nocheck
-- 물고기 임시 모델 (레고 블록). 머리는 -Z 방향.
-- 종류(Kind)마다 모양이 다르다: 물고기, 복어, 해마, 상어, 고래, 용, 리바이어던, 크라켄, 아귀, 황새치,
--   장어, 해파리, 문어, 게, 거북, 가오리, 정령, 수호자, 불사조, 심연의 눈
-- 깊은 바이옴일수록 바이옴 장식이 붙고(얼음 결정, 용암 빛, 금 갑옷 ...),
-- 좋은 등급일수록 뿔, 등 가시, 빛나는 눈, 날개 지느러미, 왕관 고리가 붙어 신화 속 괴물처럼 된다.
-- 나중에 진짜 모델로 바꾸려면 ReplicatedStorage.FishModels 폴더에
-- 물고기 이름과 같은 이름의 Model 을 넣으면 그 모델을 쓴다. (PrimaryPart 지정, 머리는 -Z)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
-- 등급 장식 (좋을수록 신화 속 괴물처럼)
-------------------------------------------------------------------------------
local function rarityOrnaments(m, f, s, info, c)
	local r = f.Rarity
	local rarityColor = Rarities.List[r].Color
	local head = info.Head
	if r >= 6 then -- 신화: 뿔
		for _, side in { -1, 1 } do
			P(m, Vector3.new(0.18, 0.18, 0.9 + r * 0.06) * s, head * CFrame.new(side * 0.3 * s, 0.25 * s, 0.2 * s) * CFrame.Angles(math.rad(40), math.rad(side * 20), 0), lighter(c, 0.7))
		end
	end
	if r >= 8 then -- 고대: 등 가시
		for _, cf in info.Back do
			wedgeFin(m, Vector3.new(0.15, 0.6, 0.6) * s, cf * CFrame.new(0, 0.3 * s, 0), darker(c, 0.35), r >= 9)
		end
	end
	if r >= 10 then -- 천상: 빛나는 날개 지느러미
		for _, side in { -1, 1 } do
			P(m, Vector3.new(2 + r * 0.1, 0.1, 1.2) * s, info.Side * CFrame.new(side * 0.8 * s - info.Side.X + side * info.Side.X, 0.5 * s, 0) * CFrame.Angles(0, 0, math.rad(side * 30)), rarityColor, { Glow = true, Transparency = 0.2 })
		end
	end
	if r >= 11 then -- 신성: 머리 위 왕관 고리
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			P(m, Vector3.new(0.3, 0.3, 0.3) * s, head * CFrame.new(math.cos(a) * 0.8 * s, 1.2 * s, math.sin(a) * 0.8 * s), if r >= 12 then RAINBOW[i % #RAINBOW + 1] else GOLD, { Glow = true })
		end
	end
	if r >= 12 then -- 무한: 무지개 띠
		for i, col in RAINBOW do
			P(m, Vector3.new(0.06, 0.12, info.Len * 0.5), info.Side * CFrame.new(0.08 * s, (i - 3.5) * 0.12 * s, 0), col, { Glow = true })
		end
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
		rarityOrnaments(model, fish, scale, info, fish.Color)
		if fish.Rarity >= 7 and not body:FindFirstChildOfClass("PointLight") then
			local light = Instance.new("PointLight")
			light.Color = rarity.Color
			light.Range = 10 + scale * 2
			light.Brightness = 2
			light.Parent = body
		end
		if fish.Rarity >= 5 then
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
	Lego.Apply(m)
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
