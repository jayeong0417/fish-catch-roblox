--!nocheck
-- 특성 (뮤테이션): 낚을 때 가끔 붙는다. 파워 게이지 칸이 높을수록 잘 붙는다.
--   색 특성 (금, 다이아, 에메랄드, 다크, 빛, 무지개, 천상): 색/재질이 바뀌고 돈을 더 번다 (Mult 배)
--   크기 특성 (큰, 거대한, 우주적): 몸이 커지고 돈을 더 번다. 보통 크기는 표시 안 함
--   색 특성과 크기 특성은 같이 붙을 수 있다 (돈 배율은 곱해짐)
-- 저장할 때는 물고기 id 뒤에 "@특성" 을 붙인다. 예) "Reef_3@Gold", "Reef_3@Gold@Huge"
local Mutations = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Weight: 특성이 붙었을 때 그중 무엇이 나올지 (클수록 흔함)
Mutations.List = {
	{ Id = "Gold", Name = "금", Prefix = "황금", Color = rgb(255, 200, 40), Mult = 1.5, Weight = 40 },
	{ Id = "Diamond", Name = "다이아", Prefix = "다이아", Color = rgb(170, 235, 255), Mult = 2, Weight = 25 },
	{ Id = "Emerald", Name = "에메랄드", Prefix = "에메랄드", Color = rgb(40, 210, 110), Mult = 2.5, Weight = 15 },
	{ Id = "Dark", Name = "다크", Prefix = "다크", Color = rgb(45, 30, 70), Mult = 3, Weight = 10 },
	{ Id = "Light", Name = "빛", Prefix = "빛의", Color = rgb(255, 250, 220), Mult = 4, Weight = 6 },
	{ Id = "Rainbow", Name = "무지개", Prefix = "무지개", Color = rgb(255, 120, 200), Mult = 6, Weight = 3 },
	{ Id = "Celestial", Name = "천상", Prefix = "천상의", Color = rgb(200, 220, 255), Mult = 10, Weight = 1 },
}

-- 크기 특성 (Scale: 몸 크기 배율)
Mutations.Sizes = {
	{ Id = "Big", Name = "큰", Prefix = "큰", Color = rgb(255, 170, 90), Mult = 1.5, Scale = 1.3, Weight = 70 },
	{ Id = "Huge", Name = "거대한", Prefix = "거대한", Color = rgb(255, 120, 60), Mult = 1.75, Scale = 1.7, Weight = 25 },
	{ Id = "Cosmic", Name = "우주적", Prefix = "우주적", Color = rgb(150, 110, 255), Mult = 2, Scale = 2.2, Weight = 5 },
}

Mutations.ById = {}
for i, m in Mutations.List do
	m.Index = i
	m.Group = "Color"
	Mutations.ById[m.Id] = m
end
for i, m in Mutations.Sizes do
	m.Index = i
	m.Group = "Size"
	Mutations.ById[m.Id] = m
end

-- 크기 특성이 붙을 확률: 칸 1 = 4%, 칸 20 = 20%
function Mutations.SizeChance(step: number, steps: number): number
	local a = math.clamp((step - 1) / math.max(1, steps - 1), 0, 1)
	return 0.04 + 0.16 * a * a
end

local function pick(list, rng)
	local total = 0
	for _, m in list do
		total += m.Weight
	end
	local x = rng:NextNumber() * total
	for _, m in list do
		x -= m.Weight
		if x <= 0 then
			return m
		end
	end
	return list[1]
end

-- 크기 특성 뽑기 (안 붙으면 nil)
function Mutations.RollSize(step: number, steps: number, rng: Random)
	if rng:NextNumber() >= Mutations.SizeChance(step, steps) then
		return nil
	end
	return pick(Mutations.Sizes, rng)
end

-- 특성이 붙을 확률: 파워 게이지 칸 1 = 2%, 칸 20 = 15% (높은 칸일수록 급격히 올라감)
function Mutations.Chance(step: number, steps: number): number
	local a = math.clamp((step - 1) / math.max(1, steps - 1), 0, 1)
	return 0.02 + 0.13 * a * a
end

-- 특성 뽑기 (안 붙으면 nil)
function Mutations.Roll(step: number, steps: number, rng: Random)
	if rng:NextNumber() >= Mutations.Chance(step, steps) then
		return nil
	end
	return pick(Mutations.List, rng)
end

return Mutations
