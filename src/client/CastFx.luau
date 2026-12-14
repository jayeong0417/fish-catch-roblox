--!nocheck
-- 미끼가 손에서 물까지 날아가는 연출.
--   미끼 종류마다 이펙트 느낌이 다르다 (물방울 / 바람 / 금속 번쩍 / 프리즘 / 불꽃 / 빛 / 별 / 룬 / 우주 / 무지개)
--   던질 때마다 날아가는 모양이 바뀐다 (나선 / 지그재그 / 코르크 따개 / 데굴데굴) → 매번 조금씩 다름
--   좋은 미끼(높은 Tier)일수록 꼬리가 굵고, 빛 구슬과 번개가 많아지고, 착수 폭발이 크다.
-- 사용: local fx = CastFx.new(folder, baitModel, baitInfo, info, isMine, shake)
--        fx:Update(t, a, pos, dt) (날아가는 동안 매 프레임) / fx:Splash(surface) / fx:Destroy()
local TweenService = game:GetService("TweenService")

local CastFx = {}
CastFx.__index = CastFx

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local RAINBOW = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 160, 30), Color3.fromRGB(255, 230, 50), Color3.fromRGB(60, 220, 90), Color3.fromRGB(60, 140, 255), Color3.fromRGB(170, 80, 255) }

local FLAVOR_OF_STYLE = {
	worm = "water", dough = "water", corn = "water", shrimp = "water", bug = "water", roe = "water", squid = "water", minnow = "water", crab = "water",
	fly = "wind", feather = "wind",
	spoon = "metal", jig = "metal", trident = "metal",
	crystal = "prism", gem = "prism", shell = "prism", pearl = "prism",
	flame = "fire",
	jelly = "glow", lantern = "glow", orb = "glow",
	star = "star", comet = "star",
	rune = "rune",
	galaxy = "cosmic",
}

-- 느낌별 색 (꼬리 색 순서), 빛 구슬 색
local FLAVORS = {
	water = { Trail = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 220, 255), Color3.fromRGB(40, 140, 255) }, Particle = Color3.fromRGB(160, 230, 255), Bolts = false },
	wind = { Trail = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 255, 200), Color3.fromRGB(90, 220, 160) }, Particle = Color3.fromRGB(220, 255, 230), Bolts = false },
	metal = { Trail = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(220, 225, 240), Color3.fromRGB(140, 150, 180) }, Particle = Color3.fromRGB(255, 255, 255), Bolts = true },
	prism = { Trail = RAINBOW, Particle = Color3.fromRGB(220, 250, 255), Bolts = false },
	fire = { Trail = { Color3.fromRGB(255, 255, 200), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 50, 10) }, Particle = Color3.fromRGB(255, 140, 30), Bolts = false, Fire = true },
	glow = { Trail = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 255, 230), Color3.fromRGB(180, 100, 255) }, Particle = Color3.fromRGB(150, 255, 230), Bolts = false },
	star = { Trail = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 240, 150), Color3.fromRGB(120, 200, 255) }, Particle = Color3.fromRGB(255, 245, 170), Bolts = true },
	rune = { Trail = { Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 200, 80), Color3.fromRGB(120, 230, 255) }, Particle = Color3.fromRGB(255, 220, 120), Bolts = true, Ring = true },
	cosmic = { Trail = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 120, 255), Color3.fromRGB(40, 20, 120) }, Particle = Color3.fromRGB(200, 160, 255), Bolts = true, Ring = true },
	rainbow = { Trail = RAINBOW, Particle = Color3.fromRGB(255, 255, 255), Bolts = true },
}

local MOTIONS = { "helix", "zigzag", "corkscrew", "tumble" }

