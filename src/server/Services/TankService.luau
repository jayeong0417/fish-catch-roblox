--!nocheck
-- 가방(인벤토리)과 수족관(펫).
-- 가방에서 물고기를 꺼내 들고 -> 내 수족관을 클릭하면 수족관에 들어간다.
-- 수족관에 있는 물고기는 1초마다 자기 수입만큼 돈을 번다.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Tanks = require(Shared.Tanks)
local Remotes = require(Shared.Remotes)
local FishModel = require(Shared.FishModel)
local Format = require(Shared.Format)
local Layout = require(Shared.Layout)

local TankService = {}
local S

local function inTank(data, uid): boolean
	return table.find(data.Tank, uid) ~= nil
end

local function fishCount(data): number
	local n = 0
	for _ in data.Fish do
		n += 1
	end
	return n
end
TankService.FishCount = fishCount

local function clearHeld(player)
	local character = player.Character
	local held = character and character:FindFirstChild("HeldFish")
	if held then
		held:Destroy()
	end
	S.PlayerState.Get(player).Holding = nil
end

-- 모델을 가장 긴 변이 maxSize 가 되도록 줄이기
local function fitModel(model, maxSize: number)
	local _, size = model:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z)
	if longest > maxSize then
		model:ScaleTo(maxSize / longest)
	end
end

local function showHeld(player, fish)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local model = FishModel.Build(fish, false)
	model.Name = "HeldFish"
	fitModel(model, 3.5)
	model:PivotTo(hrp.CFrame * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, math.rad(90), 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hrp
			weld.Part1 = d
			weld.Parent = d
		end
	end
	model.Parent = character
end

-- 물고기 하나를 가방에 추가 (낚았을 때). 가방이 꽉 차면 false
function TankService.AddFish(player: Player, fishId: string): boolean
	local data = S.DataService.Get(player)
	if not data or not TankService.CanAdd(player) then
		return false
	end
	local fish = Biomes.GetFish(fishId)
	local uid = S.DataService.NewUid(data)
	data.Fish[uid] = fishId
	data.Index[if fish and fish.BaseId then fish.BaseId else fishId] = true -- 도감은 특성 없이
	data.TotalCaught += 1
	if fish and fish.Rarity > data.BestRarity then
		data.BestRarity = fish.Rarity
	end
	S.DataService.Dirty(player)
	return true
end

function TankService.CanAdd(player: Player): boolean
	local data = S.DataService.Get(player)
	return data ~= nil and fishCount(data) - #data.Tank < Tanks.InventoryLimit
end

-- 수족관 안 물고기 모델 다시 그리기
function TankService.Render(player: Player)
	local data = S.DataService.Get(player)
	local plot = S.MapService.GetPlot(player)
	if not data or not plot then
		return
	end
	-- 칸 수가 줄었으면 넘치는 물고기는 가방으로
	local slots = S.PlayerState.Slots(player, data)
	while #data.Tank > slots do
		table.remove(data.Tank)
	end
	plot.FishFolder:ClearAllChildren()
	local cols, rows = 5, 3
	local inner = plot.Size - 4
	local spacingX = inner / cols
	local spacingZ = inner / rows
	for i, uid in data.Tank do
		local fish = Biomes.GetFish(data.Fish[uid])
		if fish then
			local index = i - 1
			local layer = index // (cols * rows)
			local rest = index % (cols * rows)
			local row = rest // cols
			local col = rest % cols
			local x = plot.Center.X - inner / 2 + spacingX * (col + 0.5)
			local z = plot.Center.Z - inner / 2 + spacingZ * (row + 0.5)
			local y = plot.Center.Y + 2.2 + layer * 3.2 + (col % 2) * 0.6
			local model = FishModel.Build(fish, true)
			fitModel(model, 3.2 + fish.Rarity * 0.2) -- 좋은 등급은 날개/고리까지 들어가게 조금 더 크게
			-- 옆으로 헤엄치는 방향 (줄마다 반대로)
			local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(if row % 2 == 0 then 90 else -90), 0)
			model:PivotTo(cf)
			model:SetAttribute("BaseCF", cf)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanQuery = false
				end
			end
			local label = model.PrimaryPart:FindFirstChild("Label")
			if label then
				label.Rarity.Text = Rarities.List[fish.Rarity].Name .. "  💰" .. Format.Number(fish.Income) .. "/초"
				label.MaxDistance = 45
				label.StudsOffset = Vector3.new(0, 2, 0)
				label.Size = UDim2.fromOffset(120, 34)
			end
			CollectionService:AddTag(model, "TankFish")
			model.Parent = plot.FishFolder
		end
	end
	S.DataService.Dirty(player)
end

