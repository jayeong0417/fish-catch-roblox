--!nocheck
-- 돈으로 사는 것들: 미끼, 수족관 칸 확장 (운동기구 업그레이드는 GymService)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Baits = require(Shared.Baits)
local Tanks = require(Shared.Tanks)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)

local ShopService = {}
local S

local function spend(player, data, cost): boolean
	if data.Cash < cost then
		S.DataService.Notify(player, "돈이 부족해요! (" .. Format.Number(cost - data.Cash) .. " 더 필요)", "error")
		return false
	end
	data.Cash -= cost
	return true
end

function ShopService.Init(services)
	S = services
end

function ShopService.Start()
	Remotes.Get("BuyBait").OnServerEvent:Connect(function(player, baitId)
		local data = S.DataService.Get(player)
		local bait = typeof(baitId) == "string" and Baits.Get(baitId)
		if not data or not bait or not S.PlayerState.Cooldown(player, "Shop", 0.15) then
			return
		end
		if Baits.Owns(data, bait.Id) then
			S.DataService.Notify(player, "이미 가지고 있어요! 무한으로 쓸 수 있어요.", "info")
			return
		end
		if not spend(player, data, bait.Price) then
			return
		end
		data.Baits[bait.Id] = true
		data.EquippedBait = bait.Id -- 산 미끼는 바로 장착
		S.DataService.Notify(player, bait.Name .. " 구매! 이제 무한으로 던질 수 있어요!", "success")
		S.DataService.Dirty(player)
	end)

	Remotes.Get("EquipBait").OnServerEvent:Connect(function(player, baitId)
		local data = S.DataService.Get(player)
		local bait = typeof(baitId) == "string" and Baits.Get(baitId)
		if not data or not bait then
			return
		end
		if not Baits.Owns(data, bait.Id) then
			S.DataService.Notify(player, "먼저 상점에서 사야 해요!", "error")
			return
		end
		data.EquippedBait = bait.Id
		S.DataService.Dirty(player)
	end)

	Remotes.Get("UpgradeTank").OnServerEvent:Connect(function(player)
		local data = S.DataService.Get(player)
		if not data or not S.PlayerState.Cooldown(player, "Shop", 0.15) then
			return
		end
		if data.TankUpgrades >= Tanks.MaxMoneyUpgrades or S.PlayerState.Slots(player, data) >= Tanks.MaxSlots then
			S.DataService.Notify(player, "돈으로는 더 늘릴 수 없어요! (로벅스 상점을 확인해 보세요)", "info")
			return
		end
		if spend(player, data, Tanks.UpgradeCost(data.TankUpgrades)) then
			data.TankUpgrades += 1
			S.DataService.Notify(player, "🐠 수족관 칸이 늘었어요!", "success")
			S.DataService.Dirty(player)
		end
	end)
end

return ShopService
