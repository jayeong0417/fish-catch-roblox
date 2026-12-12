--!nocheck
-- 낚시 연출 (모든 플레이어 화면에서 보임)
-- 내가 던졌을 때:
--   던지기 (팔 휘두르기 + 화면 흔들림) -> 미끼가 구멍으로 첨벙 -> 카메라가 미끼를 따라 내려감
--   (물 가르기 이펙트는 깊을수록 화려하게, 화면 위에 지금 바이옴과 깊이 m 를 크게 표시)
--   -> 바닥에 닿으면 암전 -> 물고기 눈(1인칭)으로 미끼를 바라봄 (물속 색)
--   -> 물고기가 다가오는 동안 타이밍 클릭 3번 (맞힐 때마다 더 가까이)
--   -> 성공: 암전 후 3인칭, 미끼를 문 물고기가 올라오고 카메라가 따라감
--            -> 물 밖으로 튀어나와 위에 이름, 아래에 등급 / 돈 -> 다시 내 시점, 물고기가 나에게 쏙 (가방으로)
--            -> (서버가) 내 수족관 앞으로 이동
--   -> 실패: 물고기가 도망가고 다시 내 시점
-- 다른 사람이 던진 것도 물고기가 다가오고, 올라와서 이름이 뜨는 모습이 보인다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Layout = require(Shared.Layout)
local FishModel = require(Shared.FishModel)
local Format = require(Shared.Format)
local Fishing = require(Shared.Fishing)
local Baits = require(Shared.Baits)
local Mutations = require(Shared.Mutations)
local DiveFx = require(script.Parent:WaitForChild("DiveFx"))

local FishingFx = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local casts = {} -- [thrower] = cast
local busy = false
local camFn = nil -- 내 카메라 CFrame 을 돌려주는 함수 (nil 이면 보통 카메라)
local camFov = nil
local fxFolder
local fadeFrame
local tint
local defaultFov = 70
local hc = Layout.HoleCenter
local camBase = nil -- 부드럽게 따라가는 카메라 위치
local camSmooth = 0 -- 0 이면 바로, 크면 부드럽게 따라감
local shakeAmount, shakeUntil, shakeLength = 0, 0, 1
local hud -- 깊이 / 바이옴 표시

local function easeOut(a)
	return 1 - (1 - a) * (1 - a)
end

-- 팔 휘두르기 (R6 / R15 모두)
local function playThrowMotion(character)
	if not character then
		return
	end
	local shoulder
	local axis
	local r15 = character:FindFirstChild("RightUpperArm")
	if r15 then
		shoulder = r15:FindFirstChild("RightShoulder")
		axis = function(angle)
			return CFrame.Angles(angle, 0, 0)
		end
	else
		local torso = character:FindFirstChild("Torso")
		shoulder = torso and torso:FindFirstChild("Right Shoulder")
		axis = function(angle)
			return CFrame.Angles(0, 0, angle)
		end
	end
	if not shoulder or shoulder:GetAttribute("Throwing") then
		return
	end
	shoulder:SetAttribute("Throwing", true)
	local original = shoulder.C0
	local windup = TweenService:Create(shoulder, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { C0 = original * axis(math.rad(160)) })
	windup:Play()
	windup.Completed:Wait()
	local swing = TweenService:Create(shoulder, TweenInfo.new(0.12, Enum.EasingStyle.Back), { C0 = original * axis(math.rad(-40)) })
	swing:Play()
	swing.Completed:Wait()
	local back = TweenService:Create(shoulder, TweenInfo.new(0.25), { C0 = original })
	back:Play()
	back.Completed:Wait()
	shoulder:SetAttribute("Throwing", nil)
end

local function handAttachment(character)
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if not hand then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "FishingLine"
	a.Position = Vector3.new(0, -hand.Size.Y / 2, 0)
	a.Parent = hand
	return a
end

local function splash(position: Vector3, color: Color3?)
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, 1, 1)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color or Color3.new(1, 1, 1)
	ring.Material = Enum.Material.SmoothPlastic
	ring.Transparency = 0.2
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(0.6), { Size = Vector3.new(0.2, 7, 7), Transparency = 1 }):Play()
	task.delay(0.7, function()
		ring:Destroy()
	end)
end

-------------------------------------------------------------------------------
-- 화면 암전 / 물속 색 / 카메라
-------------------------------------------------------------------------------
-- 화면을 검게(1) 또는 원래대로(0). 끝날 때까지 기다린다
local function fade(to: number, time: number)
	local tween = TweenService:Create(fadeFrame, TweenInfo.new(time, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 - to })
	tween:Play()
	tween.Completed:Wait()
end

