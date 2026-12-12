--!nocheck
-- 타이밍 클릭 미니게임 설정.
-- 물고기가 미끼에 다가오는 동안 가로 막대 위를 하얀 바늘이 왔다 갔다 한다.
-- 바늘이 초록 칸 안에 있을 때 클릭하면 성공. 3번 다 성공하면 낚기, 한 번이라도 놓치면 물고기가 도망간다.
-- 좋은 등급일수록 초록 칸이 작고 바늘이 빠르다.
local Fishing = {}

Fishing.Hits = 3 -- 맞혀야 하는 횟수
Fishing.ClientTimeLimit = 25
Fishing.ServerTimeout = 40
-- 서버 확인용: 3번을 맞히려면 아무리 빨라도 이만큼은 걸린다
Fishing.MinSeconds = 1.0

function Fishing.Params(fish)
	local r = fish.Rarity - 1
	local b = fish.Biome - 1
	return {
		ZoneSize = math.max(0.07, 0.26 - r * 0.017), -- 초록 칸 크기 (막대 비율)
		Speed = 0.7 + r * 0.15 + b * 0.04, -- 바늘이 1초에 움직이는 양 (막대 비율)
	}
end

-- 미끼가 깊이 d 까지 내려가는 시간 (내려가는 모습을 보여주니 너무 짧지 않게)
function Fishing.SinkTime(depth: number): number
	return 1.2 + depth / 110
end

-- 파워 게이지: 20칸. 맨 끝 칸(20) = 내 힘의 최대 거리, 한 칸 내려갈 때마다 1m 씩만 짧아진다
-- (거리는 힘이 정하고, 게이지는 미세 조절)
Fishing.GaugeSteps = 20
Fishing.StepMeters = 1

-- power = 칸 / 20 (0.05 ~ 1)
function Fishing.DepthFor(maxDepth: number, power: number): number
	local step = math.clamp(math.round(power * Fishing.GaugeSteps), 1, Fishing.GaugeSteps)
	return maxDepth - (Fishing.GaugeSteps - step) * Fishing.StepMeters
end

Fishing.FlightTime = 0.55 -- 손에서 물까지 날아가는 시간

-- 낚기 성공 연출 시간 (물고기가 올라오는 시간)
function Fishing.RiseTime(depth: number): number
	return math.clamp(depth / 120, 0.8, 3)
end

Fishing.Reveal = {
	Fade = 0.3, -- 암전 후 3인칭으로 바뀌는 시간
	Jump = 0.7, -- 물 밖으로 튀어나오기
	Show = 1.6, -- 이름/등급/돈 보여주기
	Fly = 0.7, -- 플레이어에게 쏙
}

-- 성공 연출 전체 시간 (서버는 이 시간 뒤에 플레이어를 수족관 앞으로 보낸다)
function Fishing.RevealTime(depth: number): number
	local r = Fishing.Reveal
	return r.Fade + Fishing.RiseTime(depth) + r.Jump + r.Show + r.Fly
end

return Fishing
