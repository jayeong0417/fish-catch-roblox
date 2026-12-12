--!nocheck
-- 미끼 던지기 -> 구멍 아래로 가라앉기 -> 물고기가 다가오면 타이밍 클릭 미니게임 -> 성공하면 물고기 획득.
-- 미니게임은 클라이언트에서 하고, 서버는 시간/순서가 맞는지만 확인한다.
-- 성공하면 연출(물고기가 올라와 이름/등급/돈 보여주기)이 끝날 때까지 멈춰 있다가 내 수족관 앞으로 이동한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Baits = require(Shared.Baits)
local Gym = require(Shared.Gym)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)
local Layout = require(Shared.Layout)
local Fishing = require(Shared.Fishing)
local Mutations = require(Shared.Mutations)

local FishingService = {}
local S

FishingService.AnnounceRarity = 7 -- 이 등급 이상을 낚으면 모두에게 알림

local rng = Random.new()
local nextToken = 0

local function teleportToTank(player: Player)
	S.MapService.TeleportHome(player)
end

-- 성공 연출이 끝남 -> 다시 움직일 수 있게
local function endReveal(player: Player, token, teleport: boolean)
	local state = S.PlayerState.Get(player)
	local f = state.Fishing
	if not f or f.Token ~= token then
		return
	end
	state.Fishing = nil
	if teleport and player.Parent then
		teleportToTank(player)
	end
	S.PlayerState.UpdateWalkSpeed(player)
	S.DataService.Dirty(player)
end

local function finish(player: Player, success: boolean, reason: string?)
	local state = S.PlayerState.Get(player)
	local f = state.Fishing
	if not f or f.Phase == "reveal" then
		return
	end
	local fish = f.Fish
	if success and not S.TankService.AddFish(player, fish.Id) then
		success = false
		reason = "full"
	end
	if success and player.Parent then
		-- 연출 동안은 계속 멈춰 있다
		f.Phase = "reveal"
		local token = f.Token
		task.delay(Fishing.RevealTime(f.Depth) + 0.3, function() -- 클라이언트 연출이 조금 늦게 시작하니 여유
			endReveal(player, token, true)
		end)
	else
		state.Fishing = nil
	end
	S.PlayerState.UpdateWalkSpeed(player)
	S.DataService.Dirty(player)

	Remotes.Get("FishResult"):FireAllClients({
		Thrower = player,
		Token = f.Token,
		FishId = fish.Id,
		Success = success,
		Reason = reason,
		BaitPos = f.BaitPos,
	})

	if not player.Parent then
		return
	end
	local rarity = Rarities.List[fish.Rarity]
	if success then
		local mutation = fish.Mutation and Mutations.ById[fish.Mutation]
		if fish.Rarity >= FishingService.AnnounceRarity or (mutation and mutation.Weight <= 6) or fish.Size == "Cosmic" then
			S.DataService.NotifyAll(string.format("✨ %s님이 %s 등급 [%s]을(를) 낚았어요! (%s)", player.DisplayName, rarity.Name, fish.Name, f.Biome.Name), "rare")
		end
	elseif reason == "full" then
		S.DataService.Notify(player, "가방이 꽉 차서 물고기를 놓아줬어요! 수족관에 넣거나 놓아주세요.", "error")
	end
end

FishingService.Cancel = function(player)
	finish(player, false, "cancel")
end