local function setTint(color: Color3?)
	if color then
		tint.TintColor = color:Lerp(Color3.fromRGB(120, 180, 255), 0.35)
		tint.Saturation = -0.1
		tint.Contrast = 0.1
		tint.Enabled = true
	else
		tint.Enabled = false
	end
end

-- 화면 흔들기 (amount: 세기, 0.3 = 약하게, 1 = 세게)
local function shake(amount: number, duration: number)
	local now = os.clock()
	if amount >= shakeAmount * math.clamp((shakeUntil - now) / shakeLength, 0, 1) then
		shakeAmount = amount
		shakeLength = duration
		shakeUntil = now + duration
	end
end

local function shakeOffset(now)
	local left = shakeUntil - now
	if left <= 0 then
		return CFrame.identity
	end
	local k = shakeAmount * (left / shakeLength)
	return CFrame.new(math.noise(now * 25, 1) * k * 0.6, math.noise(now * 25, 2) * k * 0.6, 0)
		* CFrame.Angles(math.noise(now * 22, 3) * k * 0.05, math.noise(now * 22, 4) * k * 0.05, math.noise(now * 18, 5) * k * 0.04)
end

-- 화면 위 깊이 / 바이옴 표시 (내가 던졌을 때만)
local function buildHud(gui, Kit)
	local root = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(420, 150), BackgroundTransparency = 1, Visible = false, Parent = gui })
	Kit.autoScale(root)
	local biomeBox = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(300, 52), BackgroundColor3 = Color3.fromRGB(240, 100, 130), Parent = root })
	Kit.brick(biomeBox, 14)
	local biomeScale = Kit.new("UIScale", { Parent = biomeBox })
	local biomeLabel = Kit.label(biomeBox, "", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), TextStrokeTransparency = 0 })
	local depthLabel = Kit.label(root, "0m", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.fromOffset(420, 78), TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(10, 20, 40) })
	depthLabel:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 76
	local h = { Root = root, Biome = nil }
	function h.Show(on)
		root.Visible = on
		if not on then
			h.Biome = nil
		end
	end
	function h.Set(depth)
		depthLabel.Text = string.format("%dm", math.max(0, math.floor(depth)))
		local biome = Biomes.ForDepth(math.max(depth, 0.1))
		if biome ~= h.Biome then
			local first = h.Biome == nil
			h.Biome = biome
			biomeBox.BackgroundColor3 = biome.UiColor
			biomeLabel.Text = biome.Icon .. " " .. biome.Name
			depthLabel.TextColor3 = Color3.new(1, 1, 1):Lerp(biome.UiColor, 0.35)
			-- 새 바이옴에 들어가면 뿅 커졌다 돌아옴
			biomeScale.Scale = 1.35
			TweenService:Create(biomeScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			if not first then
				shake(0.5, 0.3)
			end
		end
	end
	return h
end

local function releaseCamera()
	busy = false
	camBase = nil
	camSmooth = 0
	if hud then
		hud.Show(false)
	end
	camFn = nil
	camFov = nil
	setTint(nil)
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = defaultFov
	fadeFrame.BackgroundTransparency = 1
end

-------------------------------------------------------------------------------
-- 연출 정리
-------------------------------------------------------------------------------
local function disconnect(cast)
	if cast.Conn then
		cast.Conn:Disconnect()
		cast.Conn = nil
	end
end

local function destroyCast(cast)
	disconnect(cast)
	if cast.Dive then
		cast.Dive:Destroy()
		cast.Dive = nil
	end
	for _, key in { "Bait", "A0", "FishModel" } do
		if cast[key] then
			cast[key]:Destroy()
			cast[key] = nil
		end
	end
end

local function clearCast(thrower)
	local cast = casts[thrower]
	if not cast then
		return
	end
	casts[thrower] = nil
	destroyCast(cast)
	if thrower == player then
		releaseCamera()
	end
end

-- 매 프레임 실행할 함수 등록 (이전 단계는 멈춤)
local function run(cast, fn)
	disconnect(cast)
	local t0 = os.clock()
	cast.Conn = RunService.RenderStepped:Connect(function(dt)
		fn(os.clock() - t0, dt)
	end)
end

local function fishCFrame(pos: Vector3, facing: Vector3)
	if facing.Magnitude < 0.01 then
		facing = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, pos + facing)
end

local function setBait(cast, pos: Vector3, rot: CFrame?)
	if cast.Bait then
		cast.Bait:PivotTo(CFrame.new(pos) * (rot or CFrame.identity))
	end
end

local function baitPos(cast): Vector3
	return if cast.Bait then cast.Bait:GetPivot().Position else cast.Bottom
end

