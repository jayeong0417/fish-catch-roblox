--!nocheck
-- 테스트 모드 (src/shared/TestMode.luau): 테스터는 힘과 돈을 1초마다 최대로 채우고, 도감도 전부 채운다.
-- 힘 조절(SetStrength) 도 여기서 받는다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TestMode = require(Shared.TestMode)
local Remotes = require(Shared.Remotes)
local Biomes = require(Shared.Biomes)

local TestModeService = {}
local S

function TestModeService.IsTester(player: Player): boolean
	if not TestMode.Enabled then
		return false
	end
	if TestMode.InStudio and RunService:IsStudio() then
		return true
	end
	if TestMode.IncludeOwner and game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	return table.find(TestMode.UserIds, player.UserId) ~= nil
end

function TestModeService.Init(services)
	S = services
end

function TestModeService.Start()
	-- 힘 조절 (0 = 힘 0, 1 = 내 최대 힘)
	Remotes.Get("SetStrength").OnServerEvent:Connect(function(player, pct)
		local data = S.DataService.Get(player)
		if not data or typeof(pct) ~= "number" or pct ~= pct then
			return
		end
		data.StrengthPct = math.clamp(pct, 0, 1)
		S.DataService.Dirty(player)
	end)

	while true do
		for _, player in Players:GetPlayers() do
			local data = S.DataService.Get(player)
			if data and TestModeService.IsTester(player) then
				local changed = false
				if data.Cash < TestMode.Cash then
					data.Cash = TestMode.Cash
					changed = true
				end
				if data.Strength < TestMode.Strength then
					data.Strength = TestMode.Strength
					changed = true
				end
				-- 도감 전부 채우기
				for _, fish in Biomes.FishList do
					if not data.Index[fish.Id] then
						data.Index[fish.Id] = true
						changed = true
					end
				end
				if changed then
					S.PlayerState.UpdateWalkSpeed(player)
					S.DataService.Dirty(player)
				end
			end
		end
		task.wait(1)
	end
end

return TestModeService
