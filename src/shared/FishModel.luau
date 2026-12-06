--!nocheck
-- 물고기 임시 모델 (레고 블록으로 만든 물고기). 머리는 -Z 방향.
-- 이름에 따라 모양이 바뀐다: 물고기, 장어/용, 해파리, 문어, 게, 거북, 가오리 (Biomes.luau 의 Kind)
-- 나중에 진짜 모델로 바꾸려면 ReplicatedStorage.FishModels 폴더에
-- 물고기 이름(예: "흰동가리")과 같은 이름의 Model 을 넣으면 그 모델을 복사해서 쓴다. (PrimaryPart 를 꼭 지정하세요)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rarities = require(script.Parent.Rarities)
local Baits = require(script.Parent.Baits)
local Lego = require(script.Parent.Lego)

local FishModel = {}

local BLACK = Color3.fromRGB(20, 20, 25)
local WHITE = Color3.fromRGB(255, 255, 255)

local function part(model, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	p.CastShadow = false
	for k, v in props do
		p[k] = v
	end
	p.Parent = model
	return p
end

local function darker(c: Color3, a: number)
	return c:Lerp(Color3.new(0, 0, 0), a)
end

local function lighter(c: Color3, a: number)
	return c:Lerp(WHITE, a)
end

local function eyes(model, s, cf: CFrame, spread: number)
	for _, side in { -1, 1 } do
		part(model, { Name = "Eye", Size = Vector3.new(0.2, 0.35, 0.35) * s, Color = WHITE, CFrame = cf * CFrame.new(side * spread * s, 0, 0) })
		part(model, { Name = "Pupil", Size = Vector3.new(0.22, 0.18, 0.18) * s, Color = BLACK, CFrame = cf * CFrame.new(side * spread * s, 0, -0.06 * s) })
	end
end

local builders = {}

function builders.fish(model, c, s)
	local body = part(model, { Name = "Body", Size = Vector3.new(1, 1.4, 2.4) * s, Color = c })
	part(model, { Name = "Belly", Size = Vector3.new(1.04, 0.45, 2) * s, Color = lighter(c, 0.45), CFrame = CFrame.new(0, -0.5 * s, 0.05 * s) })
	part(model, { Name = "Nose", Size = Vector3.new(0.8, 0.9, 0.5) * s, Color = c, CFrame = CFrame.new(0, -0.05 * s, -1.4 * s) })
	part(model, { Name = "Stripe", Size = Vector3.new(1.06, 1.2, 0.3) * s, Color = lighter(c, 0.7), CFrame = CFrame.new(0, 0.05 * s, -0.5 * s) })
	part(model, { Name = "TailStem", Size = Vector3.new(0.5, 0.7, 0.5) * s, Color = c, CFrame = CFrame.new(0, 0, 1.4 * s) })
	part(model, { Name = "Tail", Size = Vector3.new(0.2, 1.5, 0.7) * s, Color = darker(c, 0.15), CFrame = CFrame.new(0, 0, 1.9 * s) })
	part(model, { Name = "Fin", Size = Vector3.new(0.2, 0.6, 1.1) * s, Color = darker(c, 0.15), CFrame = CFrame.new(0, 0.95 * s, 0.1 * s) })
	for _, side in { -1, 1 } do
		part(model, { Name = "SideFin", Size = Vector3.new(0.5, 0.15, 0.6) * s, Color = darker(c, 0.15), CFrame = CFrame.new(side * 0.7 * s, -0.3 * s, -0.3 * s) })
	end
	eyes(model, s, CFrame.new(0, 0.25 * s, -0.95 * s), 0.5)
	return body
end

function builders.eel(model, c, s)
	local body = part(model, { Name = "Body", Size = Vector3.new(1, 1, 1.4) * s, Color = c })
	part(model, { Name = "Head", Size = Vector3.new(1.1, 1, 1.2) * s, Color = c, CFrame = CFrame.new(0, 0.05 * s, -1.2 * s) })
	part(model, { Name = "Jaw", Size = Vector3.new(0.9, 0.35, 0.9) * s, Color = lighter(c, 0.4), CFrame = CFrame.new(0, -0.45 * s, -1.3 * s) })
	for i = 1, 4 do
		local w = (1 - i * 0.16) * s
		part(model, { Name = "Segment", Size = Vector3.new(w, w, 1.2 * s), Color = if i % 2 == 0 then c else darker(c, 0.12), CFrame = CFrame.new(math.sin(i) * 0.25 * s, 0, (0.4 + i * 1.1) * s) })
	end
	part(model, { Name = "Fin", Size = Vector3.new(0.15, 0.4, 4) * s, Color = lighter(c, 0.3), CFrame = CFrame.new(0, 0.6 * s, 1.6 * s) })
	eyes(model, s, CFrame.new(0, 0.35 * s, -1.4 * s), 0.55)
	return body
end

function builders.jelly(model, c, s)
	local body = part(model, { Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2) * s, Color = c, Transparency = 0.25 })
	part(model, { Name = "Rim", Size = Vector3.new(2.1, 0.3, 2.1) * s, Color = lighter(c, 0.4), CFrame = CFrame.new(0, -0.4 * s, 0), Transparency = 0.2 })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		part(model, { Name = "Tentacle", Size = Vector3.new(0.18, 2 + (i % 2) * 0.8, 0.18) * s, Color = lighter(c, 0.3), CFrame = CFrame.new(math.cos(a) * 0.6 * s, -1.6 * s, math.sin(a) * 0.6 * s), Transparency = 0.2 })
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 8 * s
	light.Brightness = 1
	light.Parent = body
	return body
end