-- 구멍(사각 기둥) 안에서 origin 부터 dir 방향으로 벽까지 갈 수 있는 거리
local function room(origin: Vector3, dir: Vector3): number
	local lim = Layout.HoleHalf - 1.5
	local t = math.huge
	for _, axis in { "X", "Z" } do
		local d = dir[axis]
		local o = origin[axis] - hc[axis]
		if math.abs(d) > 1e-3 then
			t = math.min(t, ((if d > 0 then lim else -lim) - o) / d)
		end
	end
	return math.max(0, t)
end

-- 미끼에서 dist 만큼 떨어진, 물고기가 있을 자리 (구멍 밖으로 안 나가게 옆+아래)
local function approachPos(cast, dist: number): Vector3
	local bottom = cast.Bottom
	local h = math.min(dist * 0.75, cast.Room)
	local v = math.sqrt(math.max(dist * dist - h * h, 0))
	v = math.min(v, math.max(0, Biomes.MaxDepth + bottom.Y - 1.5))
	return bottom + cast.Dir * h - Vector3.new(0, v, 0)
end

-- 물 밖으로 나온 물고기 위/아래 글씨: 위에 이름, 아래에 등급 · 돈
local function revealLabels(model, fish)
	local rarity = Rarities.List[fish.Rarity]
	local root = model.PrimaryPart
	local _, size = model:GetBoundingBox()
	local function board(offsetY, height)
		local bb = Instance.new("BillboardGui")
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.MaxDistance = 160
		bb.Size = UDim2.fromOffset(0, 0)
		bb.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
		bb.Parent = root
		TweenService:Create(bb, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(if height == 40 then 420 else 300, height) }):Play()
		return bb
	end
	local function text(bb, str, color, rich)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.RichText = rich == true
		l.Text = str
		l.TextColor3 = color
		l.TextStrokeColor3 = Color3.fromRGB(10, 12, 20)
		l.TextStrokeTransparency = 0
		l.Parent = bb
		return l
	end
	local top = board(size.Y / 2 + 2.2, 54)
	local nameLabel = text(top, fish.Name, rarity.Color)
	local bottomBoard = board(-(size.Y / 2 + 1.8), 40)
	local mutation = fish.Mutation and Mutations.ById[fish.Mutation]
	local mutText = ""
	for _, m in { fish.Size and Mutations.ById[fish.Size], mutation } do
		if m then
			mutText ..= string.format('  <font color="#%s">✨%s x%s</font>', m.Color:Lerp(Color3.new(1, 1, 1), 0.2):ToHex(), m.Name, tostring(m.Mult))
		end
	end
	text(bottomBoard, string.format('<font color="#%s">%s</font>%s  <font color="#96FFAA">💵 %s/초</font>', rarity.Color:ToHex(), rarity.Name, mutText, Format.Number(fish.Income)), Color3.new(1, 1, 1), true)
	if rarity.Rainbow then
		task.spawn(function()
			while nameLabel.Parent do
				nameLabel.TextColor3 = Rarities.ColorOf(fish.Rarity, os.clock())
				task.wait()
			end
		end)
	end
end

