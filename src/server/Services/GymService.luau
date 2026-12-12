--!nocheck
-- 개인 운동기구 (각 수족관 앞에 하나씩, 주인만 사용 가능).
-- 운동기구 둘레 원 안에 들어가면 자동으로 운동 시작, 점프하면 멈춘다 (다시 하려면 원 밖으로 나갔다 들어오기).
-- 운동하면 1초마다 경험치가 오르고, 경험치를 다 채우면 레벨 업 -> 힘이 오른다.
-- 운동기구 옆 동그란 발판을 밟으면 나오는 업그레이드 버튼으로 업그레이드 (20단계, 단계마다 모양이 바뀜).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gym = require(Shared.Gym)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local EquipmentModel = require(Shared.EquipmentModel)

local GymService = {}
local S

-- 운동기구 위 작은 글씨
local function updateInfo(plot, data)
	if not plot.Owner or not data then
		plot.EquipInfo.Text = ""
		return
	end
	local current = Gym.Levels[data.GymLevel]
	plot.EquipInfo.Text = "💪 +" .. Format.Number(current.Gain * S.PlayerState.StrengthMult(plot.Owner)) .. " 경험치/초"
end

-- 수족관 앞 운동기구 모델 다시 만들기
function GymService.RenderPlot(plot)
	local data = plot.Owner and S.DataService.Get(plot.Owner)
	plot.EquipFolder:ClearAllChildren()
	local model = EquipmentModel.Build(if data then data.GymLevel else 1, plot.EquipBase, data == nil)
	model.Parent = plot.EquipFolder
	updateInfo(plot, data)
end

function GymService.Render(player: Player)
	local plot = S.MapService.GetPlot(player)
	if plot then
		GymService.RenderPlot(plot)
	end
end

-- 클라이언트들이 이 값을 보고 운동 동작과 손에 드는 도구를 보여준다
-- TrainKind: 1 아령 / TrainLevel: 운동기구 단계 (아령 디자인)
local function setTrainAttributes(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local data = S.DataService.Get(player)
	local on = S.PlayerState.Get(player).Training and data ~= nil
	character:SetAttribute("TrainKind", if on then 1 else nil) -- 언제나 아령
	character:SetAttribute("TrainLevel", if on then data.GymLevel else nil)
end

local function setTraining(player: Player, on: boolean)
	local state = S.PlayerState.Get(player)
	if state.Training == on then
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if on then
		if state.Fishing then
			S.DataService.Notify(player, "낚시 중에는 운동할 수 없어요!", "error")
			return
		end
		local plot = S.MapService.GetPlot(player)
		if not plot or not hrp then
			return
		end
		local flat = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
		if (flat - plot.EquipCenter).Magnitude > Gym.UseDistance then
			S.DataService.Notify(player, "내 수족관 앞 운동기구에 가서 운동할 수 있어요!", "error")
			return
		end
		if state.Holding or state.Fishing then
			return
		end
		-- 운동기구 자리에 서기 (러닝머신은 벨트 위, 샌드백은 바로 앞)
		local data = S.DataService.Get(player)
		character:PivotTo(EquipmentModel.StandCFrame(if data then data.GymLevel else 1, plot.EquipCenter))
	end
	state.Training = on
	setTrainAttributes(player)
	S.PlayerState.UpdateWalkSpeed(player)
	S.DataService.Dirty(player)
end

GymService.SetTraining = setTraining

-- 경험치 추가 (레벨 업 처리 포함)
function GymService.AddXp(player: Player, amount: number)
	local data = S.DataService.Get(player)
	if not data then
		return
	end
	data.Xp += amount
	local gained = 0
	local levels = 0
	while data.Xp >= Gym.XpNeeded(data.Level) do
		data.Xp -= Gym.XpNeeded(data.Level)
		local strength = Gym.LevelStrength(data.Level)
		data.Strength += strength
		gained += strength
		data.Level += 1
		levels += 1
	end
	if levels > 0 then
		S.DataService.Notify(player, string.format("⭐ 레벨 업! Lv.%d  (힘 +%s)", data.Level, Format.Number(gained)), "success")
		S.PlayerState.UpdateWalkSpeed(player)
	end
	S.DataService.Dirty(player)
end

local function upgrade(player: Player)
	local data = S.DataService.Get(player)
	if not data or not S.PlayerState.Cooldown(player, "UpgradeGym", 0.3) then
		return
	end
	local nextLevel = Gym.Levels[data.GymLevel + 1]
	if not nextLevel then
		S.DataService.Notify(player, "이미 최고 단계 운동기구예요!", "info")
		return
	end
	if data.Cash < nextLevel.Cost then
		S.DataService.Notify(player, "돈이 부족해요! (" .. Format.Number(nextLevel.Cost - data.Cash) .. " 더 필요)", "error")
		return
	end
	data.Cash -= nextLevel.Cost
	data.GymLevel += 1
	S.DataService.Notify(player, string.format("💪 %d단계 %s 으로 업그레이드! (경험치 +%s/초)", data.GymLevel, nextLevel.Name, Format.Number(nextLevel.Gain)), "success")
	GymService.Render(player)
	local upgradedPlot = S.MapService.GetPlot(player)
	if upgradedPlot then
		Remotes.Get("GymUpgraded"):FireAllClients(player, data.GymLevel, upgradedPlot.EquipCenter)
	end
	if S.PlayerState.Get(player).Training and player.Character then
		local plot = S.MapService.GetPlot(player)
		if plot then
			player.Character:PivotTo(EquipmentModel.StandCFrame(data.GymLevel, plot.EquipCenter))
		end
		setTrainAttributes(player)
	end
	S.DataService.Dirty(player)
end

function GymService.Init(services)
	S = services
end

function GymService.Start()
	for _, plot in S.MapService.GetPlots() do
		GymService.RenderPlot(plot)
	end

	Remotes.Get("StopTrain").OnServerEvent:Connect(function(player)
		if S.PlayerState.Get(player).Training then
			setTraining(player, false)
		end
	end)
	Remotes.Get("UpgradeGym").OnServerEvent:Connect(upgrade)

	-- 운동기구 둘레 원에 들어가면 자동으로 운동 시작
	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, plot in S.MapService.GetPlots() do
				local player = plot.Owner
				local character = player and player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp and S.DataService.Get(player) then
					local state = S.PlayerState.Get(player)
					local flat = Vector3.new(hrp.Position.X - plot.EquipCenter.X, 0, hrp.Position.Z - plot.EquipCenter.Z)
					local inside = flat.Magnitude <= Gym.ZoneRadius and hrp.Position.Y < 15
					if inside and not state.InGymZone then
						state.InGymZone = true
						if not state.Training then
							setTraining(player, true)
						end
					elseif not inside and state.InGymZone then
						-- 원 밖으로 나감 (이동 버튼 등) -> 운동 끝
						state.InGymZone = false
						if state.Training then
							setTraining(player, false)
						end
					end
				end
			end
		end
	end)

	while true do
		task.wait(Gym.TrainInterval)
		for _, player in Players:GetPlayers() do
			local data = S.DataService.Get(player)
			if data and S.PlayerState.Get(player).Training then
				GymService.AddXp(player, S.PlayerState.TrainGain(player, data))
			end
		end
	end
end

return GymService
