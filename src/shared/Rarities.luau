--!nocheck
-- 물고기 등급 12개. 순서가 곧 등급의 높이 (1 = 가장 흔함).
-- Weight: 기본 뽑기 확률 가중치
-- Income: 1초에 버는 돈 배율
-- 좋은 등급일수록 줄 당기기 미니게임이 어려워진다 (src/shared/Fishing.luau)
local Rarities = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Rarities.List = {
	{ Id = "Common", Name = "일반", Color = rgb(205, 205, 205), Weight = 600, Income = 1 },
	{ Id = "Uncommon", Name = "고급", Color = rgb(95, 220, 95), Weight = 250, Income = 1.6 },
	{ Id = "Rare", Name = "희귀", Color = rgb(70, 145, 255), Weight = 100, Income = 2.5 },
	{ Id = "Epic", Name = "에픽", Color = rgb(175, 85, 255), Weight = 40, Income = 4 },
	{ Id = "Heroic", Name = "영웅", Color = rgb(255, 120, 60), Weight = 15, Income = 6.5 },
	{ Id = "Mythic", Name = "신화", Color = rgb(255, 80, 160), Weight = 6, Income = 10 },
	{ Id = "Legendary", Name = "전설", Color = rgb(255, 190, 40), Weight = 2.5, Income = 16 },
	{ Id = "Ancient", Name = "고대", Color = rgb(170, 120, 70), Weight = 1, Income = 26 },
	{ Id = "Secret", Name = "비밀", Color = rgb(60, 255, 230), Weight = 0.4, Income = 45 },
	{ Id = "Celestial", Name = "천상", Color = rgb(150, 200, 255), Weight = 0.15, Income = 80 },
	{ Id = "Divine", Name = "신성", Color = rgb(255, 250, 150), Weight = 0.05, Income = 150 },
	{ Id = "Infinity", Name = "무한", Color = rgb(255, 60, 60), Weight = 0.015, Income = 300, Rainbow = true },
}

-- 행운이 높을수록 높은 등급의 가중치가 커진다.
-- 등급 r 의 가중치 = Weight * luck ^ ((r - 1) * LuckCurve)
Rarities.LuckCurve = 0.3

function Rarities.Get(index: number)
	return Rarities.List[index]
end

-- '무한' 등급은 무지개색으로 바뀐다
function Rarities.ColorOf(index: number, t: number?): Color3
	local r = Rarities.List[index]
	if r and r.Rainbow then
		return Color3.fromHSV(((t or os.clock()) * 0.25) % 1, 0.8, 1)
	end
	return r and r.Color or Color3.new(1, 1, 1)
end

-- 주어진 행운으로 각 등급이 나올 확률(0~1) 목록
function Rarities.Chances(luck: number): { number }
	local weights = {}
	local total = 0
	for i, r in Rarities.List do
		local w = r.Weight * luck ^ ((i - 1) * Rarities.LuckCurve)
		weights[i] = w
		total += w
	end
	for i, w in weights do
		weights[i] = w / total
	end
	return weights
end

function Rarities.Roll(luck: number, rng: Random): number
	local chances = Rarities.Chances(luck)
	local roll = rng:NextNumber()
	local acc = 0
	for i, c in chances do
		acc += c
		if roll <= acc then
			return i
		end
	end
	return 1
end

return Rarities