-------------------------------------------------------------------------------
-- 이벤트
-------------------------------------------------------------------------------
local function onBaitFx(info)
	local thrower = info.Thrower
	if not thrower then
		return
	end
	clearCast(thrower)
	local isMine = thrower == player
	local bottom = info.Bottom
	local dir = Vector3.new(hc.X - bottom.X, 0, hc.Z - bottom.Z)
	if dir.Magnitude < 1 then
		dir = Vector3.new(1, 0, 0)
	end
	dir = dir.Unit
	local cast = { Token = info.Token, Info = info, Bottom = bottom, Dir = dir, Room = room(bottom, dir), Depth = info.Depth }
	casts[thrower] = cast
	local power = math.clamp(info.Depth / Biomes.MaxDepth, 0, 1)
	if isMine then
		busy = true
		-- 던지는 동안: 캐릭터 어깨 너머에서 구멍 쪽으로
		camBase = camera.CFrame
		camSmooth = 5
		local startCam = camera.CFrame
		camFn = function()
			local p = baitPos(cast)
			local over = hc + Vector3.new(0, 22, 0) + (startCam.Position - hc) * Vector3.new(0.35, 0, 0.35)
			return CFrame.lookAt(over, p)
		end
	end

	task.spawn(playThrowMotion, thrower.Character)
	task.wait(0.2)
	if casts[thrower] ~= cast then
		return
	end
	if isMine then
		shake(0.6 + 0.8 * power, 0.35) -- 휙! 던지는 순간
		hud.Show(true)
		hud.Set(0)
	end

	local bait = FishModel.BuildBait(info.BaitId)
	bait:PivotTo(CFrame.new(info.Start))
	bait.Parent = fxFolder
	cast.Bait = bait
	local a1 = Instance.new("Attachment")
	a1.Parent = bait.PrimaryPart
	cast.A0 = handAttachment(thrower.Character)
	if cast.A0 then
		local beam = Instance.new("Beam")
		beam.Attachment0 = cast.A0
		beam.Attachment1 = a1
		beam.Width0 = 0.07
		beam.Width1 = 0.05
		beam.FaceCamera = true
		beam.Segments = 16
		beam.CurveSize0 = -3 -- 낚싯줄이 살짝 휘어짐
		beam.CurveSize1 = 2
		beam.LightEmission = 0.4
		beam.Color = ColorSequence.new(Color3.fromRGB(240, 250, 255), Color3.fromRGB(190, 230, 255))
		beam.Transparency = NumberSequence.new(0.15)
		beam.Parent = bait
		cast.Beam = beam
	end
	-- 날아가는 미끼 이펙트: 빛나는 꼬리(무지개빛 그라데이션), 반짝이, 빛, 손에서 터지는 빛 고리
	local baitInfo = Baits.Get(info.BaitId) or Baits.Get(Baits.Default)
	local baitColor = baitInfo.Color
	local root = bait.PrimaryPart
	local t0 = Instance.new("Attachment")
	t0.Position = Vector3.new(0, 0.35, 0)
	t0.Parent = root
	local t1 = Instance.new("Attachment")
	t1.Position = Vector3.new(0, -0.35, 0)
	t1.Parent = root
	local flightTrail = Instance.new("Trail")
	flightTrail.Attachment0 = t0
	flightTrail.Attachment1 = t1
	flightTrail.Lifetime = 0.35
	flightTrail.LightEmission = 1
	flightTrail.FaceCamera = true
	flightTrail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.4, baitColor), ColorSequenceKeypoint.new(1, baitColor:Lerp(Color3.fromRGB(80, 180, 255), 0.5)) })
	flightTrail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	flightTrail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
	flightTrail.Parent = root
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.LightEmission = 1
	sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), baitColor)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.25, 0.5)
	sparks.Speed = NumberRange.new(1, 3)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 60
	sparks.Parent = root
	local glow = Instance.new("PointLight")
	glow.Color = baitColor
	glow.Range = 10
	glow.Brightness = 2
	glow.Parent = root
	cast.FlightFx = { flightTrail, sparks, glow }
	-- 무지개 미끼는 꼬리도 무지개
	if baitInfo.Rainbow then
		flightTrail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
			ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 160, 30)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 230, 50)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(60, 220, 90)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(60, 140, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 80, 255)),
		})
	end
	-- 미끼 주위를 빙글빙글 도는 빛 구슬 (좋은 미끼일수록 많이), 각자 빛 꼬리
	local orbiters = {}
	local orbitCount = 2 + math.floor((baitInfo.Tier or 1) / 3)
	for i = 1, orbitCount do
		local orb = Instance.new("Part")
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanQuery = false
		orb.CastShadow = false
		orb.Shape = Enum.PartType.Ball
		orb.Material = Enum.Material.Neon
		orb.Size = Vector3.one * 0.35
		orb.Color = if i % 2 == 0 then Color3.new(1, 1, 1) else baitColor
		orb.CFrame = root.CFrame
		local oa0 = Instance.new("Attachment")
		oa0.Position = Vector3.new(0, 0.15, 0)
		oa0.Parent = orb
		local oa1 = Instance.new("Attachment")
		oa1.Position = Vector3.new(0, -0.15, 0)
		oa1.Parent = orb
		local otrail = Instance.new("Trail")
		otrail.Attachment0 = oa0
		otrail.Attachment1 = oa1
		otrail.Lifetime = 0.25
		otrail.LightEmission = 1
		otrail.FaceCamera = true
		otrail.Color = ColorSequence.new(orb.Color, baitColor)
		otrail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		otrail.Parent = orb
		orb.Parent = fxFolder
		table.insert(orbiters, orb)
		table.insert(cast.FlightFx, orb)
	end
	cast.Orbiters = orbiters
	-- 손에서 터지는 반짝이 폭발
	do
		local holder = Instance.new("Part")
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.Transparency = 1
		holder.Size = Vector3.one * 0.2
		holder.CFrame = CFrame.new(info.Start)
		holder.Parent = fxFolder
		local pop = Instance.new("ParticleEmitter")
		pop.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pop.LightEmission = 1
		pop.Color = ColorSequence.new(Color3.new(1, 1, 1), baitColor)
		pop.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
		pop.Lifetime = NumberRange.new(0.3, 0.6)
		pop.Speed = NumberRange.new(10, 22)
		pop.Drag = 4
		pop.SpreadAngle = Vector2.new(180, 180)
		pop.Rate = 0
		pop.Parent = holder
		pop:Emit(30 + (baitInfo.Tier or 1) * 4)
		task.delay(0.8, function()
			holder:Destroy()
		end)
	end
	if isMine then
		camFov = defaultFov + 16 -- 휙! 화면이 확 넓어졌다가 돌아옴
	end
	do
		-- 손에서 퍼지는 빛 고리 2겹
		for k = 0, 1 do
			local ring = Instance.new("Part")
			ring.Anchored = true
			ring.CanCollide = false
			ring.CanQuery = false
			ring.CastShadow = false
			ring.Shape = Enum.PartType.Cylinder
			ring.Material = Enum.Material.Neon
			ring.Color = if k == 0 then Color3.new(1, 1, 1) else baitColor
			ring.Transparency = 0.2
			ring.Size = Vector3.new(0.1, 0.8, 0.8)
			local ringDir = (info.Surface - info.Start)
			ringDir = if ringDir.Magnitude > 0.1 then ringDir.Unit else Vector3.new(0, 0, -1)
			ring.CFrame = CFrame.lookAt(info.Start, info.Start + ringDir) * CFrame.Angles(0, math.rad(90), 0)
			ring.Parent = fxFolder
			TweenService:Create(ring, TweenInfo.new(0.35 + k * 0.15, Enum.EasingStyle.Quad), { Size = Vector3.new(0.1, 6 + k * 3, 6 + k * 3), Transparency = 1 }):Play()
			task.delay(0.6, function()
				ring:Destroy()
			end)
		end
	end

	local start, surface = info.Start, info.Surface
	local flight = info.FlightTime
	local sink = info.SinkTime
	local splashed = false
	local landed = false
	run(cast, function(t, dt)
		local pos
		if t < flight then
			local a = t / flight
			pos = start:Lerp(surface, a) + Vector3.new(0, 24 * a * (1 - a), 0)
			-- 빛 구슬이 미끼 주위를 돈다
			for i, orb in cast.Orbiters or {} do
				local ang = t * 14 + i / #cast.Orbiters * math.pi * 2
				local r = 1.1 + 0.3 * math.sin(t * 9 + i)
				orb.CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * r, math.sin(ang * 0.7) * 0.6, math.sin(ang) * r))
			end
			-- 잔상 (빛 방울이 남았다가 사라짐)
			cast.GhostT = (cast.GhostT or 0) + dt
			if cast.GhostT > 0.04 then
				cast.GhostT = 0
				local ghost = Instance.new("Part")
				ghost.Anchored = true
				ghost.CanCollide = false
				ghost.CanQuery = false
				ghost.CastShadow = false
				ghost.Shape = Enum.PartType.Ball
				ghost.Material = Enum.Material.Neon
				ghost.Color = baitColor
				ghost.Transparency = 0.35
				ghost.Size = Vector3.one * 0.9
				ghost.CFrame = CFrame.new(pos)
				ghost.Parent = fxFolder
				TweenService:Create(ghost, TweenInfo.new(0.3), { Size = Vector3.one * 0.1, Transparency = 1 }):Play()
				task.delay(0.32, function()
					ghost:Destroy()
				end)
			end
			if isMine then
				camFov = defaultFov + 16 * (1 - a)
			end
		elseif t < flight + sink then
			if not splashed then
				splashed = true
				-- 날아가는 이펙트 끄기 (물속에서는 물 가르기 이펙트)
				for _, fx in cast.FlightFx or {} do
					if fx:IsA("Trail") then
						fx.Enabled = false
					elseif fx:IsA("ParticleEmitter") then
						fx.Rate = 0
					else
						fx:Destroy()
					end
				end
				splash(surface + Vector3.new(0, 0.3, 0))
				task.delay(0.1, splash, surface + Vector3.new(0, 0.35, 0), baitColor)
				cast.Orbiters = nil
				if isMine then
					camFov = defaultFov
				end
				DiveFx.Splash(fxFolder, surface + Vector3.new(0, 0.3, 0), power)
				cast.Dive = DiveFx.new(bait, fxFolder)
				if isMine then
					shake(0.5 + 0.6 * power, 0.3) -- 첨벙!
					-- 카메라가 미끼를 따라 구멍 안으로 내려감 (미끼 위쪽에서 아래를 내려다봄)
					camSmooth = 9
					local back = math.min(room(bottom, -dir), 5)
					camFn = function()
						local p = baitPos(cast)
						return CFrame.lookAt(p + Vector3.new(0, 11, 0) - dir * back, p - Vector3.new(0, 5, 0))
					end
				end
			end
			local a = (t - flight) / sink
			a = a * a * (3 - 2 * a) * 0.35 + easeOut(a) * 0.65
			pos = surface:Lerp(bottom, a) + Vector3.new(math.sin(t * 5) * 0.4, 0, math.cos(t * 4) * 0.3)
			local depth = -pos.Y
			local biome = Biomes.ForDepth(math.max(depth, 0.1))
			if cast.Dive then
				cast.Dive:Update(depth, dt, biome.UiColor)
			end
			if isMine then
				hud.Set(depth)
			end
		else
			pos = bottom + Vector3.new(0, math.sin(t * 2) * 0.3, 0)
			if not landed then
				landed = true
				if cast.Dive then
					cast.Dive:Stop()
				end
				if isMine then
					hud.Set(info.Depth)
					-- 바닥 도착 -> 암전 -> 물고기 눈으로
					task.spawn(function()
						task.wait(0.35)
						fade(1, 0.3)
						if casts[thrower] ~= cast then
							return
						end
						hud.Show(false)
						local biome = Biomes.ForDepth(info.Depth)
						setTint(biome and biome.Tint)
						cast.PovDist = cast.PovDist or 18
						camFov = 80
						camSmooth = 0
						camFn = function(now)
							local eye = approachPos(cast, cast.PovDist)
							local sway = Vector3.new(math.sin(now * 1.3) * 0.35, math.sin(now * 1.9) * 0.25, math.cos(now * 1.1) * 0.35)
							return CFrame.lookAt(eye + sway, baitPos(cast)) * CFrame.Angles(0, 0, math.sin(now * 0.9) * 0.06)
						end
						fade(0, 0.45)
					end)
				end
			end
		end
		setBait(cast, pos, CFrame.Angles(0, t * 1.5, math.sin(t * 3) * 0.3))
	end)
