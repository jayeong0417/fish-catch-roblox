--!nocheck
-- 테스트 모드: 테스트하는 사람은 힘과 돈을 계속 최대로 유지하고, 도감도 전부 채워진 상태로 시작한다.
-- 게임을 정식으로 열 때는 Enabled = false 로 바꾸세요.
local TestMode = {}

TestMode.Enabled = true
TestMode.InStudio = true -- Roblox Studio 에서 플레이하면 모두 최대
TestMode.IncludeOwner = true -- 게임 만든 사람(개인 계정 소유 게임) 도 최대
TestMode.UserIds = {
	-- 여기에 테스트할 계정의 UserId 를 더 넣을 수 있어요. 예) 12345678,
}

TestMode.Cash = 1e15 -- 이만큼 아래로 내려가면 다시 채움
TestMode.Strength = 152100 -- 최대 깊이(795m)에 필요한 힘

return TestMode
