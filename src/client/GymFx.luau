--!nocheck
-- 운동 이펙트 (모든 클라이언트가 각자 보여줌)
--   운동 중: 몸 주변 기운 (단계가 오를수록 땀 → 반짝이 → 오라 → 번개 기운 → 별), 들고 있는 아령에 빛 꼬리
--   1회 들 때마다: 발밑에서 퍼지는 빛 고리 + 반짝이 (단계가 높을수록 크고 화려)
--   업그레이드할 때: 기구에서 빛 기둥, 충격파 고리 3겹, 레고 블록 폭죽, 큰 글자, 화면 흔들림
--   기구 위 큰 아령은 빙글빙글 돌며 둥실둥실, 받침의 빛 고리와 별은 천천히 돈다
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local EquipmentModel = require(Shared.EquipmentModel)

local GymFx = {}

local player = Players.LocalPlayer
local fxFolder

local RAINBOW = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 230, 60), Color3.fromRGB(80, 220, 100), Color3.fromRGB(70, 160, 255), Color3.fromRGB(170, 90, 255) }
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function fxPart(props)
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
	p.Parent = fxFolder
	return p
end

local function later(seconds, fn)
	task.delay(seconds, fn)
end

-- 바닥에 납작하게 퍼지는 고리
local function ring(pos: Vector3, color: Color3, fromSize: number, toSize: number, time: number, thick: number?)
	local r = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.2, fromSize, fromSize), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.15 })
	TweenService:Create(r, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.05, toSize, toSize), Transparency = 1 }):Play()
	later(time + 0.05, function()
		r:Destroy()
	end)
end

-- 한 번 터지는 반짝이
local function burst(pos: Vector3, colors: ColorSequence, count: number, speed: number, size: number, life: number?)
	local holder = fxPart({ Size = Vector3.one * 0.2, CFrame = CFrame.new(pos), Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	e.Color = colors
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new((life or 0.8) * 0.6, life or 0.8)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Rate = 0
	e.Parent = holder
	e:Emit(count)
	later((life or 0.8) + 0.2, function()
		holder:Destroy()
	end)
end

local function styleColors(style)
	if style.Rainbow then
		local kps = {}
		for i, c in RAINBOW do
			table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#RAINBOW - 1), c))
		end
		return ColorSequence.new(kps)
	end
	return ColorSequence.new(style.Accent, style.Weight)
end

-------------------------------------------------------------------------------
-- 1회 들 때마다
-------------------------------------------------------------------------------
local function onRep(character, level, _rig)
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local style = EquipmentModel.StyleOf(level)
	local feet = hrp.Position - Vector3.new(0, 2.9, 0)
	local power = level / 20
	-- 발밑 빛 고리 (단계가 높을수록 크게)
	ring(feet, style.Accent, 2, 7 + level * 0.5, 0.5 + power * 0.3, 0.15)
	if level >= 10 then
		later(0.08, function()
			ring(feet + Vector3.new(0, 0.1, 0), style.Weight, 1.5, 5 + level * 0.4, 0.6, 0.12)
		end)
	end
	-- 손(아령) 근처 반짝이
	local prop = character:FindFirstChild("WorkoutProp")
	if prop then
		for _, p in prop:GetChildren() do
			if p:IsA("BasePart") and p.Size.Y > 1.2 * 0.5 then
				burst(p.Position, styleColors(style), 4 + math.floor(level * 0.6), 4 + level * 0.3, 0.35 + power * 0.4, 0.6)
				break
			end
		end
	end
	if level <= 4 then
		-- 땀 방울
		burst(hrp.Position + Vector3.new(0, 1.8, 0), ColorSequence.new(Color3.fromRGB(150, 220, 255)), 3, 5, 0.3, 0.6)
	end
	-- 내 캐릭터면 화면이 살짝 쿵
	if character == player.Character and level >= 8 then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local k = 0.05 + power * 0.12
			humanoid.CameraOffset = Vector3.new((math.random() - 0.5) * k, -k, 0)
			later(0.07, function()
				humanoid.CameraOffset = Vector3.zero
			end)
		end
	end
end

-------------------------------------------------------------------------------
-- 운동 중 몸 기운 (캐릭터마다 한 번 붙였다가 운동이 끝나면 뗌)
-------------------------------------------------------------------------------
local auras = {} -- [character] = { Level, Items }

local function clearAura(character)
	local a = auras[character]
	if a then
		for _, item in a.Items do
			item:Destroy()
		end
		auras[character] = nil
	end
end

local function makeAura(character, level)
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return nil
	end
	local style = EquipmentModel.StyleOf(level)
	local items = {}
	local function emitter(props)
		local e = Instance.new("ParticleEmitter")
		e.Texture = SPARK
		e.LightEmission = 1
		for k, v in props do
			e[k] = v
		end
		e.Parent = hrp
		table.insert(items, e)
		return e
	end
	if level >= 3 then
		-- 몸에서 피어오르는 기운
		emitter({
			Color = styleColors(style),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 + level * 0.04), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.6, 1.2),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 6, 0),
			SpreadAngle = Vector2.new(180, 30),
			Rate = 3 + level * 1.5,
		})
	end
	if level >= 7 then
		-- 몸을 감싸는 오라 (큰 반투명 빛)
		local aura = emitter({
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(style.Accent),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 4) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, 4, 0),
			Rate = 10 + level,
		})
		aura.LightEmission = 0.7
		local light = Instance.new("PointLight")
		light.Color = style.Accent
		light.Range = 8 + level * 0.4
		light.Brightness = 1.2 + level * 0.05
		light.Parent = hrp
		table.insert(items, light)
	end
	if level >= 13 then
		-- 번쩍이는 전기 기운
		emitter({
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(Color3.new(1, 1, 1), style.Accent),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(0.15, 0.3),
			Speed = NumberRange.new(8, 14),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 18,
		})
	end
	-- 들고 있는 아령에 빛 꼬리
	if level >= 9 then
		task.delay(0.2, function()
			local prop = character:FindFirstChild("WorkoutProp")
			if not prop or not auras[character] then
				return
			end
			for _, p in prop:GetChildren() do
				if p:IsA("BasePart") and p.Shape == Enum.PartType.Cylinder and p.Size.Y > 0.6 then
					local a0 = Instance.new("Attachment")
					a0.Position = Vector3.new(0, p.Size.Y * 0.5, 0)
					a0.Parent = p
					local a1 = Instance.new("Attachment")
					a1.Position = Vector3.new(0, -p.Size.Y * 0.5, 0)
					a1.Parent = p
					local trail = Instance.new("Trail")
					trail.Attachment0 = a0
					trail.Attachment1 = a1
					trail.Lifetime = 0.25
					trail.LightEmission = 1
					trail.Color = styleColors(style)
					trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
					trail.Parent = p
					table.insert(auras[character].Items, trail)
					table.insert(auras[character].Items, a0)
					table.insert(auras[character].Items, a1)
				end
			end
		end)
	end
	-- 별이 몸 주위를 돈다
	local orbit = nil
	if level >= 18 then
		orbit = {}
		for i = 1, 4 do
			local star = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Color = if style.Rainbow then RAINBOW[i] else style.Accent })
			table.insert(orbit, star)
			table.insert(items, star)
		end
	end
	return { Level = level, Items = items, Orbit = orbit, Root = hrp }