end

local function onBite(info)
	local thrower = info.Thrower
	local cast = casts[thrower]
	if not cast or cast.Token ~= info.Token or not cast.Bait then
		return
	end
	local fish = Biomes.GetFish(info.FishId)
	if not fish then
		return
	end
	local isMine = thrower == player
	local bottom = cast.Bottom
	cast.Fish = fish
	local model = FishModel.Build(fish, false)
	cast.FishModel = model
	local _, size = model:GetBoundingBox()
	cast.Mouth = math.max(size.Z, size.X) * 0.5
	if not isMine then
		model.Parent = fxFolder -- 내 것은 물고기 눈으로 보니까 모델은 숨김 (성공하면 보여줌)
	end

	if isMine then
		-- 맞힐 때마다 더 가까이 (18 -> 13 -> 8 -> 바로 앞)
		local targets = { 13, 8, 3 }
		cast.PovDist = cast.PovDist or 18
		cast.PovTarget = 15.5
		FishingFx.Minigame.Start(fish, function(hits)
			cast.PovTarget = targets[hits] or 3
		end, function(success)
			Remotes.Get("ReelResult"):FireServer(info.Token, success)
		end)
	end

	run(cast, function(t, dt)
		if isMine then
			-- 천천히 다가오기 (1인칭)
			cast.PovDist += (cast.PovTarget - cast.PovDist) * math.min(1, dt * 4)
		end
		-- 다른 사람 화면: 물고기가 천천히 다가와 미끼 앞에서 파닥파닥
		local dist = math.max(cast.Mouth + 0.6, 14 - t * 3.5)
		local pos = approachPos(cast, dist) + Vector3.new(math.sin(t * 7) * 0.3, math.sin(t * 9) * 0.25, 0)
		model:PivotTo(fishCFrame(pos, bottom - pos) * CFrame.Angles(0, math.sin(t * 10) * 0.25, 0))
		setBait(cast, bottom + Vector3.new(0, math.sin(t * 2) * 0.3, 0))
	end)
