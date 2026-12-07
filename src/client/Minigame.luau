--!nocheck
-- 타이밍 클릭 미니게임 (화면 아래 가로 레고 막대).
-- 하얀 바늘이 왔다 갔다 하고, 초록 칸 안에 있을 때 클릭(터치 / 스페이스 / F)하면 성공.
-- 3번 맞히면 낚기 성공, 한 번이라도 빗나가면 물고기가 도망간다. 글씨 없이 막대와 스터드 3개로만 보여준다.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fishing = require(Shared.Fishing)
local Rarities = require(Shared.Rarities)

local Minigame = {}

local BAR_W = 560
local PAUSE = 0.4 -- 맞힌 뒤 다음 칸이 나오기까지 (서버 MinSeconds 보다 길게)

function Minigame.new(gui, Kit)
	local T = Kit.Theme
	local self = {}
	local active = nil

	local root = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(BAR_W, 130), BackgroundTransparency = 1, Visible = false, Parent = gui })
	Kit.autoScale(root)

	-- 맞힌 횟수: 레고 스터드 3개
	local dots = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(160, 40), BackgroundTransparency = 1, Parent = root })
	local dotLayout = Kit.list(dots, 16, true)
	dotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local dotFrames = {}
	for i = 1, Fishing.Hits do
		local d = Kit.new("Frame", { Size = UDim2.fromOffset(36, 36), BackgroundColor3 = Color3.fromRGB(60, 64, 72), LayoutOrder = i, Parent = dots })
		Kit.corner(d, 100)
		Kit.new("UIStroke", { Color = Color3.fromRGB(10, 12, 16), Thickness = 3, Parent = d })
		local inner = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.55, 0.55), BackgroundColor3 = Color3.fromRGB(80, 85, 95), Parent = d })
		Kit.corner(inner, 100)
		dotFrames[i] = { Outer = d, Inner = inner }
	end

	local bar = Kit.new("Frame", { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Color3.fromRGB(35, 40, 48), BackgroundTransparency = 0.1, Parent = root })
	Kit.corner(bar, 8)
	local barStroke = Kit.new("UIStroke", { Color = Color3.fromRGB(10, 12, 16), Thickness = 4, Parent = bar })
	local track = Kit.new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = Color3.fromRGB(25, 80, 150), Parent = bar })
	Kit.brick(track, 10, true)
	local zone = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 0), Size = UDim2.new(0.2, 0, 1, 0), BackgroundColor3 = T.Green, ZIndex = 3, Parent = track })
	Kit.brick(zone, 10)
	local needle = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 12, 1, 26), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = track })
	Kit.corner(needle, 4)
	Kit.new("UIStroke", { Color = Color3.fromRGB(10, 12, 16), Thickness = 3, Parent = needle })

	local function setDots(n, rarityColor)
		for i, d in dotFrames do
			local on = i <= n
			d.Outer.BackgroundColor3 = if on then Kit.Darker(rarityColor, 0.15) else Color3.fromRGB(60, 64, 72)
			d.Inner.BackgroundColor3 = if on then Kit.Lighter(rarityColor, 0.25) else Color3.fromRGB(80, 85, 95)
		end
	end

	local function stop(success)
		if not active then
			return
		end
		local state = active
		state.Conn:Disconnect()
		state.InputConn:Disconnect()
		active = nil
		if not success then
			-- 빗나감: 막대가 빨갛게 흔들리고 사라짐
			zone.BackgroundColor3 = T.Red
			local p = root.Position
			for i = 1, 4 do
				root.Position = p + UDim2.fromOffset(if i % 2 == 0 then 8 else -8, 0)
				task.wait(0.04)
			end
			root.Position = p
		end
		root.Visible = false
		state.OnDone(success)
	end

	function self.IsActive()
		return active ~= nil
	end

	function self.Cancel()
		if active then
			active.Conn:Disconnect()
			active.InputConn:Disconnect()
			active = nil
			root.Visible = false
		end
	end

	function self.Start(fish, onHit, onDone)
		self.Cancel()
		local params = Fishing.Params(fish)
		local rarity = Rarities.List[fish.Rarity]
		local rng = Random.new()
		local state = {
			OnDone = onDone,
			Hits = 0,
			Pos = 0,
			Dir = 1,
			PausedUntil = os.clock() + 0.5,
			Started = os.clock(),
		}
		active = state
		barStroke.Color = Kit.Darker(rarity.Color, 0.6)
		setDots(0, rarity.Color)

		local function placeZone()
			state.ZoneStart = rng:NextNumber(0.05, 0.95 - params.ZoneSize)
			zone.Size = UDim2.new(params.ZoneSize, 0, 1, 0)
			zone.Position = UDim2.new(state.ZoneStart, 0, 0, 0)
			zone.BackgroundColor3 = T.Green
		end
		placeZone()
		root.Visible = true

		local function press()
			if active ~= state or os.clock() < state.PausedUntil then
				return
			end
			local inside = state.Pos >= state.ZoneStart and state.Pos <= state.ZoneStart + params.ZoneSize
			if not inside then
				task.spawn(stop, false)
				return
			end
			state.Hits += 1
			setDots(state.Hits, rarity.Color)
			local d = dotFrames[state.Hits].Outer
			d.Size = UDim2.fromOffset(48, 48)
			TweenService:Create(d, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(36, 36) }):Play()
			zone.BackgroundColor3 = T.Yellow
			if onHit then
				task.spawn(onHit, state.Hits)
			end
			if state.Hits >= Fishing.Hits then
				task.delay(0.15, stop, true)
				state.PausedUntil = math.huge
				return
			end
			state.PausedUntil = os.clock() + PAUSE
			task.delay(PAUSE * 0.6, function()
				if active == state then
					placeZone()
				end
			end)
		end

		state.InputConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.F then
				press()
			end
		end)

		state.Conn = RunService.RenderStepped:Connect(function(dt)
			dt = math.min(dt, 0.1)
			-- 바늘 왔다 갔다
			state.Pos += state.Dir * params.Speed * dt
			if state.Pos >= 1 then
				state.Pos = 1
				state.Dir = -1
			elseif state.Pos <= 0 then
				state.Pos = 0
				state.Dir = 1
			end
			needle.Position = UDim2.new(state.Pos, 0, 0.5, 0)
			if os.clock() - state.Started > Fishing.ClientTimeLimit then
				task.spawn(stop, false)
			end
		end)
	end

	return self
end

return Minigame
