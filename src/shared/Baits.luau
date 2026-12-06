--!nocheck
-- 미끼 목록. 비싼 미끼일수록 행운(Luck)이 높아 좋은 등급이 나올 확률이 올라간다.
-- 한 번 사면 영원히 무한으로 쓸 수 있다. 지렁이는 처음부터 가지고 있다.
local Baits = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Tier: 상점에 표시되는 등급 색 (Rarities 순서)
Baits.List = {
	{ Id = "worm", Name = "지렁이", Tier = 1, Price = 0, Luck = 1, Color = rgb(225, 120, 130), Shape = "Cylinder", Size = 1, Neon = false },
	{ Id = "shrimp", Name = "새우", Tier = 2, Price = 500, Luck = 1.5, Color = rgb(255, 150, 100), Shape = "Block", Size = 1.1, Neon = false },
	{ Id = "squid", Name = "오징어 조각", Tier = 3, Price = 5000, Luck = 2.2, Color = rgb(245, 235, 225), Shape = "Block", Size = 1.2, Neon = false },
	{ Id = "spoon", Name = "반짝이 스푼", Tier = 4, Price = 40000, Luck = 3.2, Color = rgb(200, 210, 220), Shape = "Ball", Size = 1.2, Neon = true },
	{ Id = "goldWorm", Name = "황금 지렁이", Tier = 5, Price = 300000, Luck = 4.5, Color = rgb(255, 210, 40), Shape = "Cylinder", Size = 1.3, Neon = true },
	{ Id = "rainbowShrimp", Name = "무지개 새우", Tier = 6, Price = 3000000, Luck = 6.5, Color = rgb(255, 120, 230), Shape = "Block", Size = 1.4, Neon = true },
	{ Id = "starLure", Name = "별빛 루어", Tier = 7, Price = 30000000, Luck = 9, Color = rgb(90, 255, 230), Shape = "Ball", Size = 1.5, Neon = true },
	{ Id = "cosmicPearl", Name = "우주 진주", Tier = 8, Price = 400000000, Luck = 13, Color = rgb(170, 110, 255), Shape = "Ball", Size = 1.6, Neon = true },
}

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