end

-- 낚기 성공: 미끼를 문 물고기가 올라와서 물 밖으로 -> 이름/등급/돈 -> 던진 사람에게 쏙
local function playSuccess(thrower, cast, fish, isMine)
	local model = cast.FishModel
	local rarity = Rarities.List[fish.Rarity]
	local R = Fishing.Reveal
	local depth = cast.Depth or -cast.Bottom.Y
	local surface = Vector3.new(cast.Bottom.X, -1.5, cast.Bottom.Z)
	local rise = Fishing.RiseTime(depth)
	local _, size = model:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z)
	local showPos = surface + Vector3.new(0, 5 + size.Y / 2, 0)
	local hrp = thrower.Character and thrower.Character:FindFirstChild("HumanoidRootPart")
	local toThrower = if hrp then Vector3.new(hrp.Position.X - showPos.X, 0, hrp.Position.Z - showPos.Z) else Vector3.new(0, 0, 1)
	toThrower = if toThrower.Magnitude > 0.1 then toThrower.Unit else Vector3.new(0, 0, 1)
	local from = cast.Bottom - Vector3.new(0, cast.Mouth, 0)
	casts[thrower] = nil -- 다음 미끼를 던져도 이 연출은 끝까지 보여준다

	if isMine then
		fade(1, R.Fade)
		setTint(nil)
		camFov = defaultFov
	else
		task.wait(R.Fade)
	end
	if not model.Parent then
		model.Parent = fxFolder
	end
	if cast.Beam then
		cast.Beam.Parent = nil
	end

	local sideDir = Vector3.new(-cast.Dir.Z, 0, cast.Dir.X)
	local camSide = math.min(room(cast.Bottom, -cast.Dir), Layout.HoleHalf) * 0.9
	local phase = "rise"
	local splashed = false
	local fishPos = from
	if isMine then
		camFn = function()
			if phase == "rise" then
				-- 3인칭: 물고기 옆 살짝 위에서 따라 올라감
				local eye = Vector3.new(fishPos.X, fishPos.Y + 5, fishPos.Z) - cast.Dir * camSide + sideDir * 1.5
				return CFrame.lookAt(eye, fishPos)
			end
			-- 물 밖: 던진 사람 쪽에서 물고기를 바라봄
			local d = math.max(12, longest * 2.4)
			return CFrame.lookAt(showPos + toThrower * d + Vector3.new(0, 2.5, 0), fishPos)
		end
		task.delay(0.05, fade, 0, 0.35)
	end

	local tJump = rise
	local tShow = tJump + R.Jump
	local tFly = tShow + R.Show
	local tEnd = tFly + R.Fly
	run(cast, function(t)
		if t < tJump then
			-- 미끼를 물고 위로
			local a = easeOut(t / rise)
			fishPos = from:Lerp(surface, a)
			model:PivotTo(fishCFrame(fishPos, Vector3.new(0, 1, 0) - cast.Dir * 0.3) * CFrame.Angles(0, 0, math.sin(t * 18) * 0.35))
			setBait(cast, fishPos + Vector3.new(0, cast.Mouth, 0))
		elseif t < tShow then
			-- 물 밖으로 휙!
			if not splashed then
				splashed = true
				phase = "air"
				splash(surface + Vector3.new(0, 0.3, 0), rarity.Color)
				DiveFx.Splash(fxFolder, surface + Vector3.new(0, 0.3, 0), math.clamp(fish.Rarity / 12, 0.2, 1))
				if isMine then
					shake(0.4 + fish.Rarity * 0.06, 0.4)
				end
				if cast.Bait then
					cast.Bait:Destroy()
					cast.Bait = nil
				end
			end
			local a = (t - tJump) / R.Jump
			fishPos = surface:Lerp(showPos, easeOut(a)) + Vector3.new(0, 5 * a * (1 - a), 0)
			model:PivotTo(CFrame.new(fishPos) * CFrame.Angles(0, a * math.pi * 2, 0) * CFrame.Angles(a * math.pi * 2, 0, 0))
		elseif t < tFly then
			-- 위에 이름, 아래에 등급 / 돈
			if not cast.Revealed then
				cast.Revealed = true
				revealLabels(model, fish)
			end
			fishPos = showPos + Vector3.new(0, math.sin(t * 3) * 0.3, 0)
			model:PivotTo(CFrame.lookAt(fishPos, fishPos + toThrower) * CFrame.Angles(0, math.rad(90) + math.sin(t * 1.5) * 0.5, 0))
		elseif t < tEnd then
			-- 다시 내 시점, 물고기가 나에게 쏙
			if not cast.Flying then
				cast.Flying = true
				if model.PrimaryPart then
					for _, bb in model.PrimaryPart:GetChildren() do
						if bb:IsA("BillboardGui") then
							bb:Destroy()
						end
					end
				end
				if isMine then
					camFn = nil
					camera.CameraType = Enum.CameraType.Custom
				end
			end
			local a = (t - tFly) / R.Fly
			local target = thrower.Character and thrower.Character:FindFirstChild("HumanoidRootPart")
			local goal = if target then target.Position else showPos
			fishPos = showPos:Lerp(goal, a * a) + Vector3.new(0, 4 * a * (1 - a), 0)
			model:ScaleTo(math.max(0.05, 1 - a * a))
			model:PivotTo(CFrame.new(fishPos) * CFrame.Angles(0, t * 8, 0))
		else
			destroyCast(cast)
			if isMine then
				-- 서버가 내 수족관 앞으로 보내는 동안 살짝 암전
				task.spawn(function()
					fade(1, 0.15)
					task.wait(0.45)
					releaseCamera()
					fadeFrame.BackgroundTransparency = 0
					fade(0, 0.35)
				end)
			end
		end
	end)
