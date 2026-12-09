--!nocheck
-- 맵 좌표 (서버 MapService 와 클라이언트가 같이 쓴다)
--   공기방울 기지: 가운데 (0, 0, 0), 반지름 DomeRadius. 바닥 윗면 y = 0
--   낚시 구멍: HoleCenter 를 가운데로 한 변 HoleHalf*2 정사각형. 아래로 깊이 = -y
--   던지는 곳: 구멍 둘레 노란 바닥 (구멍 가운데에서 가로/세로 ZoneHalf 안)
--   수족관 5개: z = TankZ 줄, 앞에 개인 운동기구
local Layout = {}

Layout.DomeRadius = 125
Layout.WalkRadius = 114 -- 투명 벽 (기지 밖으로 못 나감)
Layout.HoleCenter = Vector3.new(0, 0, 20)
Layout.HoleHalf = 10
Layout.ZoneHalf = 28
Layout.ShaftWall = 4 -- 구멍 벽 두께
Layout.Spawn = Vector3.new(0, 0, 82)
Layout.Shop = Vector3.new(-13, 0, -12) -- 미끼 상점: 수족관 줄 바로 앞
Layout.SellShop = Vector3.new(13, 0, -12) -- 물고기 판매 상점: 미끼 상점 옆
Layout.SellDistance = 20 -- 판매 상점에서 이만큼 안에 있어야 팔 수 있다

Layout.TankCount = 5
Layout.TankSize = 24
Layout.TankZ = -55
Layout.TankSpacing = 34
Layout.TankHeight = 8

function Layout.InThrowZone(position: Vector3): boolean
	local d = position - Layout.HoleCenter
	return math.abs(d.X) <= Layout.ZoneHalf and math.abs(d.Z) <= Layout.ZoneHalf and position.Y > -3 and position.Y < 25
end

-- 미끼가 떨어질 자리 (던진 사람 쪽 구멍 안)
function Layout.BaitColumn(throwerPosition: Vector3): Vector3
	local rel = throwerPosition - Layout.HoleCenter
	local limit = Layout.HoleHalf - 4
	return Vector3.new(
		Layout.HoleCenter.X + math.clamp(rel.X * 0.4, -limit, limit),
		0,
		Layout.HoleCenter.Z + math.clamp(rel.Z * 0.4, -limit, limit)
	)
end

return Layout
