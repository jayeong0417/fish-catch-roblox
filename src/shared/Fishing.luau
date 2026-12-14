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
		Notes = 3 + math.floor(r * 0.75 + b * 0.075), -- 일반 3개 ~ 무한 12개 정도
		GrowTime = math.max(0.7, 1.3 - r * 0.045 - b * 0.005), -- 작은 원이 노트 크기가 되기까지 (초)
		Interval = math.max(0.36, 0.78 - r * 0.032), -- 노트 사이 간격 (초)
		Window = math.max(0.1, 0.22 - r * 0.009), -- 판정 허용 (초, 앞뒤)
		Misses = if r >= 6 then 2 else 1, -- 놓쳐도 되는 노트 수
	}
end

-- 미끼가 깊이 d 까지 내려가는 시간 (내려가는 모습을 보여주니 너무 짧지 않게)
function Fishing.SinkTime(depth: number): number
	return 1.2 + depth / 160
end

-- 파워 게이지: 칸 없이 이어진 바. 끝(파워 1) = 내 힘의 최대 거리, 처음(파워 0) = 그보다 19m 짧게.
-- (거리는 힘이 정하고, 게이지는 미세 조절). GaugeSteps 는 특성 확률 계산용 (파워를 20단계로 나눔)
Fishing.GaugeSteps = 20
Fishing.GaugeMeters = 19

-- power 0 ~ 1 (이어짐)
function Fishing.DepthFor(maxDepth: number, power: number): number
	return maxDepth - (1 - math.clamp(power, 0, 1)) * Fishing.GaugeMeters
end

Fishing.FlightTime = 1.3 -- 손에서 물까지 날아가는 시간 (멋진 비행 연출을 보여줄 만큼)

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