function builders.octo(model, c, s)
	local body = part(model, { Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2.2, 2) * s, Color = c, CFrame = CFrame.new(0, 0.4 * s, 0) })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local cf = CFrame.new(math.cos(a) * 0.8 * s, -0.9 * s, math.sin(a) * 0.8 * s) * CFrame.Angles(0, -a, math.rad(25))
		part(model, { Name = "Leg", Size = Vector3.new(0.35, 1.6, 0.35) * s, Color = darker(c, 0.1), CFrame = cf })
	end
	eyes(model, s, CFrame.new(0, 0.3 * s, -0.95 * s), 0.4)
	return body
end

function builders.crab(model, c, s)
	local body = part(model, { Name = "Body", Size = Vector3.new(2.2, 0.8, 1.6) * s, Color = c })
	for _, side in { -1, 1 } do
		part(model, { Name = "Arm", Size = Vector3.new(0.3, 0.3, 0.8) * s, Color = c, CFrame = CFrame.new(side * 1.1 * s, 0, -0.9 * s) })
		part(model, { Name = "Claw", Size = Vector3.new(0.7, 0.6, 0.7) * s, Color = darker(c, 0.1), CFrame = CFrame.new(side * 1.2 * s, 0.1 * s, -1.4 * s) })
		for i = -1, 1 do
			part(model, { Name = "Leg", Size = Vector3.new(0.9, 0.2, 0.2) * s, Color = darker(c, 0.2), CFrame = CFrame.new(side * 1.4 * s, -0.4 * s, i * 0.45 * s) * CFrame.Angles(0, 0, side * math.rad(-30)) })
		end
		part(model, { Name = "Stalk", Size = Vector3.new(0.15, 0.5, 0.15) * s, Color = c, CFrame = CFrame.new(side * 0.4 * s, 0.6 * s, -0.6 * s) })
		part(model, { Name = "Eye", Size = Vector3.new(0.3, 0.3, 0.3) * s, Color = BLACK, CFrame = CFrame.new(side * 0.4 * s, 0.9 * s, -0.6 * s) })
	end
	return body
end

function builders.turtle(model, c, s)
	local body = part(model, { Name = "Body", Size = Vector3.new(2.2, 0.9, 2.6) * s, Color = darker(c, 0.25) })
	part(model, { Name = "Shell", Size = Vector3.new(1.6, 0.5, 2) * s, Color = c, CFrame = CFrame.new(0, 0.6 * s, 0) })
	part(model, { Name = "Head", Size = Vector3.new(0.8, 0.7, 0.9) * s, Color = lighter(c, 0.35), CFrame = CFrame.new(0, 0.1 * s, -1.7 * s) })
	for _, side in { -1, 1 } do
		for _, front in { -1, 1 } do
			part(model, { Name = "Flipper", Size = Vector3.new(1, 0.2, 0.6) * s, Color = lighter(c, 0.35), CFrame = CFrame.new(side * 1.4 * s, -0.2 * s, front * 0.8 * s) })
		end
	end
	eyes(model, s, CFrame.new(0, 0.25 * s, -1.9 * s), 0.3)
	return body
end

function builders.ray(model, c, s)
	local body = part(model, { Name = "Body", Size = Vector3.new(1.4, 0.5, 2) * s, Color = c })
	for _, side in { -1, 1 } do
		part(model, { Name = "Wing", Size = Vector3.new(1.4, 0.3, 1.4) * s, Color = c, CFrame = CFrame.new(side * 0.9 * s, 0, 0) * CFrame.Angles(0, math.rad(45), 0) })
	end
	part(model, { Name = "Belly", Size = Vector3.new(1.2, 0.52, 1.6) * s, Color = lighter(c, 0.4), CFrame = CFrame.new(0, -0.02 * s, 0) })
	part(model, { Name = "Tail", Size = Vector3.new(0.15, 0.15, 2.6) * s, Color = darker(c, 0.2), CFrame = CFrame.new(0, 0, 2.3 * s) })
	eyes(model, s, CFrame.new(0, 0.25 * s, -0.8 * s), 0.35)
	return body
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
		local builder = builders[fish.Kind] or builders.fish
		local body = builder(model, fish.Color, scale)
		-- 높은 등급은 반짝반짝
		if fish.Rarity >= 7 and not body:FindFirstChildOfClass("PointLight") then
			local light = Instance.new("PointLight")
			light.Color = rarity.Color
			light.Range = 10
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
			sparkle.Size = NumberSequence.new(0.4)
			sparkle.Parent = body
		end
		model.PrimaryPart = body
		Lego.Apply(model)
	end

	model.Name = fish.Name
	model:SetAttribute("FishId", fish.Id)

	if showLabel ~= false then
		local primary = model.PrimaryPart
		local bb = Instance.new("BillboardGui")
		bb.Name = "Label"
		bb.Size = UDim2.fromOffset(150, 40)
		bb.StudsOffset = Vector3.new(0, 2 * scale + 1, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 150
		bb.Parent = primary
		local nameLabel = Instance.new("TextLabel")
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
		nameLabel.Font = Enum.Font.GothamBold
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

-- 미끼 모양 파트
function FishModel.BuildBait(baitId: string)
	local bait = Baits.Get(baitId) or Baits.Get(Baits.Default)
	local p = Instance.new("Part")
	p.Name = "Bait_" .. bait.Id
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.one * bait.Size
	p.Color = bait.Color
	p.Shape = Enum.PartType[bait.Shape]
	Lego.ApplyPart(p)
	if bait.Neon then
		p.Material = Enum.Material.Neon
	end
	if bait.Shape == "Cylinder" then
		p.Size = Vector3.new(bait.Size * 1.6, bait.Size * 0.5, bait.Size * 0.5)
	end
	return p
end

return FishModel
