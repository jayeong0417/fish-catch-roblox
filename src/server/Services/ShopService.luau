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

-- 수족관 칸 1칸 늘리기 (돈)
function ShopService.UpgradeTank(player: Player)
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
		S.DataService.Notify(player, "🐠 +1칸", "success")
		S.DataService.Dirty(player)
	end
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

	Remotes.Get("UpgradeTank").OnServerEvent:Connect(ShopService.UpgradeTank)

	-- 수족관 앞 나무 버튼: 주인만 누를 수 있다
	S.MapService.OnTankUpgradePressed(function(player, plot)
		if plot.Owner ~= player then
			S.DataService.Notify(player, "여기는 내 수족관이 아니에요!", "error")
			return
		end
		ShopService.UpgradeTank(player)
	end)

	-- 나무 팻말 글씨 (칸 수와 가격) 를 1초마다 맞춰준다 (돈이 충분하면 초록 버튼)
	local shown = {}
	while true do
		for _, plot in S.MapService.GetPlots() do
			local owner = plot.Owner
			local data = owner and S.DataService.Get(owner)
			if data then
				local slots = S.PlayerState.Slots(owner, data)
				local text, color
				if data.TankUpgrades >= Tanks.MaxMoneyUpgrades or slots >= Tanks.MaxSlots then
					text = string.format("🐠 %d칸\nMAX", slots)
					color = Color3.fromRGB(255, 200, 60)
				else
					local cost = Tanks.UpgradeCost(data.TankUpgrades)
					text = string.format("🐠 %d → %d칸\n💵 %s", slots, slots + 1, Format.Number(cost))
					color = if data.Cash >= cost then Color3.fromRGB(75, 190, 90) else Color3.fromRGB(200, 80, 70)
				end
				local key = text .. tostring(color)
				if shown[plot] ~= key then
					shown[plot] = key
					S.MapService.SetUpgradeBoard(plot, text, color)
				end
			elseif shown[plot] ~= "" then
				shown[plot] = ""
				S.MapService.SetUpgradeBoard(plot, "", nil)
			end
		end
		task.wait(1)
	end
end

return ShopService
