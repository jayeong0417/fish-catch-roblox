--!nocheck
-- 줄 당기기 미니게임 설정.
-- 화면 오른쪽 세로 게이지에서 물고기 아이콘이 위아래로 움직인다.
-- 누르고 있으면 초록 칸이 올라가고, 떼면 내려간다. 물고기가 초록 칸 안에 있으면 '낚기 게이지' 가 차고,
-- 밖에 있으면 줄어든다. 다 차면 낚기 성공, 0이 되면 물고기가 도망간다.
-- 좋은 등급일수록 초록 칸이 작고, 물고기가 빠르고, 게이지가 빨리 줄어든다.
local Fishing = {}

Fishing.StartProgress = 0.3
Fishing.Gain = 0.3 -- 초록 칸 안에 있을 때 1초에 차는 양
Fishing.ClientTimeLimit = 40 -- 이 시간 안에 못 낚으면 줄이 끊어진다
Fishing.ServerTimeout = 50
-- 서버 확인용: 가장 빨라도 (1 - 시작) / Gain 초가 걸린다
Fishing.MinSeconds = 2

function Fishing.Params(fish)
	local r = fish.Rarity - 1
	local b = fish.Biome - 1
	return {
		ZoneSize = math.max(0.12, 0.34 - r * 0.02), -- 초록 칸 크기 (게이지 비율)
		FishSpeed = 0.3 + r * 0.06 + b * 0.015, -- 물고기가 움직이는 빠르기
		Erratic = math.max(0.35, 1.5 - r * 0.1), -- 방향을 바꾸는 간격 (초)
		Gain = Fishing.Gain,
		Drain = 0.14 + r * 0.018, -- 밖에 있을 때 1초에 줄어드는 양
	}
end

-- 미끼가 깊이 d 까지 내려가는 시간
function Fishing.SinkTime(depth: number): number
	return 0.8 + depth / 75
end

Fishing.FlightTime = 0.55 -- 손에서 물까지 날아가는 시간

return Fishing
