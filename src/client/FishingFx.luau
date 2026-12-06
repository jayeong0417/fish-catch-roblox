--!nocheck
-- 낚시 연출 (모든 플레이어 화면에서 보임):
--   던지기 동작 -> 미끼가 구멍으로 날아가 가라앉음 -> 물고기가 다가와 물기 -> (내 것이면 미니게임)
--   -> 성공: 물고기가 구멍 위로 끌려 올라와 머리 위로 휙! / 실패: 물고기가 도망가고 미끼가 올라옴
-- 내가 던졌으면 카메라가 미끼와 물고기를 따라간다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Layout = require(Shared.Layout)
local FishModel = require(Shared.FishModel)
local Format = require(Shared.Format)

local FishingFx = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local casts = {} -- [thrower] = cast
local busy = false
local camFocus = nil -- 카메라가 볼 위치를 돌려주는 함수
local fxFolder

local function easeOut(a)
	return 1 - (1 - a) * (1 - a)
end

-- 팔 휘두르기 (R6 / R15 모두)
local function playThrowMotion(character)
	if not character then
		return
	end
	local shoulder
	local axis
	local r15 = character:FindFirstChild("RightUpperArm")
	if r15 then
		shoulder = r15:FindFirstChild("RightShoulder")
		axis = function(angle)
			return CFrame.Angles(angle, 0, 0)
		end
	else
		local torso = character:FindFirstChild("Torso")
		shoulder = torso and torso:FindFirstChild("Right Shoulder")
		axis = function(angle)
			return CFrame.Angles(0, 0, angle)
		end
	end
	if not shoulder or shoulder:GetAttribute("Throwing") then
		return
	end
	shoulder:SetAttribute("Throwing", true)
	local original = shoulder.C0
	local windup = TweenService:Create(shoulder, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { C0 = original * axis(math.rad(160)) })
	windup:Play()
	windup.Completed:Wait()
	local swing = TweenService:Create(shoulder, TweenInfo.new(0.12, Enum.EasingStyle.Back), { C0 = original * axis(math.rad(-40)) })
	swing:Play()
	swing.Completed:Wait()
	local back = TweenService:Create(shoulder, TweenInfo.new(0.25), { C0 = original })
	back:Play()
	back.Completed:Wait()
	shoulder:SetAttribute("Throwing", nil)
end

local function handAttachment(character)
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if not hand then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "FishingLine"
	a.Position = Vector3.new(0, -hand.Size.Y / 2, 0)
	a.Parent = hand
	return a
end

local function headPosition(thrower)
	local character = thrower and thrower.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp then
		return hrp.Position + Vector3.new(0, 6, 0)
	end
	return Layout.HoleCenter + Vector3.new(0, 6, 0)
end

local function splash(position: Vector3, color: Color3?)
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, 1, 1)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color or Color3.new(1, 1, 1)
	ring.Material = Enum.Material.SmoothPlastic
	ring.Transparency = 0.2
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(0.6), { Size = Vector3.new(0.2, 7, 7), Transparency = 1 }):Play()
	task.delay(0.7, function()
		ring:Destroy()
	end)
end

local function disconnect(cast)
	if cast.Conn then
		cast.Conn:Disconnect()
		cast.Conn = nil
	end
end

local function destroyCast(cast)
	disconnect(cast)
	for _, key in { "Bait", "Beam", "A0", "FishModel" } do
		if cast[key] then
			cast[key]:Destroy()
			cast[key] = nil
		end
	end
end

local function releaseCamera()
	busy = false
	camFocus = nil
	camera.CameraType = Enum.CameraType.Custom
end

local function clearCast(thrower)
	local cast = casts[thrower]
	if not cast then
		return
	end
	casts[thrower] = nil
	destroyCast(cast)
	if thrower == player then
		releaseCamera()
	end
end

-- 매 프레임 실행할 함수 등록 (이전 단계는 멈춤)
local function run(cast, fn)
	disconnect(cast)
	local t0 = os.clock()
	cast.Conn = RunService.RenderStepped:Connect(function(dt)
		fn(os.clock() - t0, dt)
	end)
end

local function fishCFrame(pos: Vector3, facing: Vector3)
	if facing.Magnitude < 0.01 then
		facing = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, pos + facing)
end

