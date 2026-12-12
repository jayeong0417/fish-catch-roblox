--!nocheck
-- 서버와 클라이언트가 주고받는 모든 RemoteEvent 목록.
-- 서버에서 처음 require 하면 ReplicatedStorage.Remotes 폴더에 만들어지고,
-- 클라이언트는 만들어질 때까지 기다린다.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTS = {
	"RequestData", -- C->S 처음 데이터 요청
	"DataUpdate", -- S->C 내 데이터 스냅샷
	"Notify", -- S->C 알림 메시지
	"Throw", -- C->S 미끼 던지기 (파워 0~1)
	"BaitFx", -- S->All 미끼 날아가고 가라앉는 연출
	"Bite", -- S->All 물고기가 물었다 (던진 사람은 미니게임 시작)
	"ReelResult", -- C->S 미니게임 결과
	"FishResult", -- S->All 낚기 성공/실패 연출
	"StopTrain", -- C->S 점프해서 운동 멈추기
	"BuyBait", -- C->S 미끼 구매
	"EquipBait", -- C->S 미끼 장착
	"UpgradeGym", -- C->S 운동기구 업그레이드
	"GymUpgraded", -- S->All 운동기구 업그레이드 연출 (누가, 몇 단계, 어디)
	"UpgradeTank", -- C->S 수족관 칸 확장 (돈)
	"TakeOut", -- C->S 가방에서 물고기 꺼내기
	"CancelHold", -- C->S 꺼낸 물고기 다시 넣기
	"RemoveFromTank", -- C->S 수족관에서 빼기
	"EquipBest", -- C->S 최고 펫 장착
	"Release", -- C->S 물고기 놓아주기
	"SellFish", -- C->S 판매 상점에서 물고기 팔기 (uid 목록)
	"SetStrength", -- C->S 힘 조절 (0 ~ 1)
	"Teleport", -- C->S 화면 위 이동 버튼 ("Shop" / "Throw" / "Home")
	"BuyProduct", -- C->S 로벅스 상품 구매
}

local Remotes = {}
local folder

if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in EVENTS do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.Get(name: string): RemoteEvent
	return folder:WaitForChild(name)
end

return Remotes
