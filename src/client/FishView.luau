--!nocheck
-- UI 안에 3D 물고기 / 미끼 모습 보여주기 (ViewportFrame)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FishModel = require(Shared.FishModel)

local FishView = {}

local function strip(model)
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("BillboardGui") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
			d:Destroy()
		end
	end
end

local function frame(parent, model, props, angle)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1, -0.5)
	for k, v in props or {} do
		vp[k] = v
	end
	strip(model)
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local dist = math.max(size.X, size.Y, size.Z) * 1.15 + 0.6
	model.Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(center + angle * dist, center)
	camera.Parent = vp
	vp.CurrentCamera = camera
	vp.Parent = parent
	return vp
end

-- 물고기 3D 모습
function FishView.Fish(parent, fish, props)
	local model = FishModel.Build(fish, false)
	return frame(parent, model, props, Vector3.new(1.3, 0.45, -0.6))
end

-- 미끼 3D 모습
function FishView.Bait(parent, baitId, props)
	local model = FishModel.BuildBait(baitId)
	return frame(parent, model, props, Vector3.new(1, 0.6, 1))
end

return FishView
