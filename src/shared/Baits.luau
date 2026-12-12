--!nocheck
-- 미끼 목록. 비싼 미끼일수록 행운(Luck)이 높아 좋은 등급이 나올 확률이 올라간다.
-- 한 번 사면 영원히 무한으로 쓸 수 있다. 지렁이는 처음부터 가지고 있다.
local Baits = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- 미끼 48개. 순서대로 값이 오르고 행운(Luck)도 오른다.
-- { Id, 이름, 모양(Style), 색, 무지개? }
-- Style 은 FishModel.BuildBait 의 모양 (지렁이, 새우, 깃털 플라이, 미노우, 지그, 결정, 별, 은하 ...)
local DEFS = {
	{ "worm", "지렁이", "worm", rgb(225, 120, 130) },
	{ "dough", "빵 반죽", "dough", rgb(240, 220, 170) },
	{ "corn", "옥수수 알갱이", "corn", rgb(255, 215, 60) },
	{ "shrimp", "새우", "shrimp", rgb(255, 150, 100) },
	{ "cricket", "귀뚜라미", "bug", rgb(125, 90, 50) },
	{ "roe", "물고기 알", "roe", rgb(255, 120, 60) },
	{ "squid", "오징어 조각", "squid", rgb(245, 235, 225) },
	{ "anchovy", "작은 멸치", "minnow", rgb(170, 190, 210) },
	{ "redFly", "빨간 깃털 플라이", "fly", rgb(255, 80, 80) },
	{ "spoon", "반짝이 스푼", "spoon", rgb(200, 210, 220) },
	{ "crabLeg", "꽃게 다리", "crab", rgb(230, 80, 60) },
	{ "jig", "노랑 지그", "jig", rgb(255, 200, 40) },
	{ "glowWorm", "형광 지렁이", "worm", rgb(120, 255, 90) },
	{ "butterShrimp", "버터 새우", "shrimp", rgb(255, 210, 120) },
	{ "silverMinnow", "은빛 미노우", "minnow", rgb(225, 235, 245) },
	{ "goldWorm", "황금 지렁이", "worm", rgb(255, 210, 40) },
	{ "fireFly", "불꽃 플라이", "fly", rgb(255, 120, 30) },
	{ "iceCrystal", "얼음 결정", "crystal", rgb(170, 230, 255) },
	{ "jellyDrop", "해파리 젤리", "jelly", rgb(200, 140, 255) },
	{ "rainbowShrimp", "무지개 새우", "shrimp", rgb(255, 120, 230), true },
	{ "octoArm", "문어 다리", "squid", rgb(200, 90, 140) },
	{ "pearlShell", "진주 조개", "shell", rgb(245, 230, 240) },
	{ "lavaRock", "용암 돌", "flame", rgb(255, 90, 20) },
	{ "emeraldJig", "에메랄드 지그", "jig", rgb(40, 220, 110) },
	{ "thunderSpoon", "번개 스푼", "spoon", rgb(255, 240, 90) },
	{ "ghostMinnow", "유령 미노우", "minnow", rgb(200, 255, 250) },
	{ "starLure", "별빛 루어", "star", rgb(90, 255, 230) },
	{ "moonOrb", "달빛 구슬", "orb", rgb(220, 230, 255) },
	{ "deepLantern", "심해 초롱", "lantern", rgb(120, 255, 240) },
	{ "sapphire", "사파이어 원석", "gem", rgb(40, 110, 255) },
	{ "ruby", "루비 원석", "gem", rgb(230, 30, 60) },
	{ "phoenixFeather", "불사조 깃털", "feather", rgb(255, 140, 30) },
	{ "dragonScale", "용의 비늘", "gem", rgb(60, 200, 140) },
	{ "trident", "해왕의 삼지창", "trident", rgb(255, 205, 60) },
	{ "cosmicPearl", "우주 진주", "pearl", rgb(170, 110, 255) },
	{ "comet", "혜성 조각", "comet", rgb(120, 200, 255) },
	{ "blackHole", "블랙홀 구슬", "orb", rgb(60, 20, 90) },
	{ "nebulaFly", "성운 플라이", "fly", rgb(200, 100, 255) },
	{ "runeStone", "고대 룬석", "rune", rgb(255, 210, 90) },
	{ "timeRune", "시간의 룬", "rune", rgb(120, 230, 255) },
	{ "angelFeather", "천사의 깃털", "feather", rgb(255, 250, 235) },
	{ "sunCore", "태양 코어", "flame", rgb(255, 220, 80) },
	{ "auroraCrystal", "오로라 결정", "crystal", rgb(150, 255, 200), true },
	{ "galaxyPearl", "은하수 진주", "galaxy", rgb(120, 80, 255) },
	{ "rainbowStar", "무지개 별", "star", rgb(255, 150, 220), true },
	{ "worldFruit", "세계수 열매", "orb", rgb(120, 255, 120) },
	{ "godTear", "신의 눈물", "crystal", rgb(210, 245, 255) },
	{ "infinity", "무한의 미끼", "galaxy", rgb(255, 255, 255), true },
}

-- 값: 1.88배씩 (마지막 미끼는 약 600조), 행운: 1.08배씩 (마지막 약 x37)
local function nicePrice(x: number): number
	if x < 1000 then
		return math.floor(x / 10 + 0.5) * 10
	end
	local mag = 10 ^ (math.floor(math.log10(x)) - 1)
	return math.floor(x / mag + 0.5) * mag
end

-- Tier: 상점에 표시되는 등급 색 (Rarities 순서, 4개마다 한 등급)
Baits.List = {}
for i, d in DEFS do
	table.insert(Baits.List, {
		Id = d[1],
		Name = d[2],
		Style = d[3],
		Color = d[4],
		Rainbow = d[5] == true,
		Tier = math.clamp(math.ceil(i / 4), 1, 12),
		Price = if i == 1 then 0 else nicePrice(150 * 1.88 ^ (i - 2)),
		Luck = math.floor(1.08 ^ (i - 1) * 10 + 0.5) / 10,
		Size = 1 + (i - 1) * 0.014,
		Neon = i >= 9,
	})
end

Baits.ById = {}
for index, bait in Baits.List do
	bait.Index = index
	Baits.ById[bait.Id] = bait
end

Baits.Default = "worm"

function Baits.Get(id: string)
	return Baits.ById[id]
end

-- 이 미끼를 가지고 있는지 (한 번 사면 영구)
function Baits.Owns(data, id: string): boolean
	local bait = Baits.ById[id]
	return bait ~= nil and (bait.Price == 0 or data.Baits[id] ~= nil)
end

return Baits
