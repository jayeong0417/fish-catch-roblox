--!nocheck
-- 분위기 연출 (내 화면에서만):
--   수족관 물고기가 둥실둥실 헤엄침, 기지 밖에서 물고기 몇 마리가 빙글빙글,
--   공기방울이 올라감, 구멍 안으로 내려가면 깊이(바이옴)에 따라 화면 색이 바뀜.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Layout = require(Shared.Layout)
local FishModel = require(Shared.FishModel)

local Ambient = {}

function Ambient.Start()
	local camera = workspace.CurrentCamera
	local folder = Instance.new("Folder")
	folder.Name = "Ambient"
	folder.Parent = workspace

	-- 수족관 물고기 (서버가 BaseCF 속성을 넣어둠)
	local tankFish = {}
	local function addTankFish(model)
		tankFish[model] = math.random() * 10
	end
	for _, m in CollectionService:GetTagged("TankFish") do
		addTankFish(m)
	end
	CollectionService:GetInstanceAddedSignal("TankFish"):Connect(addTankFish)
	CollectionService:GetInstanceRemovedSignal("TankFish"):Connect(function(m)
		tankFish[m] = nil
	end)

	-- 기지 밖 장식 물고기
	local rng = Random.new()
	local swimmers = {}
	local commons = {}
	for _, biome in Biomes.List do
		table.insert(commons, Biomes.GetFish(biome.FishIds[1]))
		table.insert(commons, Biomes.GetFish(biome.FishIds[2]))
	end
	for i = 1, 10 do
		local fish = commons[rng:NextInteger(1, #commons)]
		local model = FishModel.Build(fish, false)
		model:ScaleTo(1.4)
		model.Parent = folder
		table.insert(swimmers, {
			Model = model,
			Radius = rng:NextNumber(Layout.DomeRadius + 15, 220),
			Height = rng:NextNumber(8, 45),
			Speed = rng:NextNumber(0.04, 0.09) * (if i % 2 == 0 then 1 else -1),
			Angle = rng:NextNumber(0, math.pi * 2),
		})
	end

	-- 공기방울
	local bubbles = {}
	local function newBubble()
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.CastShadow = false
		b.Material = Enum.Material.SmoothPlastic
		b.Color = Color3.fromRGB(220, 245, 255)
		b.Transparency = 0.45
		local size = rng:NextNumber(0.6, 1.8)
		b.Size = Vector3.one * size
		b.Parent = folder
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(Layout.DomeRadius + 5, 200)
		return { Part = b, Base = Vector3.new(math.cos(angle) * radius, -1, math.sin(angle) * radius), Y = rng:NextNumber(0, 80), Speed = rng:NextNumber(5, 10) }
	end
	for _ = 1, 25 do
		table.insert(bubbles, newBubble())
	end
	-- 구멍 물속 공기방울 (구멍 위로 올라옴)
	local holeBubbles = {}
	for _ = 1, 6 do
		local b = newBubble()
		b.Base = Layout.HoleCenter + Vector3.new(rng:NextNumber(-8, 8), 0, rng:NextNumber(-8, 8))
		b.Y = rng:NextNumber(-40, -2)
		table.insert(holeBubbles, b)
	end

	-- 깊이에 따라 화면 색
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DepthTint"
	cc.Parent = Lighting
	local surfaceTint = Color3.fromRGB(225, 245, 255)

	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for model, phase in tankFish do
			local base = model:GetAttribute("BaseCF")
			if base and model.Parent then
				local swim = math.sin(t * 0.6 + phase)
				model:PivotTo(base * CFrame.new(0, math.sin(t * 1.5 + phase) * 0.3, swim * 1.2) * CFrame.Angles(0, math.sin(t * 0.6 + phase + 1.2) * 0.25, 0))
			end
		end
		for _, s in swimmers do
			s.Angle += s.Speed * dt
			local pos = Vector3.new(math.cos(s.Angle) * s.Radius, s.Height + math.sin(t + s.Radius) * 2, math.sin(s.Angle) * s.Radius)
			local tangent = Vector3.new(-math.sin(s.Angle), 0, math.cos(s.Angle)) * math.sign(s.Speed)
			s.Model:PivotTo(CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, math.sin(t * 6) * 0.15, 0))
		end
		for _, b in bubbles do
			b.Y += b.Speed * dt
			if b.Y > 90 then
				b.Y = 0
			end
			b.Part.Position = b.Base + Vector3.new(math.sin(t * 2 + b.Y * 0.1) * 0.6, b.Y, 0)
		end
		for _, b in holeBubbles do
			b.Y += b.Speed * dt
			if b.Y > -2 then
				b.Y = rng:NextNumber(-40, -20)
			end
			b.Part.Position = b.Base + Vector3.new(math.sin(t * 2 + b.Y * 0.1) * 0.4, b.Y, 0)
		end

		local y = camera.CFrame.Position.Y
		local target
		local brightness = 0
		if y < -2 then
			local biome = Biomes.ForDepth(-y)
			target = biome.Tint
			brightness = -math.clamp(-y / 1200, 0, 0.25)
		else
			target = surfaceTint
		end
		cc.TintColor = cc.TintColor:Lerp(target, math.min(1, dt * 4))
		cc.Brightness += (brightness - cc.Brightness) * math.min(1, dt * 4)
	end)
end

return Ambient