local function seq(colors)
	local kps = {}
	for i, c in colors do
		table.insert(kps, ColorSequenceKeypoint.new((i - 1) / math.max(1, #colors - 1), c))
	end
	if #kps == 1 then
		table.insert(kps, ColorSequenceKeypoint.new(1, colors[1]))
	end
	return ColorSequence.new(kps)
end

function CastFx.new(folder, bait, baitInfo, info, isMine, shake)
	local self = setmetatable({}, CastFx)
	self.Folder = folder
	self.Bait = bait
	self.Root = bait.PrimaryPart
	self.IsMine = isMine
	self.Shake = shake
	self.Items = {}
	self.Tier = baitInfo.Tier or 1
	self.K = math.clamp(self.Tier / 12, 0.08, 1)
	local flavorName = if baitInfo.Rainbow then "rainbow" else (FLAVOR_OF_STYLE[baitInfo.Style] or "water")
	self.FlavorName = flavorName
	self.Flavor = FLAVORS[flavorName]
	self.Color = baitInfo.Color
	self.Motion = MOTIONS[math.random(1, #MOTIONS)]
	self.Arc = 18 + math.random() * 14 -- 포물선 높이도 매번 조금씩
	self.Side = if math.random() < 0.5 then -1 else 1
	local dir = info.Surface - info.Start
	dir = Vector3.new(dir.X, 0, dir.Z)
	self.Dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, -1)
	self.Right = self.Dir:Cross(Vector3.yAxis)
	self.GhostT = 0
	self.BoltT = 0

	-- 날아가는 동안 미끼를 크게
	self.BaitScale = 1.4 + self.K * 0.6
	pcall(function()
		bait:ScaleTo(self.BaitScale)
	end)

	self:Launch(info.Start)
	self:BuildTrails()
	self:BuildOrbiters()
	return self
end

function CastFx:Part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		p[k] = v
	end
	p.Parent = self.Folder
	return p
end

function CastFx:Temp(part, life)
	task.delay(life, function()
		part:Destroy()
	end)
	return part
end

function CastFx:Burst(pos, colors, count, speed, size, life)
	local holder = self:Part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(pos), Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	e.Color = seq(colors)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Rate = 0
	e.Parent = holder
	e:Emit(count)
	self:Temp(holder, life + 0.2)
end

function CastFx:Ring(cf, color, from, to, time)
	local r = self:Part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, from, from), CFrame = cf, Color = color, Transparency = 0.1 })
	TweenService:Create(r, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.05, to, to), Transparency = 1 }):Play()
	self:Temp(r, time + 0.05)
end

-- 손에서 터지는 출발 연출
function CastFx:Launch(start)
	local c = self.Flavor.Trail[2]
	local flash = self:Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = CFrame.new(start), Color = Color3.new(1, 1, 1), Transparency = 0 })
	TweenService:Create(flash, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = Vector3.one * (5 + self.K * 5), Transparency = 1, Color = c }):Play()
	self:Temp(flash, 0.35)
	local face = CFrame.lookAt(start, start + self.Dir) * CFrame.Angles(0, math.rad(90), 0)
	for k = 0, 2 do
		task.delay(k * 0.06, function()
			self:Ring(face, if k == 1 then Color3.new(1, 1, 1) else self.Flavor.Trail[math.min(k + 2, #self.Flavor.Trail)], 1, 7 + k * 3 + self.K * 6, 0.4 + k * 0.1)
		end)
	end
	self:Burst(start, { Color3.new(1, 1, 1), c, self.Color }, 35 + self.Tier * 5, 22, 0.9, 0.6)
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 18
	light.Brightness = 5
	light.Parent = flash
	if self.IsMine then
		self.Shake(0.9 + self.K * 0.8, 0.35) -- 휙! 던지는 순간 쿵
	end
end

function CastFx:BuildTrails()
	local root = self.Root
	local w = 0.6 + self.K * 0.8
	local function trail(width, life, colors, emission)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width, 0)
		a1.Parent = root
		local t = Instance.new("Trail")
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = life
		t.LightEmission = emission
		t.FaceCamera = true
		t.Color = seq(colors)
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		t.Parent = root
		table.insert(self.Items, t)
		table.insert(self.Items, a0)
		table.insert(self.Items, a1)
		return t
	end
	-- 굵은 색 꼬리 + 가운데 하얀 줄
	trail(w, 0.45 + self.K * 0.2, self.Flavor.Trail, 1)
	trail(w * 0.3, 0.3, { Color3.new(1, 1, 1), Color3.new(1, 1, 1) }, 1)

	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	e.Color = seq({ Color3.new(1, 1, 1), self.Flavor.Particle, self.Color })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7 + self.K * 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.3, 0.7)
	e.Speed = NumberRange.new(1, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 70 + self.Tier * 8
	e.Parent = root
	table.insert(self.Items, e)
	if self.FlavorName == "water" or self.FlavorName == "wind" then
		-- 물방울 / 바람 줄기
		local drops = Instance.new("ParticleEmitter")
		drops.Texture = "rbxasset://textures/particles/smoke_main.dds"
		drops.Color = ColorSequence.new(self.Flavor.Particle)
		drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) })
		drops.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		drops.Lifetime = NumberRange.new(0.3, 0.6)
		drops.Rate = 40
		drops.Speed = NumberRange.new(0.5, 1.5)
		drops.Parent = root
		table.insert(self.Items, drops)
	end
	if self.Flavor.Fire then
		local fire = Instance.new("Fire")
		fire.Color = Color3.fromRGB(255, 140, 30)
		fire.SecondaryColor = Color3.fromRGB(255, 230, 120)
		fire.Size = 4 + self.K * 4
		fire.Heat = 12
		fire.Parent = root
		table.insert(self.Items, fire)
	end
	local light = Instance.new("PointLight")
	light.Color = self.Flavor.Trail[2]
	light.Range = 14 + self.K * 8
	light.Brightness = 3
	light.Parent = root
	table.insert(self.Items, light)
