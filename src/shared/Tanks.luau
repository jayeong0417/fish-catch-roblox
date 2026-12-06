--!nocheck
-- 수족관 칸 수 설정
local Tanks = {}

Tanks.BaseSlots = 3 -- 처음 칸 수
Tanks.MaxMoneyUpgrades = 12 -- 돈으로 늘릴 수 있는 횟수
Tanks.MaxSlots = 30 -- 로벅스 포함 최대 칸 수
Tanks.VipPassSlots = 5 -- VIP 수족관 게임패스 추가 칸
Tanks.InventoryLimit = 150 -- 가방에 넣을 수 있는 최대 물고기 수

function Tanks.UpgradeCost(upgradesBought: number): number
	return math.floor(250 * 2.6 ^ upgradesBought)
end

return Tanks
