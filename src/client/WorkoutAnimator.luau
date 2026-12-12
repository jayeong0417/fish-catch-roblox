--!nocheck
-- 운동 동작. 서버가 캐릭터에 TrainKind(1~4) 와 TrainLevel(1~20) 속성을 붙이면
-- 모든 클라이언트가 각자 그 캐릭터의 관절을 움직여 보여준다.
--   1 아령: 양손에 아령을 들고 5가지 동작을 차례로 반복 (동작 사이는 부드럽게 이어짐)
--       번갈아 컬 -> 해머 컬(양팔 같이) -> 숄더 프레스(머리 위로) -> 사이드 레터럴 레이즈(옆으로) -> 덤벨 스쿼트
--   2 바벨(벤치프레스 단계): 바벨을 들고 스쿼트 -> 일어나며 머리 위로 밀어 올리기
--   3 러닝머신: 벨트 위에서 팔꿈치를 굽히고 달리기
--   4 샌드백: 권투 장갑을 끼고 가드 자세에서 잽, 스트레이트 번갈아 치기
-- 손에 드는 아령은 그 사람 운동기구의 단계 디자인(나무/돌/철/.../우주)과 똑같다.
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

local function buildProps(rig, character, kind, level)
	local style, scale = EquipmentModel.StyleOf(level)
	local model = newProp(character)
	local right, left = rig.RightHand, rig.LeftHand
	if kind == 1 then
		-- 운동기구와 같은 디자인의 아령을 양손에
		for _, hand in { right, left } do
			if hand then
				local glow = EquipmentModel.Dumbbell(model, gripCFrame(rig, hand), style, scale * 0.6, {})
				for _, p in model:GetChildren() do
					if p:IsA("BasePart") and not p:FindFirstChildOfClass("WeldConstraint") then
						p.Anchored = false
						p.Massless = true
						p.CanCollide = false
						p.CanQuery = false
						p.CanTouch = false
						p.Material = Enum.Material.SmoothPlastic
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = hand
						weld.Part1 = p
						weld.Parent = p
					end
				end
				for _, p in glow do
					p.Material = Enum.Material.Neon
				end
			end
		end
	else
		local t = { Trim = style.Handle, Weight = style.Weight, Main = style.Accent, Material = Enum.Material.SmoothPlastic, TrimMaterial = Enum.Material.SmoothPlastic }
		if kind == 4 then
			for _, hand in { right, left } do
				if hand then
					local cf = hand.CFrame * CFrame.new(0, if rig.R15 then -0.15 else -0.9, 0)
					piece(model, hand, cf, Enum.PartType.Ball, Vector3.one * 1.15, t.Main, t.Material)
				end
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

local animateDumbbell

-------------------------------------------------------------------------------
-- 아령 운동 루틴: 동작 5개를 차례로 (각 PHASE 초), 동작이 바뀔 때는 부드럽게 섞음
-------------------------------------------------------------------------------
local PHASE = 3.6
local BLEND = 0.45

-- 동작별 자세 (각도는 도 단위). 앞으로 들기 = Arm, 옆으로 들기 = Side, 팔꿈치 = Elbow, 엉덩이 = Leg, 무릎 = Knee
local ROUTINE = {
	-- 1. 번갈아 컬
	function(t)
		local r = (math.sin(t * 4.2) + 1) / 2
		local l = (math.sin(t * 4.2 + math.pi) + 1) / 2
		return { RA = 8 + 18 * r, LA = 8 + 18 * l, RE = 8 + 130 * r, LE = 8 + 130 * l, RS = 6, LS = 6, Yaw = 7 * (r - l), Pitch = -3 * (r + l), Bob = 0.04 * math.sin(t * 8.4), E = math.max(r, l) }
	end,
	-- 2. 해머 컬 (양팔 같이, 팔꿈치를 몸에 붙이고)
	function(t)
		local b = (math.sin(t * 3.6 - math.pi / 2) + 1) / 2
		return { RA = 12 + 12 * b, LA = 12 + 12 * b, RE = 10 + 125 * b, LE = 10 + 125 * b, RS = 12, LS = 12, Pitch = -6 * b, Bob = -0.08 * b, E = b }
	end,
	-- 3. 숄더 프레스 (어깨 앞에서 머리 위로 쭉)
	function(t)
		local p = (math.sin(t * 3 - math.pi / 2) + 1) / 2
		return { RA = lerp(95, 172, p), LA = lerp(95, 172, p), RE = lerp(115, 4, p), LE = lerp(115, 4, p), RS = lerp(28, 8, p), LS = lerp(28, 8, p), Pitch = 4 * p, Bob = 0.12 * p - 0.1, E = p }
	end,
	-- 4. 사이드 레터럴 레이즈 (양팔을 옆으로 어깨 높이까지)
	function(t)
		local p = (math.sin(t * 3.2 - math.pi / 2) + 1) / 2
		return { RA = 8, LA = 8, RE = 18, LE = 18, RS = lerp(8, 82, p), LS = lerp(8, 82, p), Pitch = -4, Bob = 0.05 * p, E = p }
	end,
	-- 5. 덤벨 스쿼트 (아령은 옆에 들고 앉았다 일어서기)
	function(t)
		local d = (math.sin(t * 2.6 - math.pi / 2) + 1) / 2
		return { RA = 6 + 20 * d, LA = 6 + 20 * d, RE = 10 + 15 * d, LE = 10 + 15 * d, RS = 10, LS = 10, RL = 75 * d, LL = 75 * d, RK = -115 * d, LK = -115 * d, Pitch = -18 * d, Bob = -1.15 * d, E = 1 - d }
	end,
}