end

-- 미끼 주위를 도는 빛 구슬 (각자 꼬리). 룬/우주는 납작한 고리 모양으로 돈다
function CastFx:BuildOrbiters()
	self.Orbiters = {}
	local n = 2 + math.floor(self.K * 6)
	for i = 1, n do
		local color = if self.FlavorName == "rainbow" or self.FlavorName == "prism" then RAINBOW[(i - 1) % #RAINBOW + 1] elseif i % 2 == 0 then Color3.new(1, 1, 1) else self.Flavor.Trail[2]
		local orb = self:Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.35 + self.K * 0.25), Color = color })
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.2, 0)
		a0.Parent = orb
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.2, 0)
		a1.Parent = orb
		local t = Instance.new("Trail")
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = 0.3
		t.LightEmission = 1
		t.FaceCamera = true
		t.Color = ColorSequence.new(color)
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		t.Parent = orb
		table.insert(self.Orbiters, orb)
		table.insert(self.Items, orb)
	end
	if self.Flavor.Ring then
		-- 미끼를 감싸는 빛 고리
		self.RingTiles = {}
		for _ = 1, 12 do
			local tile = self:Part({ Size = Vector3.new(0.5, 0.12, 0.2), Color = if self.FlavorName == "cosmic" then Color3.fromRGB(200, 140, 255) else Color3.fromRGB(255, 220, 120) })
			table.insert(self.RingTiles, tile)
			table.insert(self.Items, tile)
		end
	end
end

-- 던질 때마다 다른 비행 모양: 포물선 위에 더하는 흔들림
function CastFx:PathOffset(t, a)
	local fade = math.sin(a * math.pi) -- 출발/도착에서는 0
	if self.Motion == "zigzag" then
		return self.Right * math.sin(a * math.pi * 6) * 1.6 * fade
	elseif self.Motion == "corkscrew" then
		return (self.Right * math.cos(t * 16) + Vector3.yAxis * math.sin(t * 16)) * 1.2 * fade
	elseif self.Motion == "helix" then
		return self.Right * math.sin(a * math.pi * 2) * 2.5 * fade * self.Side
	end
	return Vector3.zero
end

-- 미끼 회전 (데굴데굴 / 코르크 따개 / 빙글빙글)
function CastFx:Rotation(t)
	if self.Motion == "tumble" then
		return CFrame.Angles(t * 20, t * 7, 0)
	elseif self.Motion == "corkscrew" then
		return CFrame.Angles(0, 0, t * 25)
	end
	return CFrame.Angles(0, t * 12, math.sin(t * 9) * 0.5)
end

