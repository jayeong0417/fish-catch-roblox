--!nocheck
-- 운동 동작. 서버가 캐릭터에 TrainKind(1~4) 와 TrainLevel(1~20) 속성을 붙이면
-- 모든 클라이언트가 각자 그 캐릭터의 관절을 움직여 보여준다.
--   1 아령: 양손에 아령을 들고 번갈아 팔 굽히기(컬) + 가끔 머리 위로 들기
--   2 바벨(벤치프레스 단계): 바벨을 들고 스쿼트 -> 일어나며 머리 위로 밀어 올리기
--   3 러닝머신: 벨트 위에서 팔꿈치를 굽히고 달리기
--   4 샌드백: 권투 장갑을 끼고 가드 자세에서 잽, 스트레이트 번갈아 치기
-- 손에 드는 도구는 그 사람 운동기구의 단계 디자인(나무/쇠/황금/다이아/우주)과 똑같은 색·재질이다.
-- 운동이 끝나면 도구는 바로 사라지고 관절은 원래대로 돌아온다.
-- R6, R15 캐릭터 모두 지원 (R15 는 팔꿈치·무릎까지 움직임).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EquipmentModel = require(Shared.EquipmentModel)

local Animator = {}

local PROP_NAME = "WorkoutProp"
local active = {} -- [character] = rig

local JOINTS = { "RightArm", "LeftArm", "RightLeg", "LeftLeg", "Root", "RightElbow", "LeftElbow", "RightKnee", "LeftKnee", "Waist" }

local function findJoints(character)
	local function joint(partName, jointName)
		local p = character:FindFirstChild(partName)
		return p and p:FindFirstChild(jointName)
	end
	if character:FindFirstChild("RightUpperArm") then
		return {
			R15 = true,
			RightArm = joint("RightUpperArm", "RightShoulder"),
			LeftArm = joint("LeftUpperArm", "LeftShoulder"),
			RightElbow = joint("RightLowerArm", "RightElbow"),
			LeftElbow = joint("LeftLowerArm", "LeftElbow"),
			RightLeg = joint("RightUpperLeg", "RightHip"),
			LeftLeg = joint("LeftUpperLeg", "LeftHip"),
			RightKnee = joint("RightLowerLeg", "RightKnee"),
			LeftKnee = joint("LeftLowerLeg", "LeftKnee"),
			Waist = joint("UpperTorso", "Waist"),
			Root = joint("LowerTorso", "Root"),
			RightHand = character:FindFirstChild("RightHand"),
			LeftHand = character:FindFirstChild("LeftHand"),
		}
	end
	return {
		R15 = false,
		RightArm = joint("Torso", "Right Shoulder"),
		LeftArm = joint("Torso", "Left Shoulder"),
		RightLeg = joint("Torso", "Right Hip"),
		LeftLeg = joint("Torso", "Left Hip"),
		Root = joint("HumanoidRootPart", "RootJoint"),
		RightHand = character:FindFirstChild("Right Arm"),
		LeftHand = character:FindFirstChild("Left Arm"),
	}
end

-- 관절을 앞(+)뒤(-)로 돌리는 CFrame. R15 는 X축, R6 는 Z축(왼쪽은 반대 방향)
local function swing(rig, name, angle)
	if rig.R15 then
		return CFrame.Angles(angle, 0, 0)
	end
	local sign = if string.find(name, "Left") then -1 else 1
	return CFrame.Angles(0, 0, sign * angle)
end

local function pose(rig, name, angle, extra)
	local joint = rig[name]
	local original = rig.Original[name]
	if joint and original then
		joint.C0 = original * swing(rig, name, angle) * (extra or CFrame.new())
	end
end

-------------------------------------------------------------------------------
-- 손에 드는 도구
-------------------------------------------------------------------------------
local function gripCFrame(rig, hand)
	return hand.CFrame * (if rig.R15 then CFrame.new(0, -0.3, 0) else CFrame.new(0, -1.1, 0))
end

local function newProp(character)
	local model = Instance.new("Model")
	model.Name = PROP_NAME
	model.Parent = character
	return model
end

local function piece(model, hand, cf, shape, size, color, material)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.CFrame = cf
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
	if material == Enum.Material.Neon then
		p.Material = Enum.Material.Neon
	end
	return p
end

-- 운동기구 아령과 같은 디자인 (손잡이 = Trim, 원판 = Weight)
local function dumbbellAt(model, hand, cf, t, length, plate)
	piece(model, hand, cf, Enum.PartType.Cylinder, Vector3.new(length, 0.28, 0.28), t.Trim, t.TrimMaterial)
	for _, side in { -1, 1 } do
		piece(model, hand, cf * CFrame.new(side * length * 0.42, 0, 0), Enum.PartType.Cylinder, Vector3.new(0.35, plate, plate), t.Weight, t.Material)
	end