end

-- 놓침: 물고기가 도망가고 미끼가 올라옴
local function playFail(thrower, cast, isMine, info)
	local model = cast.FishModel
	local surface = Vector3.new(cast.Bottom.X, -1.5, cast.Bottom.Z)
	if isMine then
		if info.Reason == "full" then
			FishingFx.BigText("🎒 가방이 꽉 찼어요!", Color3.fromRGB(235, 70, 80))
		else
			FishingFx.BigText("💨", Color3.fromRGB(190, 195, 220))
		end
		task.spawn(function()
			fade(1, 0.3)
			if casts[thrower] == cast or casts[thrower] == nil then
				releaseCamera()
				busy = true -- 미끼가 다 올라올 때까지
			end
			fade(0, 0.35)
		end)
	end
	local fishFrom = model and model:GetPivot().Position
	local baitFrom = baitPos(cast)
	local reel = math.clamp(cast.Depth / 250, 0.6, 2)
	local away = -cast.Dir
	run(cast, function(t)
		if model and model.Parent then
			local a = math.clamp(t / 0.8, 0, 1)
			if a < 1 then
				local pos = fishFrom + away * 4 * a + Vector3.new(0, -12 * a, 0)
				model:PivotTo(fishCFrame(pos, away + Vector3.new(0, -1, 0)))
			else
				model:Destroy()
				cast.FishModel = nil
			end
		end
		local b = math.clamp(t / reel, 0, 1)
		setBait(cast, baitFrom:Lerp(surface, easeOut(b)))
		if b >= 1 then
			clearCast(thrower)
		end
	end)