function CastFx:Bolt(from, to, color)
	local points = { from }
	for i = 1, 3 do
		local p = from:Lerp(to, i / 4) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.4
		table.insert(points, p)
	end
	table.insert(points, to)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local seg = self:Part({ Size = Vector3.new(0.12, 0.12, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color })
		self:Temp(seg, 0.07)
	end
end

function CastFx:Update(t, a, pos, dt)
	-- 빛 구슬
	for i, orb in self.Orbiters do
		local n = #self.Orbiters
		local ang = t * 13 + i / n * math.pi * 2
		local r = 1.4 + self.K * 0.8 + 0.3 * math.sin(t * 9 + i)
		local off
		if self.FlavorName == "cosmic" then
			off = Vector3.new(math.cos(ang), 0, math.sin(ang)) * r * 1.3
		else
			off = self.Right * math.cos(ang) * r + Vector3.yAxis * math.sin(ang) * r + self.Dir * math.sin(ang * 0.5) * 0.4
		end
		orb.CFrame = CFrame.new(pos + off)
	end
	if self.RingTiles then
		local tilt = CFrame.new(pos) * CFrame.Angles(math.rad(70), t * 3, 0)
		for i, tile in self.RingTiles do
			local ang = i / #self.RingTiles * math.pi * 2 + t * 4
			tile.CFrame = tilt * CFrame.new(math.cos(ang) * 2.2, 0, math.sin(ang) * 2.2) * CFrame.Angles(0, -ang, 0)
		end
	end
	-- 잔상
	self.GhostT += dt
	if self.GhostT > 0.035 then
		self.GhostT = 0
		local ghost = self:Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (1 + self.K), CFrame = CFrame.new(pos), Color = self.Flavor.Trail[2], Transparency = 0.3 })
		TweenService:Create(ghost, TweenInfo.new(0.35), { Size = Vector3.one * 0.1, Transparency = 1 }):Play()
		self:Temp(ghost, 0.37)
	end
	-- 번개 (좋은 미끼 / 번쩍이는 미끼)
	if self.Flavor.Bolts and self.Tier >= 3 then
		self.BoltT += dt
		if self.BoltT > 0.08 - self.K * 0.04 then
			self.BoltT = 0
			local to = pos + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit * (2 + math.random() * 2)
			self:Bolt(pos, to, if self.FlavorName == "rainbow" then RAINBOW[math.random(1, #RAINBOW)] else self.Flavor.Trail[2])
		end
	end
	-- 금속 미끼: 반짝 번쩍
	if self.FlavorName == "metal" and math.random() < 0.15 then
		local glint = self:Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.5, CFrame = CFrame.new(pos), Color = Color3.new(1, 1, 1), Transparency = 0.2 })
		TweenService:Create(glint, TweenInfo.new(0.12), { Size = Vector3.one * 0.2, Transparency = 1 }):Play()
		self:Temp(glint, 0.14)
	end
	-- 날아가는 내내 화면이 웅웅 떨림
	if self.IsMine then
		self.Shake(0.12 + self.K * 0.18 + 0.15 * math.sin(a * math.pi), 0.12)
	end
end

-- 물에 닿는 순간
function CastFx:Splash(surface, power)
	for _, item in self.Items do
		if item:IsA("Trail") then
			item.Enabled = false
		elseif item:IsA("ParticleEmitter") then
			item.Rate = 0
		elseif item:IsA("BasePart") or item:IsA("Light") or item:IsA("Fire") then
			item:Destroy()
		end
	end
	self.Orbiters = {}
	self.RingTiles = nil
	pcall(function()
		self.Bait:ScaleTo(1)
	end)
	local c = self.Flavor.Trail[2]
	local flat = CFrame.new(surface) * CFrame.Angles(0, 0, math.rad(90))
	-- 물기둥
	local column = self:Part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.5 + self.K * 2, 2.5 + self.K * 2), CFrame = CFrame.new(surface) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(210, 240, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0.25 })
	local height = 8 + self.K * 10 + (power or 0) * 6
	TweenService:Create(column, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = Vector3.new(height, 2 + self.K, 2 + self.K), CFrame = CFrame.new(surface + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.25, function()
		TweenService:Create(column, TweenInfo.new(0.5), { Size = Vector3.new(0.5, 4, 4), CFrame = flat, Transparency = 1 }):Play()
	end)
	self:Temp(column, 0.8)
	-- 물결 고리 3겹 (색이 다름)
	for k = 0, 2 do
		task.delay(k * 0.1, function()
			self:Ring(flat * CFrame.new(0.1 * k, 0, 0), if k == 1 then Color3.new(1, 1, 1) else c, 1.5, 12 + k * 5 + self.K * 8, 0.7)
		end)
	end
	-- 느낌별 폭발
	local colors = self.Flavor.Trail
	self:Burst(surface + Vector3.new(0, 1, 0), colors, 40 + self.Tier * 6, 26 + self.K * 12, 1.1, 0.8)
	if self.FlavorName == "cosmic" then
		-- 빨려 들어가는 고리
		local r = self:Part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 16, 16), CFrame = flat, Color = Color3.fromRGB(170, 90, 255), Transparency = 0.3 })
		TweenService:Create(r, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.3, 0.5, 0.5), Transparency = 1 }):Play()
		self:Temp(r, 0.5)
	elseif self.Flavor.Fire then
		local boom = self:Part({ Shape = Enum.PartType.Ball, Size = Vector3.one, CFrame = CFrame.new(surface), Color = Color3.fromRGB(255, 140, 30), Transparency = 0.1 })
		TweenService:Create(boom, TweenInfo.new(0.35), { Size = Vector3.one * 9, Transparency = 1 }):Play()
		self:Temp(boom, 0.4)
	end
	if self.IsMine then
		self.Shake(0.8 + self.K * 0.9 + (power or 0) * 0.5, 0.45) -- 첨벙! 쿵
	end
end

function CastFx:Destroy()
	for _, item in self.Items do
		if item.Parent then
			item:Destroy()
		end
	end
	self.Items = {}
	self.Orbiters = {}
	self.RingTiles = nil
end

return CastFx