end

local function buildProps(rig, character, kind, level)
	local t = EquipmentModel.TierOf(level)
	local model = newProp(character)
	local right, left = rig.RightHand, rig.LeftHand
	if kind == 1 then
		for _, hand in { right, left } do
			if hand then
				dumbbellAt(model, hand, gripCFrame(rig, hand), t, 1.6, 1)
			end
		end
	elseif kind == 2 then
		-- 바벨: 오른손에 붙여서 왼손 쪽까지 이어지게
		if right and left then
			local rightGrip = gripCFrame(rig, right)
			local leftGrip = gripCFrame(rig, left)
			local mid = (rightGrip.Position + leftGrip.Position) / 2
			local axis = (leftGrip.Position - rightGrip.Position)
			if axis.Magnitude < 0.5 then
				axis = rightGrip.RightVector * -1
			end
			local cf = CFrame.lookAt(mid, mid + axis.Unit) * CFrame.Angles(0, math.rad(90), 0)
			local length = axis.Magnitude + 2.6
			piece(model, right, cf, Enum.PartType.Cylinder, Vector3.new(length, 0.26, 0.26), t.Trim, t.TrimMaterial)
			for _, side in { -1, 1 } do
				piece(model, right, cf * CFrame.new(side * (length / 2 - 0.5), 0, 0), Enum.PartType.Cylinder, Vector3.new(0.4, 1.7, 1.7), t.Weight, t.Material)
			end
		end
	elseif kind == 4 then
		-- 권투 장갑 (운동기구 샌드백 색)
		for _, hand in { right, left } do
			if hand then
				local cf = hand.CFrame * CFrame.new(0, if rig.R15 then -0.15 else -0.9, 0)
				piece(model, hand, cf, Enum.PartType.Ball, Vector3.one * 1.15, t.Main, t.Material)
				piece(model, hand, cf * CFrame.new(0, 0.5, 0), Enum.PartType.Cylinder, Vector3.new(0.3, 0.9, 0.9), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
			end
		end
	end
	return model
end

local function removeProps(character)
	for _, child in character:GetChildren() do
		if child.Name == PROP_NAME then
			child:Destroy()
		end
	end
end

-------------------------------------------------------------------------------
local function setup(character, kind, level)
	local rig = findJoints(character)
	rig.Kind = kind
	rig.Level = level
	rig.Character = character
	rig.Start = os.clock()
	rig.Original = {}
	for _, name in JOINTS do
		if rig[name] then
			rig.Original[name] = rig[name].C0
		end
	end
	removeProps(character)
	return rig
end

local function teardown(rig)
	for name, c0 in rig.Original do
		if rig[name] and rig[name].Parent then
			rig[name].C0 = c0
		end
	end
	if rig.Character then
		removeProps(rig.Character)
	end
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function animate(rig)
	local t = os.clock() - rig.Start
	local kind = rig.Kind
	local bob = 0
	local r15 = rig.R15
	if kind == 1 then
		-- 아령 컬: 오른팔, 왼팔 번갈아 굽히기. 4번에 한 번은 양팔을 머리 위로
		local cycle = t % 6
		if cycle < 4.5 then
			local r = (math.sin(t * 4) + 1) / 2
			local l = (math.sin(t * 4 + math.pi) + 1) / 2
			if r15 then
				pose(rig, "RightArm", math.rad(10 + 15 * r))
				pose(rig, "LeftArm", math.rad(10 + 15 * l))
				pose(rig, "RightElbow", math.rad(10 + 125 * r))
				pose(rig, "LeftElbow", math.rad(10 + 125 * l))
			else
				pose(rig, "RightArm", math.rad(10 + 100 * r))
				pose(rig, "LeftArm", math.rad(10 + 100 * l))
			end
			if rig.Waist then
				rig.Waist.C0 = rig.Original.Waist * CFrame.Angles(0, math.rad(6 * (r - l)), 0)
			end
		else
			local up = math.sin((cycle - 4.5) / 1.5 * math.pi)
			pose(rig, "RightArm", math.rad(lerp(25, 170, up)))
			pose(rig, "LeftArm", math.rad(lerp(25, 170, up)))
			pose(rig, "RightElbow", math.rad(lerp(120, 5, up)))
			pose(rig, "LeftElbow", math.rad(lerp(120, 5, up)))
		end
		bob = 0.05 * math.sin(t * 8)
	elseif kind == 2 then
		-- 바벨: 스쿼트로 앉았다가 일어나면서 머리 위로 밀어 올리기
		local p = (math.sin(t * 2.4 - math.pi / 2) + 1) / 2 -- 0 = 앉음, 1 = 일어나서 위로
		local d = 1 - p
		if r15 then
			pose(rig, "RightArm", math.rad(lerp(95, 172, p)))
			pose(rig, "LeftArm", math.rad(lerp(95, 172, p)))
			pose(rig, "RightElbow", math.rad(lerp(135, 5, p)))
			pose(rig, "LeftElbow", math.rad(lerp(135, 5, p)))
			pose(rig, "RightLeg", math.rad(70 * d))
			pose(rig, "LeftLeg", math.rad(70 * d))
			pose(rig, "RightKnee", math.rad(-110 * d))
			pose(rig, "LeftKnee", math.rad(-110 * d))
			bob = -1.1 * d
		else
			pose(rig, "RightArm", math.rad(lerp(100, 175, p)))
			pose(rig, "LeftArm", math.rad(lerp(100, 175, p)))
			pose(rig, "RightLeg", math.rad(35 * d))
			pose(rig, "LeftLeg", math.rad(35 * d))
			bob = -0.6 * d
		end
	elseif kind == 3 then
		-- 러닝머신: 팔꿈치 굽히고 달리기
		local s = math.sin(t * 11)
		pose(rig, "RightArm", math.rad(50 * s))
		pose(rig, "LeftArm", math.rad(-50 * s))
		pose(rig, "RightElbow", math.rad(85))
		pose(rig, "LeftElbow", math.rad(85))
		pose(rig, "RightLeg", math.rad(-50 * s))
		pose(rig, "LeftLeg", math.rad(50 * s))
		pose(rig, "RightKnee", math.rad(-20 - 60 * math.max(0, s)))
		pose(rig, "LeftKnee", math.rad(-20 - 60 * math.max(0, -s)))
		if rig.Waist then
			rig.Waist.C0 = rig.Original.Waist * CFrame.Angles(math.rad(-8), math.rad(8 * s), 0)
		end
		bob = 0.3 * math.abs(math.sin(t * 11))
	elseif kind == 4 then
		-- 샌드백: 가드 자세 -> 잽(왼손), 스트레이트(오른손) 번갈아
		local phase = (t * 3) % 2
		local left = math.max(0, math.sin(math.min(phase, 1) * math.pi))
		local right = math.max(0, math.sin(math.max(phase - 1, 0) * math.pi))
		if r15 then
			pose(rig, "RightArm", math.rad(lerp(55, 92, right)), CFrame.Angles(0, 0, math.rad(lerp(-20, 0, right))))
			pose(rig, "LeftArm", math.rad(lerp(55, 92, left)), CFrame.Angles(0, 0, math.rad(lerp(20, 0, left))))
			pose(rig, "RightElbow", math.rad(lerp(115, 0, right)))
			pose(rig, "LeftElbow", math.rad(lerp(115, 0, left)))
			pose(rig, "RightLeg", math.rad(-12))
			pose(rig, "LeftLeg", math.rad(15))
			pose(rig, "RightKnee", math.rad(-15))
			pose(rig, "LeftKnee", math.rad(-15))
		else
			pose(rig, "RightArm", math.rad(lerp(45, 95, right)))
			pose(rig, "LeftArm", math.rad(lerp(45, 95, left)))
		end
		if rig.Waist then
			rig.Waist.C0 = rig.Original.Waist * CFrame.Angles(0, math.rad(22 * (left - right)), 0)
		end
		bob = 0.1 * math.abs(math.sin(t * 6)) - 0.15
	end
	if rig.Root and rig.Original.Root then
		rig.Root.C0 = rig.Original.Root + Vector3.new(0, bob, 0)
	end
end

function Animator.Start()
	RunService.RenderStepped:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				local kind = character:GetAttribute("TrainKind")
				local level = character:GetAttribute("TrainLevel") or 1
				local rig = active[character]
				if rig and (not kind or rig.Kind ~= kind or rig.Level ~= level) then
					teardown(rig)
					active[character] = nil
					rig = nil
				end
				if kind and not rig then
					rig = setup(character, kind, level)
					active[character] = rig
				end
				if rig then
					animate(rig)
					-- 관절이 한 번 움직인 다음 (손 위치가 잡힌 뒤) 도구를 쥐어준다
					if not rig.PropsBuilt and os.clock() - rig.Start > 0.05 then
						rig.PropsBuilt = true
						buildProps(rig, character, kind, level)
					end
				elseif character:FindFirstChild(PROP_NAME) then
					removeProps(character) -- 운동이 끝났는데 남아 있으면 지운다
				end
			end
		end
		-- 사라진 캐릭터 정리
		for character, rig in active do
			if not character.Parent then
				teardown(rig)
				active[character] = nil
			end
		end
	end)
end

return Animator