-------------------------------------------------------------------------------
-- 이벤트
-------------------------------------------------------------------------------
local function onBaitFx(info)
	local thrower = info.Thrower
	if not thrower then
		return
	end
	clearCast(thrower)
	local isMine = thrower == player
	local cast = { Token = info.Token, Info = info, Bottom = info.Bottom }
	casts[thrower] = cast
	if isMine then
		busy = true
		FishingFx.SetStatus(string.format("🎣 미끼가 내려가는 중... %dm (%s)", math.floor(info.Depth), info.BiomeName))
	end

	task.spawn(playThrowMotion, thrower.Character)
	task.wait(0.2)
	if casts[thrower] ~= cast then
		return
	end

	local bait = FishModel.BuildBait(info.BaitId)
	bait.CFrame = CFrame.new(info.Start)
	bait.Parent = fxFolder
	cast.Bait = bait
	local a1 = Instance.new("Attachment")
	a1.Parent = bait
	cast.A0 = handAttachment(thrower.Character)
	if cast.A0 then
		local beam = Instance.new("Beam")
		beam.Attachment0 = cast.A0
		beam.Attachment1 = a1
		beam.Width0 = 0.08
		beam.Width1 = 0.08
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Color = ColorSequence.new(Color3.new(1, 1, 1))
		beam.Transparency = NumberSequence.new(0.2)
		beam.Parent = bait
		cast.Beam = beam
	end

	local start, surface, bottom = info.Start, info.Surface, info.Bottom
	local flight = info.FlightTime
	local sink = info.SinkTime
	local splashed = false
	if isMine then
		camFocus = function()
			return bait.Position
		end
	end
	run(cast, function(t)
		local pos
		if t < flight then
			local a = t / flight
			pos = start:Lerp(surface, a) + Vector3.new(0, 24 * a * (1 - a), 0)
		elseif t < flight + sink then
			if not splashed then
				splashed = true
				splash(surface + Vector3.new(0, 0.3, 0))
			end
			local a = easeOut((t - flight) / sink)
			pos = surface:Lerp(bottom, a) + Vector3.new(math.sin(t * 5) * 0.4, 0, 0)
		else
			pos = bottom + Vector3.new(0, math.sin(t * 2) * 0.3, 0)
			if isMine and not cast.Waiting then
				cast.Waiting = true
				FishingFx.SetStatus("🎣 물고기를 기다리는 중...")
			end
		end
		bait.CFrame = CFrame.new(pos) * CFrame.Angles(t * 3, t * 2, 0)
	end)
end

local function onBite(info)
	local thrower = info.Thrower
	local cast = casts[thrower]
	if not cast or cast.Token ~= info.Token then
		return
	end
	local fish = Biomes.GetFish(info.FishId)
	if not fish then
		return
	end
	local isMine = thrower == player
	local bottom = info.BaitPos
	if not cast.Bait then
		return
	end
	local model = FishModel.Build(fish, true)
	local label = model.PrimaryPart and model.PrimaryPart:FindFirstChild("Label")
	if label then
		label.Enabled = false
	end
	model.Parent = fxFolder
	cast.FishModel = model
	cast.Fish = fish

	-- 구멍 가운데 쪽에서 다가와서 문다
	local dir = Vector3.new(Layout.HoleCenter.X - bottom.X, 0, Layout.HoleCenter.Z - bottom.Z)
	if dir.Magnitude < 1 then
		dir = Vector3.new(1, 0, 0)
	end
	dir = dir.Unit
	local mouthOffset = 1.6 * fish.Scale
	local holdPos = bottom + dir * mouthOffset
	local startPos = bottom + dir * 9 + Vector3.new(0, -6, 0)
	cast.HoldPos = holdPos
	cast.Dir = dir

	if isMine then
		FishingFx.SetStatus("")
		FishingFx.BigText("❗ 물었다! 줄을 당겨요!", Rarities.List[fish.Rarity].Color)
		camFocus = function()
			return bottom
		end
		FishingFx.Minigame.Start(fish, function(success)
			Remotes.Get("ReelResult"):FireServer(info.Token, success)
		end)
	end

	run(cast, function(t)
		local pos
		if t < 0.7 then
			pos = startPos:Lerp(holdPos, easeOut(t / 0.7))
			model:PivotTo(fishCFrame(pos, bottom - pos))
			cast.Bait.CFrame = CFrame.new(bottom)
		else
			-- 파닥파닥 (줄을 당기는 동안)
			local wiggle = math.sin(t * 16) * 0.35
			pos = holdPos + Vector3.new(math.sin(t * 7) * 0.5, math.sin(t * 9) * 0.4, 0)
			model:PivotTo(fishCFrame(pos, -dir) * CFrame.Angles(0, wiggle, 0))
			cast.Bait.CFrame = CFrame.new(pos - dir * mouthOffset)
		end
	end)
end

