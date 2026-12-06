--!nocheck
-- 줄 당기기 미니게임 (화면 오른쪽 세로 게이지).
-- 누르고 있으면(마우스 / 터치 / 스페이스) 초록 칸이 올라가고, 떼면 내려간다.
-- 물고기 아이콘이 초록 칸 안에 있으면 낚기 게이지가 차고, 밖에 있으면 줄어든다.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fishing = require(Shared.Fishing)
local Rarities = require(Shared.Rarities)

local Minigame = {}

local BAR_HEIGHT = 380

function Minigame.new(gui, Kit)
	local T = Kit.Theme
	local self = {}
	local active = nil

	local root = Kit.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -180, 0.5, 0), Size = UDim2.fromOffset(170, BAR_HEIGHT + 110), BackgroundTransparency = 1, Visible = false, Parent = gui })
	Kit.autoScale(root)
	local title = Kit.label(root, "", { Position = UDim2.fromOffset(-60, 0), Size = UDim2.new(1, 120, 0, 30), TextStrokeTransparency = 0.2 })
	local bar = Kit.new("Frame", { Position = UDim2.fromOffset(20, 40), Size = UDim2.fromOffset(70, BAR_HEIGHT), BackgroundColor3 = Color3.fromRGB(20, 60, 110), Parent = root })
	Kit.brick(bar, 12)
	local zone = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, -8, 0, 100), Position = UDim2.new(0, 4, 1, 0), BackgroundColor3 = T.Green, BackgroundTransparency = 0.25, Parent = bar })
	Kit.corner(zone, 4)
	Kit.new("UIStroke", { Color = Color3.fromRGB(15, 60, 25), Thickness = 2, Parent = zone })
	local fishIcon = Kit.label(bar, "🐟", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(52, 44), Position = UDim2.new(0.5, 0, 0.5, 0), ZIndex = 3, TextStrokeTransparency = 0.4 })
	fishIcon:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 40
	local progressBg = Kit.new("Frame", { Position = UDim2.fromOffset(104, 40), Size = UDim2.fromOffset(26, BAR_HEIGHT), BackgroundColor3 = T.Bg, Parent = root })
	Kit.corner(progressBg, 4)
	Kit.stroke(progressBg, nil, 3)
	local progressFill = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.3), BackgroundColor3 = T.Yellow, Parent = progressBg })
	Kit.corner(progressFill, 4)
	Kit.gradient(progressFill)
	local hint = Kit.label(root, "꾹 누르면 초록 칸이 올라가요!", { Position = UDim2.fromOffset(-80, BAR_HEIGHT + 48), Size = UDim2.new(1, 160, 0, 26), TextColor3 = T.Yellow, TextStrokeTransparency = 0.2 })
	local timerLabel = Kit.label(root, "", { Position = UDim2.fromOffset(-40, BAR_HEIGHT + 78), Size = UDim2.new(1, 80, 0, 22), TextColor3 = T.Sub, TextStrokeTransparency = 0.3 })

	-- 누르고 있는지
	local pressed = {}
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.F then
			pressed[input] = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		pressed[input] = nil
	end)
	local function isHolding()
		return next(pressed) ~= nil
	end

	local function stop(success)
		if not active then
			return
		end
		local done = active.OnDone
		active.Conn:Disconnect()
		active = nil
		root.Visible = false
		done(success)
	end

	function self.IsActive()
		return active ~= nil
	end

	function self.Cancel()
		if active then
			active.Conn:Disconnect()
			active = nil
			root.Visible = false
		end
	end

	function self.Start(fish, onDone)
		self.Cancel()
		local params = Fishing.Params(fish)
		local rarity = Rarities.List[fish.Rarity]
		local rng = Random.new()
		local state = {
			OnDone = onDone,
			Zone = 0, -- 초록 칸 아래쪽 위치 (0 ~ 1 - ZoneSize)
			Velocity = 0,
			Fish = 0.5,
			Target = 0.5,
			FishSpeed = params.FishSpeed,
			NextTurn = 0,
			Progress = Fishing.StartProgress,
			Started = os.clock(),
		}
		active = state
		title.Text = string.format("❗ [%s] 등급 물고기!", rarity.Name)
		title.TextColor3 = rarity.Color
		zone.Size = UDim2.new(1, -8, params.ZoneSize, 0)
		root.Visible = true
		pressed = {}

		state.Conn = RunService.RenderStepped:Connect(function(dt)
			dt = math.min(dt, 0.1)
			local now = os.clock()
			-- 초록 칸 (누르면 위로 가속, 떼면 아래로)
			if isHolding() then
				state.Velocity += 2.4 * dt
			else
				state.Velocity -= 2.1 * dt
			end
			state.Velocity = math.clamp(state.Velocity, -1.2, 1.2)
			state.Zone += state.Velocity * dt
			local maxZone = 1 - params.ZoneSize
			if state.Zone < 0 then
				state.Zone = 0
				state.Velocity = math.max(0, state.Velocity) * 0.3
			elseif state.Zone > maxZone then
				state.Zone = maxZone
				state.Velocity = math.min(0, state.Velocity) * 0.3
			end

			-- 물고기 (가끔 방향을 바꾸고, 좋은 등급일수록 빠르게 휙휙)
			if now >= state.NextTurn then
				state.NextTurn = now + params.Erratic * rng:NextNumber(0.5, 1.3)
				state.Target = rng:NextNumber(0.03, 0.97)
				state.FishSpeed = params.FishSpeed * rng:NextNumber(0.6, 1.5)
			end
			local diff = state.Target - state.Fish
			local move = math.clamp(diff, -state.FishSpeed * dt, state.FishSpeed * dt)
			state.Fish = math.clamp(state.Fish + move, 0, 1)

			-- 낚기 게이지
			local inside = state.Fish >= state.Zone and state.Fish <= state.Zone + params.ZoneSize
			if inside then
				state.Progress += params.Gain * dt
			else
				state.Progress -= params.Drain * dt
			end

			zone.Position = UDim2.new(0, 4, 1 - state.Zone, 0)
			zone.BackgroundColor3 = if inside then T.Green else T.Orange
			fishIcon.Position = UDim2.new(0.5, 0, 1 - state.Fish, 0)
			fishIcon.Rotation = math.sin(now * 20) * (if inside then 8 else 18)
			progressFill.Size = UDim2.fromScale(1, math.clamp(state.Progress, 0, 1))
			progressFill.BackgroundColor3 = T.Red:Lerp(T.Green, math.clamp(state.Progress, 0, 1))
			hint.TextTransparency = 0.2 + 0.2 * math.sin(now * 6)
			local left = Fishing.ClientTimeLimit - (now - state.Started)
			timerLabel.Text = string.format("⏱ %d초", math.max(0, math.ceil(left)))

			if state.Progress >= 1 then
				stop(true)
			elseif state.Progress <= 0 or left <= 0 then
				stop(false)
			end
		end)
	end

	return self
end

return Minigame