local KEYS = { "RA", "LA", "RE", "LE", "RS", "LS", "RL", "LL", "RK", "LK", "Yaw", "Pitch", "Bob", "E" }

local function blendPose(a, b, w)
	local out = {}
	for _, k in KEYS do
		out[k] = lerp(a[k] or 0, b[k] or 0, w)
	end
	return out
end

animateDumbbell = function(rig, t)
	local index = math.floor(t / PHASE) % #ROUTINE + 1
	local local_t = t % PHASE
	local q = ROUTINE[index](t)
	if local_t > PHASE - BLEND then
		-- 다음 동작으로 부드럽게
		local nextQ = ROUTINE[index % #ROUTINE + 1](t)
		local w = (local_t - (PHASE - BLEND)) / BLEND
		q = blendPose(q, nextQ, w * w * (3 - 2 * w))
	end
	local rad = math.rad
	rig.Effort = q.E
	if rig.R15 then
		-- 옆으로 들기는 Z 축 (오른팔 +, 왼팔 -)
		pose(rig, "RightArm", rad(q.RA), CFrame.Angles(0, 0, rad(q.RS)))
		pose(rig, "LeftArm", rad(q.LA), CFrame.Angles(0, 0, -rad(q.LS)))
		pose(rig, "RightElbow", rad(q.RE))
		pose(rig, "LeftElbow", rad(q.LE))
		pose(rig, "RightLeg", rad(q.RL))
		pose(rig, "LeftLeg", rad(q.LL))
		pose(rig, "RightKnee", rad(q.RK))
		pose(rig, "LeftKnee", rad(q.LK))
		if rig.Waist then
			rig.Waist.C0 = rig.Original.Waist * CFrame.Angles(rad(q.Pitch), rad(q.Yaw), 0)
		end
		return q.Bob
	end
	-- R6: 팔꿈치가 없으니 팔 전체로 비슷하게 (옆으로 들기는 앞으로 들기로 대신)
	local function r6Arm(fwd, elbow, side)
		return fwd + elbow * 0.75 + side
	end
	pose(rig, "RightArm", rad(r6Arm(q.RA, q.RE, q.RS)))
	pose(rig, "LeftArm", rad(r6Arm(q.LA, q.LE, q.LS)))
	pose(rig, "RightLeg", rad(q.RL * 0.5))
	pose(rig, "LeftLeg", rad(q.LL * 0.5))
	return q.Bob * 0.55
end

-- 한 번 들어 올릴 때마다 (힘이 가장 들어간 순간) 불리는 함수들 → GymFx 가 이펙트를 터뜨림
local repListeners = {}
function Animator.OnRep(fn)
	table.insert(repListeners, fn)
end

local function animate(rig)
	-- 단계가 높을수록 조금 더 힘차고 빠르게
	local tempo = 1 + (math.clamp(rig.Level or 1, 1, 20) - 1) * 0.02
	local t = (os.clock() - rig.Start) * tempo
	local kind = rig.Kind
	local bob = 0
	local r15 = rig.R15
	if kind == 1 then
		bob = animateDumbbell(rig, t)
	elseif kind == 2 then
		-- 바벨: 스쿼트로 앉았다가 일어나면서 머리 위로 밀어 올리기
		local p = (math.sin(t * 2.4 - math.pi / 2) + 1) / 2 -- 0 = 앉음, 1 = 일어나서 위로
		local d = 1 - p
		rig.Effort = p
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
		rig.Effort = math.abs(s)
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
		rig.Effort = math.max(left, right)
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
	-- 힘이 꼭대기에 닿는 순간 = 1회
	local effort = rig.Effort or 0
	if effort > 0.93 and not rig.AtTop then
		rig.AtTop = true
		for _, fn in repListeners do
			task.spawn(fn, rig.Character, rig.Level or 1, rig)
		end
	elseif effort < 0.6 then
		rig.AtTop = false
	end
end

-- 지금 운동 중인 캐릭터들 (GymFx 가 오라를 붙일 때 씀)
function Animator.Active()
	return active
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