local function onThrow(player: Player, power)
	local data = S.DataService.Get(player)
	local state = S.PlayerState.Get(player)
	if not data or typeof(power) ~= "number" or power ~= power then
		return
	end
	if not S.PlayerState.Cooldown(player, "Throw", 1) then
		return
	end
	if state.Fishing then
		return
	end
	if state.Training then
		S.DataService.Notify(player, "운동을 먼저 멈춰주세요!", "error")
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not Layout.InThrowZone(hrp.Position) then
		S.DataService.Notify(player, "구멍 둘레 노란 바닥에서만 던질 수 있어요!", "error")
		return
	end
	if not S.TankService.CanAdd(player) then
		S.DataService.Notify(player, "가방이 꽉 찼어요! 물고기를 수족관에 넣거나 놓아주세요.", "error")
		return
	end

	local bait = Baits.Get(data.EquippedBait) or Baits.Get(Baits.Default)
	if not Baits.Owns(data, bait.Id) then
		data.EquippedBait = Baits.Default
		bait = Baits.Get(Baits.Default)
	end

	power = math.clamp(power, 0.02, 1)
	local depth = math.clamp(Fishing.DepthFor(Gym.MaxDepth(Gym.UsedStrength(data)), power), 6, Biomes.MaxDepth - 5) -- 힘 조절 + 게이지 (최대 19m 짧게)
	local biome = Biomes.ForDepth(depth)
	local fish = Biomes.Roll(biome, S.PlayerState.Luck(player, data), rng)
	-- 특성: 파워 게이지 칸이 높을수록 잘 붙는다
	local step = math.clamp(math.round(power * Fishing.GaugeSteps), 1, Fishing.GaugeSteps)
	local mutation = Mutations.Roll(step, Fishing.GaugeSteps, rng)
	local sizeMutation = Mutations.RollSize(step, Fishing.GaugeSteps, rng)
	if mutation or sizeMutation then
		fish = Biomes.GetFish(Biomes.MutatedId(fish.Id, mutation, sizeMutation)) or fish
	end
	local column = Layout.BaitColumn(hrp.Position)
	local surface = column + Vector3.new(0, -1.5, 0)
	local baitPos = column + Vector3.new(0, -depth, 0)

	-- 구멍 쪽을 바라보게
	local hc = Layout.HoleCenter
	local look = Vector3.new(hc.X, hrp.Position.Y, hc.Z)
	if (look - hrp.Position).Magnitude > 0.5 then
		character:PivotTo(CFrame.lookAt(hrp.Position, look))
	end

	nextToken += 1
	local token = nextToken
	state.Fishing = {
		Token = token,
		Fish = fish,
		Biome = biome,
		Depth = depth,
		BaitPos = baitPos,
		Phase = "sinking",
	}
	S.PlayerState.UpdateWalkSpeed(player)
	S.DataService.Dirty(player)

	local sinkTime = Fishing.SinkTime(depth)
	Remotes.Get("BaitFx"):FireAllClients({
		Thrower = player,
		Token = token,
		BaitId = bait.Id,
		Start = hrp.Position + Vector3.new(0, 2, 0),
		Surface = surface,
		Bottom = baitPos,
		FlightTime = Fishing.FlightTime,
		SinkTime = sinkTime,
		Depth = depth,
		BiomeName = biome.Name,
	})

	local waitTime = 0.2 + Fishing.FlightTime + sinkTime + rng:NextNumber(1.3, 2.6)
	task.delay(waitTime, function()
		local f = state.Fishing
		if not player.Parent or not f or f.Token ~= token then
			return
		end
		f.Phase = "biting"
		f.BiteTime = os.clock()
		Remotes.Get("Bite"):FireAllClients({
			Thrower = player,
			Token = token,
			FishId = fish.Id,
			BaitPos = baitPos,
		})
		task.delay(Fishing.ServerTimeout, function()
			local current = state.Fishing
			if current and current.Token == token and current.Phase == "biting" then
				finish(player, false, "timeout")
			end
		end)
	end)
end

local function onReel(player: Player, token, success)
	local state = S.PlayerState.Get(player)
	local f = state.Fishing
	if not f or f.Token ~= token or f.Phase ~= "biting" then
		return
	end
	if success == true and os.clock() - f.BiteTime < Fishing.MinSeconds then
		success = false -- 너무 빠름 (정상적으로는 불가능)
	end
	finish(player, success == true, if success == true then nil else "escaped")
end

function FishingService.Init(services)
	S = services
end

function FishingService.Start()
	Remotes.Get("Throw").OnServerEvent:Connect(onThrow)
	Remotes.Get("ReelResult").OnServerEvent:Connect(onReel)

	local function watch(player)
		player.CharacterAdded:Connect(function()
			local f = S.PlayerState.Get(player).Fishing
			if f and f.Phase == "reveal" then
				endReveal(player, f.Token, false)
			elseif f then
				finish(player, false, "cancel")
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	S.DataService.OnRemoving(function(player)
		local state = S.PlayerState.Get(player)
		if state.Fishing and state.Fishing.Phase == "reveal" then
			state.Fishing = nil
		elseif state.Fishing then
			finish(player, false, "cancel")
		end
	end)
end

return FishingService