local function placeHeld(player, plot)
	local state = S.PlayerState.Get(player)
	local data = S.DataService.Get(player)
	if not data or not state.Holding then
		return
	end
	if plot.Owner ~= player then
		S.DataService.Notify(player, "여기는 내 수족관이 아니에요!", "error")
		return
	end
	local uid = state.Holding
	if not data.Fish[uid] or inTank(data, uid) then
		clearHeld(player)
		return
	end
	if #data.Tank >= S.PlayerState.Slots(player, data) then
		S.DataService.Notify(player, "수족관이 꽉 찼어요! 상점에서 칸을 늘리거나 다른 물고기를 빼주세요.", "error")
		return
	end
	table.insert(data.Tank, uid)
	clearHeld(player)
	local fish = Biomes.GetFish(data.Fish[uid])
	S.DataService.Notify(player, "🐟 " .. fish.Name .. "  💵+" .. Format.Number(fish.Income) .. "/초", "success")
	TankService.Render(player)
end

function TankService.Init(services)
	S = services
end

function TankService.Start()
	S.MapService.OnPlotClicked(placeHeld)

	Remotes.Get("TakeOut").OnServerEvent:Connect(function(player, uid)
		local data = S.DataService.Get(player)
		if not data or typeof(uid) ~= "string" or not data.Fish[uid] or inTank(data, uid) then
			return
		end
		local state = S.PlayerState.Get(player)
		if state.Training then
			S.DataService.Notify(player, "운동을 먼저 멈춰주세요!", "error")
			return
		end
		clearHeld(player)
		state.Holding = uid
		showHeld(player, Biomes.GetFish(data.Fish[uid]))
		S.DataService.Dirty(player)
	end)

	Remotes.Get("CancelHold").OnServerEvent:Connect(function(player)
		clearHeld(player)
		S.DataService.Dirty(player)
	end)

	Remotes.Get("RemoveFromTank").OnServerEvent:Connect(function(player, uid)
		local data = S.DataService.Get(player)
		local index = data and table.find(data.Tank, uid)
		if not index then
			return
		end
		table.remove(data.Tank, index)
		TankService.Render(player)
	end)

	Remotes.Get("EquipBest").OnServerEvent:Connect(function(player)
		local data = S.DataService.Get(player)
		if not data or not S.PlayerState.Cooldown(player, "EquipBest", 1) then
			return
		end
		local uids = {}
		for uid, fishId in data.Fish do
			if Biomes.GetFish(fishId) then
				table.insert(uids, uid)
			end
		end
		table.sort(uids, function(a, b)
			local ia = Biomes.GetFish(data.Fish[a]).Income
			local ib = Biomes.GetFish(data.Fish[b]).Income
			if ia == ib then
				return a < b
			end
			return ia > ib
		end)
		local slots = S.PlayerState.Slots(player, data)
		data.Tank = {}
		for i = 1, math.min(slots, #uids) do
			data.Tank[i] = uids[i]
		end
		clearHeld(player)
		S.DataService.Notify(player, "⭐ 가장 돈을 많이 버는 물고기들로 수족관을 채웠어요!", "success")
		TankService.Render(player)
	end)

	Remotes.Get("Release").OnServerEvent:Connect(function(player, uid)
		local data = S.DataService.Get(player)
		if not data or typeof(uid) ~= "string" or not data.Fish[uid] or inTank(data, uid) then
			return
		end
		if S.PlayerState.Get(player).Holding == uid then
			clearHeld(player)
		end
		data.Fish[uid] = nil
		S.DataService.Dirty(player)
	end)

	-- 판매 상점: 가방에 있는 물고기(수족관에 넣은 것 제외)를 판다
	Remotes.Get("SellFish").OnServerEvent:Connect(function(player, uids)
		local data = S.DataService.Get(player)
		if not data or typeof(uids) ~= "table" or not S.PlayerState.Cooldown(player, "Sell", 0.2) then
			return
		end
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp or (hrp.Position - Layout.SellShop).Magnitude > Layout.SellDistance + 6 then
			S.DataService.Notify(player, "판매 상점 앞에서만 팔 수 있어요!", "error")
			return
		end
		local holding = S.PlayerState.Get(player).Holding
		local total, count = 0, 0
		for i, uid in uids do
			if i > Tanks.InventoryLimit then
				break
			end
			local fish = typeof(uid) == "string" and data.Fish[uid] and Biomes.GetFish(data.Fish[uid])
			if fish and not inTank(data, uid) then
				if holding == uid then
					clearHeld(player)
				end
				data.Fish[uid] = nil
				total += Tanks.SellPrice(fish)
				count += 1
			end
		end
		if count > 0 then
			data.Cash += total
			S.DataService.Notify(player, string.format("💰 +%s", Format.Number(total)), "success")
			S.DataService.Dirty(player)
		end
	end)

	-- 1초마다 수족관 수입
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local data = S.DataService.Get(player)
			if data and #data.Tank > 0 then
				data.Cash += S.PlayerState.IncomePerSecond(player, data)
				S.DataService.Dirty(player)
			end
		end
	end
end

return TankService