end

-------------------------------------------------------------------------------
-- 업그레이드 연출
-------------------------------------------------------------------------------
local function onUpgrade(who: Player, level: number, center: Vector3)
	if typeof(center) ~= "Vector3" then
		return
	end
	local style = EquipmentModel.StyleOf(level)
	local colors = styleColors(style)
	local base = center + Vector3.new(0, 0.6, 0)
	local big = 1 + level * 0.05

	-- 빛 기둥
	local pillar = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2, 2), CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), Color = style.Accent, Transparency = 0.1 })
	TweenService:Create(pillar, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = Vector3.new(70, 8 * big, 8 * big), CFrame = CFrame.new(base + Vector3.new(0, 35, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	later(0.35, function()
		TweenService:Create(pillar, TweenInfo.new(0.8), { Size = Vector3.new(70, 0.5, 0.5), Transparency = 1 }):Play()
		later(0.85, function()
			pillar:Destroy()
		end)
	end)
	-- 충격파 고리 3겹
	for k = 0, 2 do
		later(k * 0.12, function()
			ring(base, if k == 1 then Color3.new(1, 1, 1) else style.Accent, 3, (22 + k * 8) * big, 0.7 + k * 0.1, 0.4)
		end)
	end
	-- 반짝이 폭발
	burst(base + Vector3.new(0, 4, 0), colors, 40 + level * 3, 30, 1.2, 1.2)
	-- 레고 블록 폭죽 (기구 색깔 블록이 사방으로 튀어 올랐다 떨어짐)
	for i = 1, 14 + level do
		local color = if style.Rainbow then RAINBOW[i % #RAINBOW + 1] elseif i % 3 == 0 then style.Accent elseif i % 3 == 1 then style.Weight else style.Handle
		local brick = fxPart({ Size = Vector3.new(1, 0.4, 0.5) * (0.8 + math.random() * 0.6), CFrame = CFrame.new(base + Vector3.new(0, 3, 0)), Color = color, Material = Enum.Material.Plastic })
		brick.TopSurface = Enum.SurfaceType.Studs
		local a = math.random() * math.pi * 2
		local dist = 6 + math.random() * 10 * big
		local up = 8 + math.random() * 10
		local dur = 0.9 + math.random() * 0.4
		local start = brick.Position
		local spin = Vector3.new(math.random() * 10, math.random() * 10, math.random() * 10)
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - t0) / dur
			if t >= 1 or not brick.Parent then
				conn:Disconnect()
				brick:Destroy()
				return
			end
			local pos = start + Vector3.new(math.cos(a) * dist * t, up * 4 * t * (1 - t) - 3 * t, math.sin(a) * dist * t)
			brick.CFrame = CFrame.new(pos) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t)
			brick.Transparency = math.max(0, t - 0.7) / 0.3
		end)
	end
	-- 큰 글자
	local holder = fxPart({ Size = Vector3.one * 0.2, CFrame = CFrame.new(base + Vector3.new(0, 10, 0)), Transparency = 1 })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(420, 110)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 200
	bb.LightInfluence = 0
	bb.Parent = holder
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = "⬆ " .. style.Name .. " 아령!"
	label.TextColor3 = style.Accent:Lerp(Color3.new(1, 1, 1), 0.3)
	label.TextStrokeTransparency = 0
	label.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = label
	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(holder, TweenInfo.new(2, Enum.EasingStyle.Quad), { CFrame = CFrame.new(base + Vector3.new(0, 15, 0)) }):Play()
	later(1.5, function()
		TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	later(2.1, function()
		holder:Destroy()
	end)
	-- 내가 업그레이드했으면 화면 쿵쿵
	if who == player and player.Character then
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			task.spawn(function()
				for i = 1, 10 do
					local k = 0.5 * (1 - i / 10)
					humanoid.CameraOffset = Vector3.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
					task.wait(0.03)
				end
				humanoid.CameraOffset = Vector3.zero
			end)
		end
	end
end

-------------------------------------------------------------------------------
-- 기구 위 큰 아령 / 받침 고리 돌리기
-------------------------------------------------------------------------------
local spinners = {} -- [model] = { Center, Parts = { [part] = relative CFrame }, Kind }

local function track(model, kind)
	if spinners[model] then
		return
	end
	local center
	if kind == "Hero" then
		center = model:GetBoundingBox().Position
	else
		center = model:GetAttribute("Center") or model:GetBoundingBox().Position
	end
	local parts = {}
	local origin = CFrame.new(center)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts[d] = origin:ToObjectSpace(d.CFrame)
		end
	end
	spinners[model] = { Center = center, Parts = parts, Kind = kind, Level = model:GetAttribute("Level") or 10, Phase = math.random() * 10 }
end

function GymFx.Start(animator)
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "GymFx"
	fxFolder.Parent = workspace

	animator.OnRep(onRep)
	Remotes.Get("GymUpgraded").OnClientEvent:Connect(onUpgrade)

	for _, m in CollectionService:GetTagged("HeroDumbbell") do
		track(m, "Hero")
	end
	CollectionService:GetInstanceAddedSignal("HeroDumbbell"):Connect(function(m)
		task.defer(track, m, "Hero")
	end)
	for _, m in CollectionService:GetTagged("SpinRing") do
		track(m, "Ring")
	end
	CollectionService:GetInstanceAddedSignal("SpinRing"):Connect(function(m)
		task.defer(track, m, "Ring")
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		-- 돌아가는 것들
		for model, info in spinners do
			if not model.Parent then
				spinners[model] = nil
				continue
			end
			local cf
			if info.Kind == "Hero" then
				local speed = 0.6 + info.Level * 0.05
				cf = CFrame.new(info.Center + Vector3.new(0, math.sin(now * 1.6 + info.Phase) * 0.45, 0)) * CFrame.Angles(0, now * speed + info.Phase, math.sin(now * 0.9) * 0.08)
			else
				cf = CFrame.new(info.Center) * CFrame.Angles(0, now * 0.5 + info.Phase, 0)
			end
			for part, rel in info.Parts do
				if part.Parent then
					part.CFrame = cf * rel
				end
			end
		end
		-- 운동 중인 캐릭터 기운
		for _, p in Players:GetPlayers() do
			local character = p.Character
			if character then
				local kind = character:GetAttribute("TrainKind")
				local level = character:GetAttribute("TrainLevel")
				local current = auras[character]
				if current and (not kind or current.Level ~= level or not current.Root.Parent) then
					clearAura(character)
					current = nil
				end
				if kind and level and not current then
					auras[character] = makeAura(character, level)
					current = auras[character]
				end
				if current and current.Orbit then
					for i, star in current.Orbit do
						local a = now * 2.2 + i / #current.Orbit * math.pi * 2
						star.CFrame = CFrame.new(current.Root.Position + Vector3.new(math.cos(a) * 3.2, math.sin(now * 3 + i) * 1.2, math.sin(a) * 3.2))
					end
				end
			end
		end
		for character in auras do
			if not character.Parent then
				clearAura(character)
			end
		end
	end)
end

return GymFx
