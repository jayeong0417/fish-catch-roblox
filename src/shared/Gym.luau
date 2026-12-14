--!nocheck
-- 운동기구(20단계)와 레벨/경험치.
-- 운동하면 1초마다 운동기구의 Gain 만큼 경험치가 오른다.
-- 경험치를 다 채우면 레벨 업 -> 힘이 오른다. 레벨이 높을수록 필요한 경험치도, 오르는 힘도 많아진다.
local Gym = {}

-- 운동기구는 언제나 아령. 단계마다 아령 디자인만 바뀐다 (EquipmentModel.Styles).
Gym.Levels = {
	{ Name = "나무 아령", Gain = 2, Cost = 0 },
	{ Name = "돌 아령", Gain = 3, Cost = 150 },
	{ Name = "철 아령", Gain = 5, Cost = 600 },
	{ Name = "구리 아령", Gain = 8, Cost = 2500 },
	{ Name = "은 아령", Gain = 12, Cost = 9000 },
	{ Name = "금 아령", Gain = 18, Cost = 30000 },
	{ Name = "루비 아령", Gain = 27, Cost = 100000 },
	{ Name = "사파이어 아령", Gain = 40, Cost = 350000 },
	{ Name = "에메랄드 아령", Gain = 60, Cost = 1200000 },
	{ Name = "자수정 아령", Gain = 90, Cost = 4000000 },
	{ Name = "다이아몬드 아령", Gain = 135, Cost = 13000000 },
	{ Name = "흑요석 아령", Gain = 200, Cost = 45000000 },
	{ Name = "용암 아령", Gain = 300, Cost = 150000000 },
	{ Name = "얼음 수정 아령", Gain = 450, Cost = 500000000 },
	{ Name = "번개 아령", Gain = 680, Cost = 1600000000 },
	{ Name = "무지개 아령", Gain = 1000, Cost = 5000000000 },
	{ Name = "네온 아령", Gain = 1500, Cost = 16000000000 },
	{ Name = "은하 아령", Gain = 2300, Cost = 50000000000 },
	{ Name = "별빛 아령", Gain = 3500, Cost = 160000000000 },
	{ Name = "우주 아령", Gain = 5000, Cost = 500000000000 },
}

Gym.MaxLevel = #Gym.Levels
Gym.TrainInterval = 1 -- 초
Gym.ZoneRadius = 9 -- 운동기구 둘레 원 (이 안에 들어가면 자동으로 운동 시작)
Gym.UseDistance = Gym.ZoneRadius + 2

-- 레벨 L 에서 다음 레벨까지 필요한 경험치
function Gym.XpNeeded(level: number): number
	return math.floor(20 * 1.15 ^ (level - 1))
end

-- 레벨 L 에서 L+1 로 올라갈 때 오르는 힘
function Gym.LevelStrength(level: number): number
	return math.floor(10 * 1.12 ^ (level - 1))
end

-- 힘 -> 미끼가 내려갈 수 있는 최대 깊이 (스터드 = m)
function Gym.MaxDepth(strength: number): number
	return math.min(15 + 2 * math.sqrt(math.max(0, strength)), Gym.DepthCap)
end

-- 최대 깊이(795m, 바이옴 16개 끝)에 필요한 힘. 이보다 세도 깊이는 같다
Gym.DepthCap = 795
Gym.MaxStrength = ((Gym.DepthCap - 15) / 2) ^ 2

-- 실제로 쓰는 힘 = 내 힘 x 힘 조절(0~1)
function Gym.UsedStrength(data): number
	local pct = math.clamp(tonumber(data.StrengthPct) or 1, 0, 1)
	return math.floor(data.Strength * pct)
end

-- 힘이 세지면 조금 더 빨리 달린다 (최대 +12)
function Gym.WalkBonus(strength: number): number
	return math.min(12, math.log10(math.max(0, strength) + 1) * 2.5)
end

return Gym