end

local function onFishResult(info)
	local thrower = info.Thrower
	local cast = casts[thrower]
	local isMine = thrower == player
	if isMine then
		FishingFx.Minigame.Cancel()
	end
	if not cast or cast.Token ~= info.Token then
		return
	end
	local fish = Biomes.GetFish(info.FishId)
	if info.Reason == "cancel" or not cast.Bait then
		clearCast(thrower)
		return
	end
	if info.Success and cast.FishModel and fish then
		task.spawn(playSuccess, thrower, cast, fish, isMine)
	else
		playFail(thrower, cast, isMine, info)
	end
end

-------------------------------------------------------------------------------
function FishingFx.IsBusy()
	return busy
end

function FishingFx.Start(ctx)
	FishingFx.Minigame = ctx.Minigame
	FishingFx.BigText = ctx.BigText
	hud = buildHud(ctx.Gui, ctx.Kit)

	fxFolder = Instance.new("Folder")
	fxFolder.Name = "FishingFx"
	fxFolder.Parent = workspace

	-- 암전용 검은 화면 (UI 보다 위)
	local fadeGui = Instance.new("ScreenGui")
	fadeGui.Name = "FishingFade"
	fadeGui.IgnoreGuiInset = true
	fadeGui.ResetOnSpawn = false
	fadeGui.DisplayOrder = 50
	fadeGui.Parent = player:WaitForChild("PlayerGui")
	fadeFrame = Instance.new("Frame")
	fadeFrame.Size = UDim2.fromScale(1, 1)
	fadeFrame.BackgroundColor3 = Color3.new(0, 0, 0)
	fadeFrame.BackgroundTransparency = 1
	fadeFrame.BorderSizePixel = 0
	fadeFrame.Parent = fadeGui

	-- 물고기 시점일 때 물속 색
	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "FishPovTint"
	tint.Enabled = false
	tint.Parent = Lighting

	defaultFov = camera.FieldOfView

	Remotes.Get("BaitFx").OnClientEvent:Connect(onBaitFx)
	Remotes.Get("Bite").OnClientEvent:Connect(onBite)
	Remotes.Get("FishResult").OnClientEvent:Connect(onFishResult)

	Players.PlayerRemoving:Connect(function(p)
		clearCast(p)
	end)
	player.CharacterAdded:Connect(function()
		releaseCamera()
	end)

	RunService.RenderStepped:Connect(function(dt)
		if not camFn then
			return
		end
		local ok, cf = pcall(camFn, os.clock())
		if not ok or typeof(cf) ~= "CFrame" then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		if camSmooth > 0 and camBase then
			camBase = camBase:Lerp(cf, 1 - math.exp(-camSmooth * dt))
		else
			camBase = cf
		end
		camera.CFrame = camBase * shakeOffset(os.clock())
		if camFov then
			camera.FieldOfView = camFov
		end
	end)
end

return FishingFx
