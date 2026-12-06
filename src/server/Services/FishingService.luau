--!nocheck
-- 미끼 던지기 -> 구멍 아래로 가라앉기 -> 물고기가 물면 줄 당기기 미니게임 -> 성공하면 물고기 획득.
-- 미니게임은 클라이언트에서 하고, 서버는 시간/순서가 맞는지만 확인한다.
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

local FishingService = {}
local S

FishingService.AnnounceRarity = 7 -- 이 등급 이상을 낚으면 모두에게 알림

local rng = Random.new()
local nextToken = 0

local function finish(player: Player, success: boolean, reason: string?)
	local state = S.PlayerState.Get(player)
	local f = state.Fishing
	if not f then
		return
	end
	state.Fishing = nil
	local fish = f.Fish
	if success and not S.TankService.AddFish(player, fish.Id) then
		success = false
		reason = "full"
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
		S.DataService.Notify(player, string.format("🎉 %s [%s] 낚았다! (%s %dm)", fish.Name, rarity.Name, f.Biome.Name, math.floor(f.Depth)), "success")
		if fish.Rarity >= FishingService.AnnounceRarity then
			S.DataService.NotifyAll(string.format("✨ %s님이 %s 등급 [%s]을(를) 낚았어요! (%s)", player.DisplayName, rarity.Name, fish.Name, f.Biome.Name), "rare")
		end
	elseif reason == "full" then
		S.DataService.Notify(player, "가방이 꽉 차서 물고기를 놓아줬어요! 수족관에 넣거나 놓아주세요.", "error")
	elseif reason ~= "cancel" then -- cancel(리스폰 등)은 알림 없음
		S.DataService.Notify(player, string.format("💨 [%s] 물고기가 도망갔어요...", rarity.Name), "error")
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
	local depth = math.clamp(Gym.MaxDepth(data.Strength) * power, 6, Biomes.MaxDepth - 5)
	local biome = Biomes.ForDepth(depth)
	local fish = Biomes.Roll(biome, S.PlayerState.Luck(player, data), rng)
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

	local waitTime = 0.2 + Fishing.FlightTime + sinkTime + rng:NextNumber(0.8, 2.2)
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
			if current and current.Token == token then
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
			if S.PlayerState.Get(player).Fishing then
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
		if state.Fishing then
			finish(player, false, "cancel")
		end
	end)
end

return FishingService
