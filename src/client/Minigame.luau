--!nocheck
-- 리듬 노트 미니게임.
-- 화면 가운데 넓은 곳에 동그란 노트가 차례로 생긴다. 노트 안쪽에서 하얀 선 원이 점점 커지고,
-- 그 원이 노트 테두리와 딱 겹칠 때 노트를 누르면(마우스/터치, 또는 스페이스/F 로 가장 먼저 나온 노트) 성공.
-- 너무 빨리 누르거나 지나가 버리면 놓침. 허용된 것보다 많이 놓치면 물고기가 도망간다.
-- 글씨 대신 노트 번호, 위쪽 진행 점, 하트(남은 실수)로만 보여준다.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fishing = require(Shared.Fishing)
local Rarities = require(Shared.Rarities)

local Minigame = {}

local NOTE = 104 -- 노트 지름 (픽셀)

function Minigame.new(gui, Kit)
	local self = {}
	local active = nil

	-- 노트가 생기는 곳 (화면 가운데 넓게)
	local field = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.52), BackgroundTransparency = 1, Visible = false, ZIndex = 20, Parent = gui })
	-- 위쪽: 진행 점 + 하트
	local topBar = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(600, 44), BackgroundTransparency = 1, Visible = false, Parent = gui })
	Kit.autoScale(topBar)
	local dotsFrame = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, -120, 0, 26), BackgroundTransparency = 1, Parent = topBar })
	local dotsLayout = Kit.list(dotsFrame, 6, true)
	dotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local heartsLabel = Kit.label(topBar, "", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(200, 20), TextStrokeTransparency = 0.3 })

	local function scaleNote()
		-- 화면이 작으면 노트도 작게
		local cam = workspace.CurrentCamera
		return math.clamp((cam and cam.ViewportSize.Y or 820) / 820, 0.6, 1.2)
	end

	local function finish(state, success)
		if active ~= state then
			return
		end
		active = nil
		state.Conn:Disconnect()
		state.InputConn:Disconnect()
		task.delay(if success then 0.25 else 0.35, function()
			if active == nil then
				field.Visible = false
				topBar.Visible = false
			end
			for _, n in state.Notes do
				if n.Frame.Parent then
					n.Frame:Destroy()
				end
			end
		end)
		state.OnDone(success)
	end

	function self.IsActive()
		return active ~= nil
	end

	function self.Cancel()
		if active then
			local state = active
			active = nil
			state.Conn:Disconnect()
			state.InputConn:Disconnect()
			for _, n in state.Notes do
				if n.Frame.Parent then
					n.Frame:Destroy()
				end
			end
			field.Visible = false
			topBar.Visible = false
		end
	end

	function self.Start(fish, onHit, onDone)
		self.Cancel()
		local params = Fishing.Params(fish)
		local rarity = Rarities.List[fish.Rarity]
		local rng = Random.new()
		local state = {
			OnDone = onDone,
			Notes = {},
			Spawned = 0,
			Hits = 0,
			Misses = 0,
			Stage = 0,
			Started = os.clock(),
			NextSpawn = os.clock() + 0.6,
		}
		active = state

		-- 진행 점 (노트 수만큼)
		Kit.clear(dotsFrame)
		local dots = {}
		for i = 1, params.Notes do
			local d = Kit.new("Frame", { Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Color3.fromRGB(60, 64, 72), LayoutOrder = i, Parent = dotsFrame })
			Kit.corner(d, 100)
			Kit.new("UIStroke", { Color = Color3.fromRGB(10, 12, 16), Thickness = 2.5, Parent = d })
			dots[i] = d
		end
		local function updateHearts()
			heartsLabel.Text = string.rep("❤", params.Misses - state.Misses + 1)
		end
		updateHearts()
		field.Visible = true
		topBar.Visible = true

		local lastPos = {}
		local function spawnNote()
			state.Spawned += 1
			local index = state.Spawned
			local size = NOTE * scaleNote()
			-- 바로 전 노트들과 너무 붙지 않는 자리
			local pos
			for _ = 1, 12 do
				pos = Vector2.new(rng:NextNumber(0.08, 0.92), rng:NextNumber(0.1, 0.9))
				local ok = true
				for _, p in lastPos do
					if (p - pos).Magnitude < 0.22 then
						ok = false
					end
				end
				if ok then
					break
				end
			end
			table.insert(lastPos, pos)
			if #lastPos > 2 then
				table.remove(lastPos, 1)
			end

			local frame = Kit.new("TextButton", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(pos.X, pos.Y),
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = rarity.Color,
				BackgroundTransparency = 0.25,
				AutoButtonColor = false,
				Text = "",
				ZIndex = 30 - (index % 10),
				Parent = field,
			})
			Kit.corner(frame, 1000)
			local stroke = Kit.new("UIStroke", { Color = Color3.fromRGB(15, 15, 20), Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame })
			-- 가운데 레고 스터드 + 번호
			local stud = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.46, 0.46), BackgroundColor3 = Kit.Lighter(rarity.Color, 0.35), ZIndex = frame.ZIndex, Parent = frame })
			Kit.corner(stud, 1000)
			Kit.new("UIStroke", { Color = Kit.Darker(rarity.Color, 0.5), Thickness = 2, Parent = stud })
			local num = Kit.label(stud, tostring(index), { Size = UDim2.fromScale(1, 1), ZIndex = frame.ZIndex, TextStrokeTransparency = 0 })
			num:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 30
			-- 안쪽에서 커지는 하얀 선 원
			local ring = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.15, 0.15), BackgroundTransparency = 1, ZIndex = frame.ZIndex + 1, Parent = frame })
			Kit.corner(ring, 1000)
			local ringStroke = Kit.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4, Parent = ring })
			local note = { Frame = frame, Ring = ring, RingStroke = ringStroke, Stroke = stroke, Born = os.clock(), Index = index, Done = false }
			table.insert(state.Notes, note)
			frame.Activated:Connect(function()
				self.Press(state, note)
			end)
			-- 뿅 나타나기
			local s = Kit.new("UIScale", { Scale = 0.4, Parent = frame })
			TweenService:Create(s, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			note.Scale = s
		end

		local function resolve(note, hit)
			note.Done = true
			local d = dots[note.Index]
			if hit then
				state.Hits += 1
				d.BackgroundColor3 = Kit.Lighter(rarity.Color, 0.2)
				note.Frame.BackgroundColor3 = Color3.fromRGB(120, 255, 140)
				note.RingStroke.Color = Color3.fromRGB(255, 255, 160)
				TweenService:Create(note.Scale, TweenInfo.new(0.2), { Scale = 1.35 }):Play()
			else
				state.Misses += 1
				d.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
				note.Frame.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
				note.RingStroke.Transparency = 1
				TweenService:Create(note.Scale, TweenInfo.new(0.2), { Scale = 0.7 }):Play()
				updateHearts()
			end
			TweenService:Create(note.Frame, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(note.Stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			task.delay(0.3, function()
				note.Frame:Destroy()
			end)
			-- 물고기가 다가오는 단계 (맞힌 노트 비율로 1~3)
			local stage = math.floor(state.Hits / params.Notes * 3 + 1e-6)
			if stage > state.Stage then
				state.Stage = stage
				if onHit then
					task.spawn(onHit, stage)
				end
			end
			if state.Misses > params.Misses then
				finish(state, false)
			elseif state.Hits + state.Misses >= params.Notes then
				finish(state, true)
			end
		end

		function self.Press(st, note)
			if active ~= st or note.Done then
				return
			end
			local t = os.clock() - note.Born
			if math.abs(t - params.GrowTime) <= params.Window then
				resolve(note, true)
			elseif t < params.GrowTime * 0.45 then
				return -- 막 나온 노트를 실수로 누른 건 봐줌
			else
				resolve(note, false)
			end
		end

		-- 키보드: 가장 먼저 나온 노트
		state.InputConn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.Z or input.KeyCode == Enum.KeyCode.X then
				for _, n in state.Notes do
					if not n.Done then
						self.Press(state, n)
						break
					end
				end
			end
		end)

		state.Conn = RunService.RenderStepped:Connect(function()
			if active ~= state then
				return
			end
			local now = os.clock()
			if state.Spawned < params.Notes and now >= state.NextSpawn then
				state.NextSpawn = now + params.Interval
				spawnNote()
			end
			for _, n in state.Notes do
				if not n.Done then
					local a = (now - n.Born) / params.GrowTime
					-- 하얀 원: 작게 시작 -> 1 일 때 노트 테두리와 딱 맞음
					local scale = 0.15 + 0.85 * math.min(a, 1.35)
					n.Ring.Size = UDim2.fromScale(scale, scale)
					local close = math.abs(now - n.Born - params.GrowTime) <= params.Window
					n.RingStroke.Color = if close then Color3.fromRGB(255, 240, 120) else Color3.new(1, 1, 1)
					n.Stroke.Color = if close then Color3.fromRGB(255, 240, 120) else Color3.fromRGB(15, 15, 20)
					if now - n.Born > params.GrowTime + params.Window then
						resolve(n, false) -- 지나가 버림
						if active ~= state then
							return
						end
					end
				end
			end
			if now - state.Started > Fishing.ClientTimeLimit then
				finish(state, false)
			end
		end)
	end

	return self
end

return Minigame
