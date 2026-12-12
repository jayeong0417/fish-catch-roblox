--!nocheck
-- 리듬 노트 미니게임 설정.
-- 화면에 동그란 노트가 차례로 생기고, 노트 안쪽에서 작은 원(선)이 점점 커진다.
-- 작은 원이 노트 테두리와 겹칠 때 노트를 클릭(터치 / 스페이스 / F)하면 성공.
-- 등급이 낮으면 노트가 몇 개 없고, 높을수록 노트가 많고 빠르고 판정이 빡빡하다.
-- 허용된 실수(Misses)보다 많이 놓치면 물고기가 도망간다.
local Fishing = {}

Fishing.ClientTimeLimit = 40
Fishing.ServerTimeout = 50
-- 서버 확인용: 노트를 다 치려면 아무리 빨라도 이만큼은 걸린다
Fishing.MinSeconds = 1.0

function Fishing.Params(fish)
	local r = fish.Rarity - 1
	local b = fish.Biome - 1
	return {
		Notes = 3 + math.floor(r * 0.75 + b * 0.15), -- 일반 3개 ~ 무한 12개 정도
		GrowTime = math.max(0.7, 1.3 - r * 0.045 - b * 0.01), -- 작은 원이 노트 크기가 되기까지 (초)
		Interval = math.max(0.36, 0.78 - r * 0.032), -- 노트 사이 간격 (초)
		Window = math.max(0.1, 0.22 - r * 0.009), -- 판정 허용 (초, 앞뒤)
		Misses = if r >= 6 then 2 else 1, -- 놓쳐도 되는 노트 수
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