local function onFishResult(info)
	local thrower = info.Thrower
	local cast = casts[thrower]
	local isMine = thrower == player
	if isMine then
		FishingFx.Minigame.Cancel()
		FishingFx.SetStatus("")
	end
	if not cast or cast.Token ~= info.Token then
		return
	end
	local fish = Biomes.GetFish(info.FishId)
	local model = cast.FishModel
	local bait = cast.Bait

	if info.Reason == "cancel" or not bait then
		clearCast(thrower)
		return
	end

	local surface = Vector3.new(info.BaitPos.X, -1.5, info.BaitPos.Z)
	local depth = -info.BaitPos.Y

	if info.Success and model and fish then
		local rarity = Rarities.List[fish.Rarity]
		if isMine then
			FishingFx.BigText(string.format("🎉 [%s] %s 낚았다!", rarity.Name, fish.Name), rarity.Color)
			camFocus = function()
				return model:GetPivot().Position
			end
		end
		local from = model:GetPivot().Position
		local rise = math.clamp(depth / 120, 0.8, 4)
		local jump = 0.7
		local hover = 1.1
		local headPos = headPosition(thrower)
		local splashed = false
		local label = model.PrimaryPart and model.PrimaryPart:FindFirstChild("Label")
		casts[thrower] = nil -- 다음 미끼를 던져도 이 연출은 끝까지 보여준다
		local released = false
		run(cast, function(t)
			if t < rise then
				-- 구멍 위로 끌려 올라오기
				local a = easeOut(t / rise)
				local pos = from:Lerp(surface, a)
				local facing = (Vector3.new(0, 1, 0) + cast.Dir * -0.35)
				model:PivotTo(fishCFrame(pos, facing) * CFrame.Angles(0, 0, math.sin(t * 18) * 0.4))
				bait.CFrame = CFrame.new(pos + facing.Unit * 1.6 * fish.Scale)
			elseif t < rise + jump then
				-- 물 밖으로 휙! 머리 위로
				if not splashed then
					splashed = true
					splash(surface + Vector3.new(0, 0.3, 0), rarity.Color)
					if cast.Beam then
						cast.Beam:Destroy()
						cast.Beam = nil
					end
					bait.Transparency = 1
					if label then
						label.Enabled = true
					end
				end
				local a = (t - rise) / jump
				local pos = surface:Lerp(headPos, a) + Vector3.new(0, 14 * a * (1 - a), 0)
				model:PivotTo(CFrame.new(pos) * CFrame.Angles(a * math.pi * 2, a * math.pi * 4, 0))
			elseif t < rise + jump + hover then
				-- 머리 위에서 빙글빙글 자랑
				local pos = headPosition(thrower) + Vector3.new(0, math.sin(t * 4) * 0.3, 0)
				model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, t * 3, 0))
			else
				-- 쏙 (가방으로)
				local a = math.clamp((t - rise - jump - hover) / 0.3, 0, 1)
				if a >= 1 then
					destroyCast(cast)
					return
				end
				local pos = headPosition(thrower):Lerp(headPosition(thrower) - Vector3.new(0, 4, 0), a)
				model:ScaleTo(math.max(0.05, 1 - a))
				model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, t * 6, 0))
			end
			if isMine and not released and t >= rise + 0.2 then
				released = true
				releaseCamera() -- 다음 미끼를 던질 수 있게 (연출은 계속)
			end
		end)
	else
		if isMine then
			if info.Reason == "full" then
				FishingFx.BigText("🎒 가방이 꽉 찼어요!", Color3.fromRGB(235, 70, 80))
			else
				FishingFx.BigText("💨 놓쳤어요...", Color3.fromRGB(190, 195, 220))
			end
			camFocus = function()
				return bait.Position
			end
		end
		local fishFrom = model and model:GetPivot().Position
		local baitFrom = bait.Position
		local reel = math.clamp(depth / 250, 0.5, 2)
		local away = (cast.Dir or Vector3.new(1, 0, 0))
		run(cast, function(t)
			if model then
				local a = math.clamp(t / 0.8, 0, 1)
				if a < 1 then
					local pos = fishFrom + away * 6 * a + Vector3.new(0, -10 * a, 0)
					model:PivotTo(fishCFrame(pos, away + Vector3.new(0, -1, 0)))
				elseif model.Parent then
					model:Destroy()
					cast.FishModel = nil
				end
			end
			local b = math.clamp(t / reel, 0, 1)
			bait.CFrame = CFrame.new(baitFrom:Lerp(surface, easeOut(b)))
			if b >= 1 then
				clearCast(thrower)
			end
		end)
	end
end

-------------------------------------------------------------------------------
function FishingFx.IsBusy()
	return busy
end

function FishingFx.Start(ctx)
	FishingFx.Minigame = ctx.Minigame
	FishingFx.SetStatus = ctx.SetStatus
	FishingFx.BigText = ctx.BigText

	fxFolder = Instance.new("Folder")
	fxFolder.Name = "FishingFx"
	fxFolder.Parent = workspace

	Remotes.Get("BaitFx").OnClientEvent:Connect(onBaitFx)
	Remotes.Get("Bite").OnClientEvent:Connect(onBite)
	Remotes.Get("FishResult").OnClientEvent:Connect(onFishResult)

	Players.PlayerRemoving:Connect(function(p)
		clearCast(p)
	end)

	-- 내 카메라가 미끼/물고기를 따라감
	local hc = Layout.HoleCenter
	RunService.RenderStepped:Connect(function(dt)
		if not camFocus then
			return
		end
		local ok, p = pcall(camFocus)
		if not ok or typeof(p) ~= "Vector3" then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local desired
		if p.Y < -1 then
			-- 구멍 안: 위쪽에서 내려다봄
			desired = CFrame.lookAt(Vector3.new(hc.X + (p.X - hc.X) * 0.3, p.Y + 13, hc.Z + Layout.HoleHalf - 1.5), p)
		else
			desired = CFrame.lookAt(hc + Vector3.new(0, 26, Layout.ZoneHalf + 12), p)
		end
		camera.CFrame = camera.CFrame:Lerp(desired, math.min(1, dt * 5))
	end)

	local _ = Format
end

return FishingFx
