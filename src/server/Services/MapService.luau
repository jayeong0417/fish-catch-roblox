--!nocheck
-- 맵을 파트로 자동 생성한다 (레고 스터드 재질, 심플한 구성).
-- 바다 얕은 곳 모래 바닥 위에 큰 공기방울(유리 돔) 기지가 있고, 그 안에서 걸어 다닌다.
-- 기지 가운데 구멍으로 미끼를 떨어뜨리면 아래로 깊은 구멍(수직 통로)이 이어지고,
-- 깊이마다 바이옴(벽 색, 장식)이 바뀐다. 좌표는 src/shared/Layout.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Layout = require(Shared.Layout)
local Gym = require(Shared.Gym)
local Lego = require(Shared.Lego)
local FishModel = require(Shared.FishModel)

local MapService = {}
local S

local SAND = Color3.fromRGB(232, 212, 160)

local mapFolder
local plots = {}
local plotClickCallbacks = {}
local tankUpgradeCallbacks = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	for k, v in props do
		if k == "Mat" then
			p:SetAttribute("Mat", v) -- 자연 재질 (Lego.Apply 가 적용)
		elseif k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent or mapFolder
	return p
end

local function textGui(parentPart, face, canvas, text)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = canvas
	gui.Parent = parentPart
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return gui
end

local function setSignText(board, text)
	for _, gui in board:GetChildren() do
		if gui:IsA("SurfaceGui") then
			gui.Text.Text = text
		end
	end
end

local function prompt(parentPart, name, actionText, objectText)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = actionText
	p.ObjectText = objectText
	p.HoldDuration = 0
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p.Parent = parentPart
	return p
end

-------------------------------------------------------------------------------
-- 바다 밑 (기지 밖): 모래 바닥, 산호, 해초, 바위
-------------------------------------------------------------------------------
local function buildSeabed()
	local sea = Instance.new("Folder")
	sea.Name = "Seabed"
	sea.Parent = mapFolder
	-- 모래 바닥 (구멍 자리만 비움)
	local hc = Layout.HoleCenter
	local o = Layout.HoleHalf + Layout.ShaftWall
	local E = 450
	part({ Name = "Sand", Size = Vector3.new(E * 2, 4, E - (hc.Z + o)), Position = Vector3.new(0, -3, (hc.Z + o + E) / 2), Color = SAND, Mat = "Sand", Parent = sea })
	part({ Name = "Sand", Size = Vector3.new(E * 2, 4, (hc.Z - o) + E), Position = Vector3.new(0, -3, (hc.Z - o - E) / 2), Color = SAND, Mat = "Sand", Parent = sea })
	part({ Name = "Sand", Size = Vector3.new(E + (hc.X - o), 4, o * 2), Position = Vector3.new((hc.X - o - E) / 2, -3, hc.Z), Color = SAND, Mat = "Sand", Parent = sea })
	part({ Name = "Sand", Size = Vector3.new(E - (hc.X + o), 4, o * 2), Position = Vector3.new((hc.X + o + E) / 2, -3, hc.Z), Color = SAND, Mat = "Sand", Parent = sea })

	local rng = Random.new(7)
	local coralColors = {
		Color3.fromRGB(255, 110, 140), Color3.fromRGB(255, 170, 60), Color3.fromRGB(170, 90, 230),
		Color3.fromRGB(80, 200, 220), Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 90, 90),
	}
	local function pick(list)
		return list[rng:NextInteger(1, #list)]
	end
	local function randomSpot(minR, maxR)
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(minR, maxR)
		return Vector3.new(math.cos(angle) * radius, -1, math.sin(angle) * radius)
	end

	-- 해초: 초록 블록을 위로 쌓기 (살짝 휘게)
	local function kelp(base, height)
		local green = if rng:NextNumber() < 0.5 then Color3.fromRGB(40, 150, 60) else Color3.fromRGB(70, 175, 70)
		for h = 0, height - 1 do
			local sway = math.sin(h * 0.6 + base.X) * 0.9
			part({ Name = "Kelp", Size = Vector3.new(1.2, 3, 1.2), Position = base + Vector3.new(sway, 1.5 + h * 3, 0), Color = if h % 2 == 0 then green else green:Lerp(Color3.new(1, 1, 1), 0.15), CanCollide = false, CanQuery = false, Parent = sea })
		end
	end
	-- 가지 산호
	local function branchCoral(base, color, size)
		part({ Name = "Coral", Size = Vector3.new(3, 3, 3) * size, Position = base + Vector3.new(0, 1.5 * size, 0), Color = color, CanQuery = false, Parent = sea })
		for _ = 1, rng:NextInteger(3, 5) do
			local dir = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
			local h = rng:NextNumber(4, 9) * size
			local tip = base + dir * 2 * size + Vector3.new(0, 3 * size + h / 2, 0)
			part({ Name = "Coral", Size = Vector3.new(1.4, h, 1.4) * Vector3.new(size, 1, size), Position = tip, Color = color, CanCollide = false, CanQuery = false, Parent = sea })
			part({ Name = "CoralTip", Size = Vector3.new(2, 1, 2) * size, Position = tip + Vector3.new(0, h / 2, 0), Color = color:Lerp(Color3.new(1, 1, 1), 0.3), CanCollide = false, CanQuery = false, Parent = sea })
		end
	end
	-- 둥근 뇌산호
	local function ballCoral(base, color, size)
		part({ Name = "BrainCoral", Shape = Enum.PartType.Ball, Size = Vector3.one * 5 * size, Position = base + Vector3.new(0, 2 * size, 0), Color = color, Mat = "Pebble", CanQuery = false, Parent = sea })
	end
	-- 부채 산호
	local function fanCoral(base, color, size)
		local yaw = rng:NextNumber(0, math.pi)
		for i = 0, 2 do
			part({ Name = "FanCoral", Size = Vector3.new(5 - i * 1.2, 1.6, 0.4) * size, CFrame = CFrame.new(base + Vector3.new(0, (1 + i * 1.6) * size, 0)) * CFrame.Angles(0, yaw, 0), Color = color, CanCollide = false, CanQuery = false, Parent = sea })
		end
	end
	-- 관 산호 (높이가 다른 기둥 몇 개)
	local function tubeCoral(base, color, size)
		for _ = 1, 4 do
			local h = rng:NextNumber(2, 6) * size
			part({ Name = "TubeCoral", Size = Vector3.new(1.2, h, 1.2) * Vector3.new(size, 1, size), Position = base + Vector3.new(rng:NextNumber(-2, 2), h / 2, rng:NextNumber(-2, 2)), Color = color, CanCollide = false, CanQuery = false, Parent = sea })
		end
	end
	local coralKinds = { branchCoral, ballCoral, fanCoral, tubeCoral }

	-- 산호초 무리 (여러 산호 + 해초가 한곳에 모여 있음)
	local function reef(center, count)
		for _ = 1, count do
			local offset = Vector3.new(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12))
			if rng:NextNumber() < 0.25 then
				kelp(center + offset, rng:NextInteger(4, 9))
			else
				pick(coralKinds)(center + offset, pick(coralColors), rng:NextNumber(0.7, 1.4))
			end
		end
	end

	-- 공기방울 바로 바깥: 빙 둘러 산호초 (기지 안에서 잘 보이게)
	for i = 0, 15 do
		local angle = i / 16 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local radius = Layout.DomeRadius + rng:NextNumber(14, 28)
		reef(Vector3.new(math.cos(angle) * radius, -1, math.sin(angle) * radius), rng:NextInteger(5, 8))
	end
	-- 더 먼 곳 산호초
	for _ = 1, 22 do
		reef(randomSpot(Layout.DomeRadius + 50, 330), rng:NextInteger(4, 8))
	end
	-- 해초 숲
	for _ = 1, 12 do
		local center = randomSpot(Layout.DomeRadius + 30, 320)
		for _ = 1, rng:NextInteger(5, 9) do
			kelp(center + Vector3.new(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10)), rng:NextInteger(6, 14))
		end
	end
	-- 바위
	for _ = 1, 30 do
		local base = randomSpot(Layout.DomeRadius + 15, 340)
		local size = rng:NextNumber(4, 14)
		part({ Name = "Rock", Size = Vector3.new(size, size * 0.6, size * 0.8), Position = base + Vector3.new(0, size * 0.3, 0), Color = pick({ Color3.fromRGB(110, 115, 120), Color3.fromRGB(95, 100, 110), Color3.fromRGB(130, 125, 115) }), Orientation = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(0, 90), rng:NextNumber(-12, 12)), Mat = "Rock", CanQuery = false, Parent = sea })
		-- 바위 위 이끼
		if rng:NextNumber() < 0.5 then
			part({ Name = "Moss", Size = Vector3.new(size * 0.7, 0.6, size * 0.5), Position = base + Vector3.new(0, size * 0.6, 0), Color = Color3.fromRGB(70, 130, 70), Mat = "Grass", CanCollide = false, CanQuery = false, Parent = sea })
		end
	end
	-- 큰 바위 아치
	for i = 1, 3 do
		local angle = i * 2.1
		local base = Vector3.new(math.cos(angle) * 260, -1, math.sin(angle) * 260)
		local cf = CFrame.new(base) * CFrame.Angles(0, angle, 0)
		local stone = Color3.fromRGB(105, 110, 120)
		part({ Name = "Arch", Size = Vector3.new(8, 30, 8), CFrame = cf * CFrame.new(-14, 15, 0), Color = stone, Mat = "Rock", CanQuery = false, Parent = sea })
		part({ Name = "Arch", Size = Vector3.new(8, 30, 8), CFrame = cf * CFrame.new(14, 15, 0), Color = stone, Mat = "Rock", CanQuery = false, Parent = sea })
		part({ Name = "Arch", Size = Vector3.new(38, 7, 9), CFrame = cf * CFrame.new(0, 32, 0), Color = stone, Mat = "Rock", CanQuery = false, Parent = sea })
		branchCoral(base + cf.RightVector * 14 + Vector3.new(0, 35.5, 0), pick(coralColors), 0.8)
	end
	-- 불가사리와 조개 (모래 위 작은 장식)
	for _ = 1, 40 do
		local base = randomSpot(Layout.DomeRadius + 6, 260)
		if rng:NextNumber() < 0.6 then
			local color = pick({ Color3.fromRGB(255, 120, 60), Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 200, 70) })
			local yaw = rng:NextNumber(0, math.pi)
			part({ Name = "Starfish", Size = Vector3.new(3, 0.4, 0.8), CFrame = CFrame.new(base + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, yaw, 0), Color = color, CanCollide = false, CanQuery = false, Parent = sea })
			part({ Name = "Starfish", Size = Vector3.new(3, 0.4, 0.8), CFrame = CFrame.new(base + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, yaw + math.rad(72), 0), Color = color, CanCollide = false, CanQuery = false, Parent = sea })
			part({ Name = "Starfish", Size = Vector3.new(3, 0.4, 0.8), CFrame = CFrame.new(base + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, yaw + math.rad(144), 0), Color = color, CanCollide = false, CanQuery = false, Parent = sea })
		else
			part({ Name = "Shell", Size = Vector3.new(1.6, 0.8, 1.4), Position = base + Vector3.new(0, 0.4, 0), Color = Color3.fromRGB(250, 235, 220), Mat = "Marble", CanCollide = false, CanQuery = false, Parent = sea })
		end
	end
	-- 모래 언덕
	for _ = 1, 14 do
		local base = randomSpot(Layout.DomeRadius + 40, 380)
		local w = rng:NextNumber(20, 50)
		part({ Name = "Dune", Size = Vector3.new(w, rng:NextNumber(2, 5), w * 0.6), Position = base, Orientation = Vector3.new(0, rng:NextNumber(0, 180), 0), Color = SAND:Lerp(Color3.fromRGB(200, 180, 130), rng:NextNumber(0, 0.5)), Mat = "Sand", CanQuery = false, Parent = sea })
	end
end

-------------------------------------------------------------------------------
-- 공기방울 돔 (투명 판으로 만든 반구) + 투명 벽
-------------------------------------------------------------------------------
local function buildDome()
	local dome = Instance.new("Folder")
	dome.Name = "AirBubble"
	dome.Parent = mapFolder
	local R = Layout.DomeRadius
	local LON = 28
	local bands = { 0, 12, 24, 36, 48, 60, 72, 84 }
	for b = 1, #bands - 1 do
		local e0, e1 = math.rad(bands[b]), math.rad(bands[b + 1])
		local mid = (e0 + e1) / 2
		local height = R * (e1 - e0) * 1.04
		local width = 2 * math.pi * R * math.cos(mid) / LON * 1.06
		for i = 0, LON - 1 do
			local a = (i + 0.5) / LON * math.pi * 2
			local pos = Vector3.new(math.cos(a) * math.cos(mid) * R, math.sin(mid) * R, math.sin(a) * math.cos(mid) * R)
			local p = part({
				Name = "Bubble",
				Size = Vector3.new(width, height, 0.4),
				CFrame = CFrame.lookAt(pos, Vector3.zero),
				Color = Color3.fromRGB(175, 230, 255),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.82,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = dome,
			})
			p:SetAttribute("NoLego", true)
		end
	end
	-- 꼭대기 뚜껑
	local capRadius = R * math.cos(math.rad(84))
	local cap = part({ Name = "BubbleTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, capRadius * 2.1, capRadius * 2.1), CFrame = CFrame.new(0, R * math.sin(math.rad(84)) + 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(175, 230, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0.82, CanCollide = false, CanQuery = false, CastShadow = false, Parent = dome })
	cap:SetAttribute("NoLego", true)

	-- 돔 아래 테두리 (하얀 고리) + 기지 밖으로 못 나가는 투명 벽
	local seg = 32
	for i = 0, seg - 1 do
		local a = (i + 0.5) / seg * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local len = 2 * math.pi * R / seg + 1
		part({ Name = "BubbleRim", Size = Vector3.new(len, 2, 3), CFrame = CFrame.lookAt(dir * R + Vector3.new(0, 0, 0), Vector3.new(0, 0, 0)), Color = Color3.fromRGB(225, 232, 240), Material = Enum.Material.Metal, Parent = dome })
		local wlen = 2 * math.pi * Layout.WalkRadius / seg + 1
		part({ Name = "InvisibleWall", Size = Vector3.new(wlen, 120, 1), CFrame = CFrame.lookAt(dir * Layout.WalkRadius + Vector3.new(0, 60, 0), Vector3.new(0, 60, 0)), Transparency = 1, CanQuery = false, Parent = dome })
	end
end

-------------------------------------------------------------------------------
-- 기지 바닥 (가운데 구멍만 비움) + 나무 길 + 구멍 둘레 산호초 낚시터
-------------------------------------------------------------------------------
local FLOOR_A = Color3.fromRGB(226, 208, 166)
local FLOOR_B = Color3.fromRGB(214, 195, 152)
local WOOD = Color3.fromRGB(150, 98, 60)
local WOOD_DARK = Color3.fromRGB(110, 70, 42)
local ROPE = Color3.fromRGB(205, 180, 130)

-- 바닥 위에 까는 나무 판자 길 (from -> to, 폭 width)
local function boardwalk(hub, from: Vector3, to: Vector3, width: number)
	local d = to - from
	local len = d.Magnitude
	local n = math.max(1, math.floor(len / 2.2))
	local cf = CFrame.lookAt(from, to)
	for i = 0, n - 1 do
		local plank = part({
			Name = "Boardwalk",
			Size = Vector3.new(width, 0.3, len / n - 0.25),
			CFrame = cf * CFrame.new(0, 0, -(i + 0.5) * len / n) + Vector3.new(0, 0.15, 0),
			Color = if i % 3 == 0 then WOOD_DARK else WOOD,
			Mat = "WoodPlanks",
			CanCollide = false,
			Parent = hub,
		})
		plank.CFrame = plank.CFrame * CFrame.Angles(0, 0, math.rad((i % 2) * 0.6 - 0.3))
	end
	-- 양옆 테두리 통나무
	for _, side in { -1, 1 } do
		part({ Name = "BoardwalkEdge", Size = Vector3.new(0.5, 0.45, len), CFrame = cf * CFrame.new(side * (width / 2 + 0.25), 0, -len / 2) + Vector3.new(0, 0.22, 0), Color = WOOD_DARK, Mat = "Wood", CanCollide = false, Parent = hub })
	end
end

local function buildFloor(hub)
	local R = Layout.WalkRadius + 4
	local hc = Layout.HoleCenter
	local hh = Layout.HoleHalf
	local step = 10
	local z = -120
	local row = 0
	while z < 120 do
		local z0, z1 = z, z + step
		local zm = (z0 + z1) / 2
		local half = math.sqrt(math.max(0, R * R - zm * zm))
		half = math.floor(half / 2) * 2
		local color = if row % 2 == 0 then FLOOR_A else FLOOR_B
		if half > 2 then
			local overlapsHole = z1 > hc.Z - hh and z0 < hc.Z + hh
			if overlapsHole then
				local leftW = (hc.X - hh) - (-half)
				local rightW = half - (hc.X + hh)
				part({ Name = "Floor", Size = Vector3.new(leftW, 2, z1 - z0), Position = Vector3.new(-half + leftW / 2, -1, zm), Color = color, Mat = "Sandstone", Parent = hub })
				part({ Name = "Floor", Size = Vector3.new(rightW, 2, z1 - z0), Position = Vector3.new(hc.X + hh + rightW / 2, -1, zm), Color = color, Mat = "Sandstone", Parent = hub })
			else
				part({ Name = "Floor", Size = Vector3.new(half * 2, 2, z1 - z0), Position = Vector3.new(0, -1, zm), Color = color, Mat = "Sandstone", Parent = hub })
			end
		end
		z = z1
		row += 1
	end

	local rng = Random.new(23)
	local zh = Layout.ZoneHalf
	local band = zh - hh

	-- 낚시터 바닥: 고운 모래 (구멍 둘레 넓게)
	local zoneSand = Color3.fromRGB(244, 228, 186)
	for _, side in { -1, 1 } do
		part({ Name = "ThrowZone", Size = Vector3.new(zh * 2, 0.2, band), Position = hc + Vector3.new(0, 0.1, side * (hh + band / 2)), Color = zoneSand, Mat = "Sand", CanCollide = false, Parent = hub })
		part({ Name = "ThrowZone", Size = Vector3.new(band, 0.2, hh * 2), Position = hc + Vector3.new(side * (hh + band / 2), 0.1, 0), Color = zoneSand, Mat = "Sand", CanCollide = false, Parent = hub })
	end
	-- 낚시터 테두리: 낮은 통나무 (걸려 넘어지지 않게 통과 가능)
	for _, side in { -1, 1 } do
		part({ Name = "ZoneEdge", Size = Vector3.new(zh * 2 + 1, 0.5, 1), Position = hc + Vector3.new(0, 0.25, side * (zh + 0.5)), Color = WOOD_DARK, Mat = "Wood", CanCollide = false, Parent = hub })
		part({ Name = "ZoneEdge", Size = Vector3.new(1, 0.5, zh * 2 + 1), Position = hc + Vector3.new(side * (zh + 0.5), 0.25, 0), Color = WOOD_DARK, Mat = "Wood", CanCollide = false, Parent = hub })
	end

	-- 산호초 장식 (모서리 4곳 + 변 가운데 바깥쪽, 걷는 데 방해 안 되게 통과 가능)
	local coralColors = { Color3.fromRGB(255, 110, 140), Color3.fromRGB(255, 170, 60), Color3.fromRGB(170, 90, 230), Color3.fromRGB(80, 200, 220), Color3.fromRGB(255, 220, 90) }
	local function deco(props)
		props.CanCollide = false
		props.CanQuery = false
		props.Parent = hub
		return part(props)
	end
	local function coralClump(center: Vector3, scale: number)
		for _ = 1, 5 do
			local color = coralColors[rng:NextInteger(1, #coralColors)]
			local base = center + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)) * scale
			local kind = rng:NextInteger(1, 3)
			if kind == 1 then
				-- 가지 산호
				for _ = 1, 3 do
					local h = rng:NextNumber(2, 5) * scale
					local tilt = CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4))
					local cf = CFrame.new(base) * tilt * CFrame.new(0, h / 2, 0)
					deco({ Name = "Coral", Size = Vector3.new(0.8, h, 0.8) * Vector3.new(scale, 1, scale), CFrame = cf, Color = color })
					deco({ Name = "CoralTip", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.2 * scale, CFrame = cf * CFrame.new(0, h / 2, 0), Color = color:Lerp(Color3.new(1, 1, 1), 0.35) })
				end
			elseif kind == 2 then
				deco({ Name = "BrainCoral", Shape = Enum.PartType.Ball, Size = Vector3.one * 3 * scale, Position = base + Vector3.new(0, 0.9 * scale, 0), Color = color, Mat = "Pebble" })
			else
				local yaw = rng:NextNumber(0, math.pi)
				for i = 0, 2 do
					deco({ Name = "FanCoral", Size = Vector3.new(3.4 - i * 0.9, 1.1, 0.3) * scale, CFrame = CFrame.new(base + Vector3.new(0, (0.6 + i * 1.1) * scale, 0)) * CFrame.Angles(0, yaw, 0), Color = color })
				end
			end
		end
		-- 해초 몇 줄기
		for _ = 1, 2 do
			local base = center + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)) * scale
			for h = 0, rng:NextInteger(2, 4) do
				deco({ Name = "Kelp", Size = Vector3.new(0.8, 2, 0.8), Position = base + Vector3.new(math.sin(h * 0.8) * 0.5, 1 + h * 2, 0), Color = if h % 2 == 0 then Color3.fromRGB(50, 160, 70) else Color3.fromRGB(80, 185, 80) })
			end
		end
		-- 바위
		deco({ Name = "ReefRock", Size = Vector3.new(3, 1.6, 2.4) * scale, CFrame = CFrame.new(center + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0.15), Color = Color3.fromRGB(125, 120, 112), Mat = "Rock" })
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			coralClump(hc + Vector3.new(sx * (zh - 3), 0, sz * (zh - 3)), 1)
			coralClump(hc + Vector3.new(sx * (zh + 5), 0, sz * (zh + 5)), 1.3)
		end
		coralClump(hc + Vector3.new(sx * (zh + 5), 0, 0), 1.1)
	end
	-- 모래 위 조개, 불가사리, 작은 돌
	for _ = 1, 40 do
		local x = rng:NextNumber(-zh + 1, zh - 1)
		local zz = rng:NextNumber(-zh + 1, zh - 1)
		if math.abs(x) > hh + 2 or math.abs(zz) > hh + 2 then
			local pos = hc + Vector3.new(x, 0.25, zz)
			local r = rng:NextNumber()
			if r < 0.35 then
				local color = ({ Color3.fromRGB(255, 120, 60), Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 200, 70) })[rng:NextInteger(1, 3)]
				local yaw = rng:NextNumber(0, math.pi)
				for k = 0, 2 do
					deco({ Name = "Starfish", Size = Vector3.new(2, 0.25, 0.5), CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw + math.rad(60 * k), 0), Color = color })
				end
			elseif r < 0.7 then
				deco({ Name = "Shell", Size = Vector3.new(1, 0.5, 0.9), CFrame = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = Color3.fromRGB(250, 232, 215), Mat = "Marble" })
			else
				deco({ Name = "Pebble", Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(0.5, 1), Position = pos, Color = Color3.fromRGB(150, 145, 135), Mat = "Slate" })
			end
		end
	end

	-- 구멍 난간: 나무 기둥 + 밧줄, 모서리에 등불
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			local offset = -hh + i * (hh * 2 / 5)
			deco({ Name = "RailPost", Size = Vector3.new(0.9, 3, 0.9), Position = hc + Vector3.new(offset, 1.5, side * (hh + 0.5)), Color = WOOD_DARK, Mat = "Wood" }).CanCollide = true
			deco({ Name = "RailPost", Size = Vector3.new(0.9, 3, 0.9), Position = hc + Vector3.new(side * (hh + 0.5), 1.5, offset), Color = WOOD_DARK, Mat = "Wood" }).CanCollide = true
		end
		for _, y in { 1.4, 2.6 } do
			deco({ Name = "Rope", Size = Vector3.new(hh * 2 + 1, 0.3, 0.3), Position = hc + Vector3.new(0, y, side * (hh + 0.5)), Color = ROPE, Mat = "Fabric" })
			deco({ Name = "Rope", Size = Vector3.new(0.3, 0.3, hh * 2 + 1), Position = hc + Vector3.new(side * (hh + 0.5), y, 0), Color = ROPE, Mat = "Fabric" })
		end
		-- 사람이 구멍 쪽으로 못 넘어가게 투명 벽
		part({ Name = "RailWall", Size = Vector3.new(hh * 2 + 2, 3, 1), Position = hc + Vector3.new(0, 1.5, side * (hh + 0.5)), Transparency = 1, CanQuery = false, Parent = hub })
		part({ Name = "RailWall", Size = Vector3.new(1, 3, hh * 2 + 2), Position = hc + Vector3.new(side * (hh + 0.5), 1.5, 0), Transparency = 1, CanQuery = false, Parent = hub })
		for _, side2 in { -1, 1 } do
			local corner = hc + Vector3.new(side * (hh + 0.5), 0, side2 * (hh + 0.5))
			deco({ Name = "LanternPost", Size = Vector3.new(1.1, 4.4, 1.1), Position = corner + Vector3.new(0, 2.2, 0), Color = WOOD_DARK, Mat = "Wood" })
			local lamp = deco({ Name = "Lantern", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, Position = corner + Vector3.new(0, 5, 0), Color = Color3.fromRGB(255, 210, 120), Material = Enum.Material.Neon })
			lamp:SetAttribute("NoLego", true)
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 200, 120)
			light.Range = 16
			light.Brightness = 1.2
			light.Parent = lamp
		end
	end
	-- 사람이 구멍에 빠지지 않게 투명 뚜껑
	part({ Name = "HoleCover", Size = Vector3.new(hh * 2, 1, hh * 2), Position = hc + Vector3.new(0, -0.5, 0), Transparency = 1, CanQuery = false, Parent = hub })
	-- 물 표면
	local water = part({ Name = "WaterSurface", Size = Vector3.new(hh * 2, 0.4, hh * 2), Position = hc + Vector3.new(0, -1.6, 0), Color = Color3.fromRGB(40, 150, 220), Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false, CanQuery = false, CastShadow = false, Parent = hub })
	water:SetAttribute("NoLego", true)

	-- 나무 길: 스폰 -> 낚시터, 낚시터 -> 수족관 줄, 수족관 줄 앞 가로 길
	boardwalk(hub, Vector3.new(hc.X, 0, Layout.Spawn.Z - 7), Vector3.new(hc.X, 0, hc.Z + zh + 1), 6)
	boardwalk(hub, Vector3.new(hc.X, 0, hc.Z - zh - 1), Vector3.new(hc.X, 0, -19), 6)
	boardwalk(hub, Vector3.new(-Layout.TankSpacing * 2 - 14, 0, -21), Vector3.new(Layout.TankSpacing * 2 + 14, 0, -21), 4)
end

-------------------------------------------------------------------------------
-- 깊은 구멍 (바이옴마다 벽 색, 장식이 다름)
-------------------------------------------------------------------------------
local WALL_MATERIAL = {
	Reef = "Rock",
	Kelp = "Slate",
	Wreck = "WoodPlanks",
	Ice = "Glacier",
	Glow = "Rock",
	Abyss = "Basalt",
	Lava = "CrackedLava",
	Ruins = "Marble",
}
local DECOR_MATERIAL = {
	Reef = "Pebble",
	Kelp = "Grass",
	Wreck = "Wood",
	Ice = "Ice",
	Glow = "Slate",
	Abyss = "Basalt",
	Lava = "Basalt",
	Ruins = "Brick",
}

local function buildShaft()
	local shaft = Instance.new("Folder")
	shaft.Name = "Shaft"
	shaft.Parent = mapFolder
	local hc = Layout.HoleCenter
	local hh = Layout.HoleHalf
	local t = Layout.ShaftWall
	local outer = hh * 2 + t * 2
	local rng = Random.new(11)

	for _, biome in Biomes.List do
		local top = -math.max(2, biome.Start)
		local bottom = -biome.End
		local h = top - bottom
		local y = (top + bottom) / 2
		local walls = {
			part({ Name = biome.Id .. "Wall", Size = Vector3.new(outer, h, t), Position = Vector3.new(hc.X, y, hc.Z - hh - t / 2), Color = biome.Wall, Parent = shaft }),
			part({ Name = biome.Id .. "Wall", Size = Vector3.new(outer, h, t), Position = Vector3.new(hc.X, y, hc.Z + hh + t / 2), Color = biome.Wall, Parent = shaft }),
			part({ Name = biome.Id .. "Wall", Size = Vector3.new(t, h, hh * 2), Position = Vector3.new(hc.X - hh - t / 2, y, hc.Z), Color = biome.Wall, Parent = shaft }),
			part({ Name = biome.Id .. "Wall", Size = Vector3.new(t, h, hh * 2), Position = Vector3.new(hc.X + hh + t / 2, y, hc.Z), Color = biome.Wall, Parent = shaft }),
		}

		-- 바이옴마다 벽 재질 (바위, 나무 난파선, 얼음, 용암...)
		local wallMat = WALL_MATERIAL[biome.Id] or "Rock"
		for _, w in walls do
			w:SetAttribute("Mat", wallMat)
		end

		-- 벽 장식 (벽에서 튀어나온 블록)
		local count = math.floor(h / 6)
		for i = 1, count do
			local color = biome.Decor[rng:NextInteger(1, #biome.Decor)]
			local size = Vector3.new(rng:NextNumber(1, 3), rng:NextNumber(1, 4), rng:NextNumber(1, 3))
			local dy = rng:NextNumber(bottom + 2, top - 2)
			local along = rng:NextNumber(-hh + 2, hh - 2)
			local side = rng:NextInteger(1, 4)
			local pos
			if side == 1 then
				pos = Vector3.new(hc.X + along, dy, hc.Z - hh + size.Z / 2 - 0.3)
			elseif side == 2 then
				pos = Vector3.new(hc.X + along, dy, hc.Z + hh - size.Z / 2 + 0.3)
			elseif side == 3 then
				pos = Vector3.new(hc.X - hh + size.X / 2 - 0.3, dy, hc.Z + along)
			else
				pos = Vector3.new(hc.X + hh - size.X / 2 + 0.3, dy, hc.Z + along)
			end
			local deco = part({ Name = "Decor", Size = size, Position = pos, Color = color, Mat = DECOR_MATERIAL[biome.Id], CanCollide = false, CanQuery = false, Parent = shaft })
			if biome.Glow and i % 3 == 0 then
				deco.Material = Enum.Material.Neon
				deco:SetAttribute("NoLego", true)
				local light = Instance.new("PointLight")
				light.Color = color
				light.Range = 14
				light.Brightness = 1.5
				light.Parent = deco
			end
		end
	end
	-- 바닥
	part({ Name = "ShaftBottom", Size = Vector3.new(outer, 4, outer), Position = Vector3.new(hc.X, -Biomes.MaxDepth - 2, hc.Z), Color = Color3.fromRGB(40, 40, 50), Mat = "Basalt", Parent = shaft })
end

-------------------------------------------------------------------------------
-- 수족관 5개 + 개인 운동기구 + 미끼 상점 + 스폰
-------------------------------------------------------------------------------
local function buildTank(hub, i)
	local size = Layout.TankSize
	local half = size / 2
	local x = -Layout.TankSpacing * (Layout.TankCount - 1) / 2 + (i - 1) * Layout.TankSpacing
	local z = Layout.TankZ
	local H = Layout.TankHeight
	local model = Instance.new("Model")
	model.Name = "Tank" .. i
	model.Parent = hub

	local frameColor = Color3.fromRGB(70, 110, 150)
	part({ Name = "TankBase", Size = Vector3.new(size + 1, 1, size + 1), Position = Vector3.new(x, 0.5, z), Color = Color3.fromRGB(120, 80, 50), Mat = "WoodPlanks", Parent = model })
	part({ Name = "TankSand", Size = Vector3.new(size - 1, 0.6, size - 1), Position = Vector3.new(x, 1.3, z), Color = SAND, Mat = "Sand", Parent = model })
	-- 유리벽
	local glass = Color3.fromRGB(190, 235, 255)
	local walls = {
		{ Vector3.new(size, H, 0.6), Vector3.new(x, 1 + H / 2, z - half) },
		{ Vector3.new(size, H, 0.6), Vector3.new(x, 1 + H / 2, z + half) },
		{ Vector3.new(0.6, H, size), Vector3.new(x - half, 1 + H / 2, z) },
		{ Vector3.new(0.6, H, size), Vector3.new(x + half, 1 + H / 2, z) },
	}
	for _, w in walls do
		local p = part({ Name = "Glass", Size = w[1], Position = w[2], Color = glass, Material = Enum.Material.SmoothPlastic, Transparency = 0.7, CanQuery = false, CastShadow = false, Parent = model })
		p:SetAttribute("NoLego", true)
	end
	-- 위 테두리
	for _, side in { -1, 1 } do
		part({ Name = "Rim", Size = Vector3.new(size + 1, 0.8, 1), Position = Vector3.new(x, 1 + H + 0.4, z + side * half), Color = frameColor, Mat = "Metal", Parent = model })
		part({ Name = "Rim", Size = Vector3.new(1, 0.8, size + 1), Position = Vector3.new(x + side * half, 1 + H + 0.4, z), Color = frameColor, Mat = "Metal", Parent = model })
	end
	-- 물 (클릭하면 들고 있는 물고기를 넣는다)
	local water = part({ Name = "TankWater", Size = Vector3.new(size - 0.8, H - 1, size - 0.8), Position = Vector3.new(x, 1.6 + (H - 1) / 2, z), Color = Color3.fromRGB(60, 170, 230), Material = Enum.Material.SmoothPlastic, Transparency = 0.78, CanCollide = false, CastShadow = false, Parent = model })
	water:SetAttribute("NoLego", true)
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 80
	click.Parent = water
	-- 수족관 안 장식 (해초, 바위)
	for _, d in { { -8, -8 }, { 8, -7 }, { -7, 7 } } do
		for h = 0, 2 do
			part({ Name = "TankKelp", Size = Vector3.new(0.8, 1.6, 0.8), Position = Vector3.new(x + d[1], 2.4 + h * 1.6, z + d[2]), Color = Color3.fromRGB(50, 170, 70), CanCollide = false, CanQuery = false, Parent = model })
		end
	end
	part({ Name = "TankRock", Size = Vector3.new(3, 1.6, 2.4), Position = Vector3.new(x + 7, 2.4, z + 7), Color = Color3.fromRGB(120, 120, 125), Mat = "Rock", CanCollide = false, CanQuery = false, Parent = model })

	-- 수족관 위 이름표 (주인 이름만, 빈 수족관이면 숨김)
	local nameAnchor = part({ Name = "NameAnchor", Size = Vector3.new(1, 1, 1), Position = Vector3.new(x, H + 9, z), Transparency = 1, CanCollide = false, CanQuery = false, Parent = model })
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 28)
	billboard.MaxDistance = 200
	billboard.Enabled = false
	billboard.Parent = nameAnchor
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.fromScale(1, 1)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.3
	nameLabel.Text = ""
	nameLabel.Parent = billboard
	-- 수족관 앞 작은 팻말
	-- 수족관 용량 업그레이드 버튼 (나무 팻말 + 동그란 버튼, 수족관 앞쪽 길가)
	local bp = Vector3.new(x + 8, 0, z + half + 16)
	local woodLight = Color3.fromRGB(176, 120, 72)
	local woodDark = Color3.fromRGB(110, 70, 42)
	for _, dx in { -2.6, 2.6 } do
		part({ Name = "UpgradePost", Size = Vector3.new(0.8, 5.2, 0.8), Position = bp + Vector3.new(dx, 2.6, 0), Color = woodDark, Mat = "Wood", Parent = model })
	end
	local board = part({ Name = "UpgradeBoard", Size = Vector3.new(6.6, 3, 0.5), CFrame = CFrame.new(bp + Vector3.new(0, 4.1, 0.2)) * CFrame.Angles(math.rad(-12), 0, 0), Color = woodLight, Mat = "WoodPlanks", Parent = model })
	local boardGui = textGui(board, Enum.NormalId.Back, Vector2.new(420, 190), "")
	boardGui.Text.Font = Enum.Font.FredokaOne
	boardGui.Text.TextColor3 = Color3.fromRGB(255, 245, 220)
	boardGui.Text.TextStrokeColor3 = Color3.fromRGB(70, 40, 20)
	boardGui.Text.TextStrokeTransparency = 0
	-- 버튼 받침 + 동그란 버튼
	part({ Name = "ButtonStand", Size = Vector3.new(2.4, 2.4, 2.4), Position = bp + Vector3.new(0, 1.2, 2.4), Color = woodDark, Mat = "WoodPlanks", Parent = model })
	local button = part({ Name = "UpgradeButton", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2, 2), CFrame = CFrame.new(bp + Vector3.new(0, 2.7, 2.4)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(75, 190, 90), Parent = model })
	part({ Name = "ButtonRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.5, 2.5), CFrame = CFrame.new(bp + Vector3.new(0, 2.5, 2.4)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 220, 170), Mat = "Wood", Parent = model })
	local buttonPrompt = prompt(button, "TankUpgradePrompt", "누르기", "수족관 확장")
	buttonPrompt.MaxActivationDistance = 10
	local buttonClick = Instance.new("ClickDetector")
	buttonClick.MaxActivationDistance = 30
	buttonClick.Parent = button

	-- 개인 운동기구 (앞 왼쪽): 둘레 원 안에 들어가면 자동으로 운동
	local equipCenter = Vector3.new(x - 6, 0, z + half + 9)
	local equipFolder = Instance.new("Folder")
	equipFolder.Name = "Equipment"
	equipFolder.Parent = model
	local zoneDisc = part({ Name = "TrainZone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, Gym.ZoneRadius * 2, Gym.ZoneRadius * 2), CFrame = CFrame.new(equipCenter + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 150, 60), Material = Enum.Material.SmoothPlastic, Transparency = 0.55, CanCollide = false, CanQuery = false, CastShadow = false, Parent = model })
	zoneDisc:SetAttribute("NoLego", true)
	-- 운동기구 위 작은 글씨 (경험치 몇씩 주는지)
	local infoAnchor = part({ Name = "EquipInfo", Size = Vector3.new(1, 1, 1), Position = equipCenter + Vector3.new(0, 9, 0), Transparency = 1, CanCollide = false, CanQuery = false, Parent = model })
	local infoGui = Instance.new("BillboardGui")
	infoGui.Size = UDim2.fromOffset(130, 26)
	infoGui.MaxDistance = 70
	infoGui.Parent = infoAnchor
	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.fromScale(1, 1)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Font = Enum.Font.BuilderSansBold
	infoLabel.TextScaled = true
	infoLabel.TextColor3 = Color3.fromRGB(255, 220, 120)
	infoLabel.TextStrokeTransparency = 0.4
	infoLabel.Text = ""
	infoLabel.Parent = infoGui

	-- 동그란 업그레이드 발판 (앞 오른쪽): 주인이 밟으면 화면에 업그레이드 창
	local padPos = Vector3.new(x + 8, 0, equipCenter.Z)
	local pad = part({ Name = "UpgradePad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 7, 7), CFrame = CFrame.new(padPos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(75, 190, 110), CanCollide = false, Parent = model })
	part({ Name = "UpgradePadRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8, 8), CFrame = CFrame.new(padPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 245, 250), CanCollide = false, Parent = model })
	CollectionService:AddTag(pad, "UpgradePad")

	local fishFolder = Instance.new("Folder")
	fishFolder.Name = "Fish"
	fishFolder.Parent = model

	local plot = {
		Index = i,
		Model = model,
		Water = water,
		NameLabel = nameLabel,
		UpgradeBoard = board,
		UpgradeButton = button,
		EquipFolder = equipFolder,
		EquipBase = CFrame.new(equipCenter) * CFrame.Angles(0, math.rad(180), 0),
		EquipCenter = equipCenter,
		EquipInfo = infoLabel,
		UpgradePad = pad,
		FishFolder = fishFolder,
		Center = Vector3.new(x, 1.6, z),
		Size = size,
		WaterHeight = H - 1,
		Owner = nil,
	}
	plots[i] = plot
	local function pressUpgrade(player)
		-- 버튼이 쏙 눌렸다 올라옴
		button.CFrame = CFrame.new(bp + Vector3.new(0, 2.55, 2.4)) * CFrame.Angles(0, 0, math.rad(90))
		task.delay(0.15, function()
			button.CFrame = CFrame.new(bp + Vector3.new(0, 2.7, 2.4)) * CFrame.Angles(0, 0, math.rad(90))
		end)
		for _, callback in tankUpgradeCallbacks do
			task.spawn(callback, player, plot)
		end
	end
	buttonPrompt.Triggered:Connect(pressUpgrade)
	buttonClick.MouseClick:Connect(pressUpgrade)
	click.MouseClick:Connect(function(player)
		for _, callback in plotClickCallbacks do
			task.spawn(callback, player, plot)
		end
	end)
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = mapFolder

	buildFloor(hub)

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Layout.Spawn + Vector3.new(0, 0.5, 0)
	spawn.Color = Color3.fromRGB(13, 105, 172)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = hub

	-- 수족관 줄 바로 앞: 미끼 상점 + 물고기 판매 상점 (나무 노점, 줄무늬 천막, 간판 없이 글씨만)
	local function stand(name, sp, awningColor, title, titleColor, promptName, objectText, decorate)
		local shop = Instance.new("Model")
		shop.Name = name
		shop.Parent = hub
		local wood = Color3.fromRGB(165, 108, 64)
		local woodDark = Color3.fromRGB(105, 66, 40)
		local function add(props)
			props.Parent = shop
			return part(props)
		end
		-- 나무 바닥
		add({ Name = "Deck", Size = Vector3.new(17, 0.4, 11), Position = sp + Vector3.new(0, 0.2, -6), Color = woodDark, Mat = "WoodPlanks" })
		-- 계산대
		add({ Name = "Counter", Size = Vector3.new(14, 3.2, 2.8), Position = sp + Vector3.new(0, 2, -3.6), Color = wood, Mat = "WoodPlanks" })
		add({ Name = "CounterTop", Size = Vector3.new(15, 0.4, 3.4), Position = sp + Vector3.new(0, 3.8, -3.6), Color = Color3.fromRGB(196, 140, 90), Mat = "Wood" })
		-- 뒤 선반
		add({ Name = "Shelf", Size = Vector3.new(14, 7, 0.8), Position = sp + Vector3.new(0, 3.9, -10.6), Color = woodDark, Mat = "WoodPlanks" })
		for _, y in { 2.6, 4.8 } do
			add({ Name = "ShelfBoard", Size = Vector3.new(13.6, 0.3, 1.6), Position = sp + Vector3.new(0, y, -9.8), Color = wood, Mat = "Wood" })
		end
		-- 기둥 4개
		for _, dx in { -7.2, 7.2 } do
			for _, dz in { -2.2, -10.4 } do
				add({ Name = "Post", Size = Vector3.new(0.9, 10, 0.9), Position = sp + Vector3.new(dx, 5, dz), Color = woodDark, Mat = "Wood" })
			end
		end
		-- 줄무늬 천막 (앞으로 기울어짐) + 앞쪽 물결 장식
		local stripes = 8
		for i = 0, stripes - 1 do
			local w = 17 / stripes
			add({ Name = "Awning", Size = Vector3.new(w, 0.3, 10), CFrame = CFrame.new(sp + Vector3.new(-8.5 + w * (i + 0.5), 10.3, -6.2)) * CFrame.Angles(math.rad(14), 0, 0), Color = if i % 2 == 0 then awningColor else Color3.fromRGB(250, 246, 236), Mat = "Fabric" })
			add({ Name = "Valance", Size = Vector3.new(w - 0.1, 0.9, 0.2), Position = sp + Vector3.new(-8.5 + w * (i + 0.5), 8.6, -1.2), Color = if i % 2 == 0 then awningColor else Color3.fromRGB(250, 246, 236), Mat = "Fabric", CanCollide = false })
		end
		-- 양옆 등불
		for _, dx in { -7.2, 7.2 } do
			add({ Name = "LanternHook", Size = Vector3.new(0.2, 1, 0.2), Position = sp + Vector3.new(dx, 7.6, -1.6), Color = Color3.fromRGB(60, 60, 60), Mat = "Metal", CanCollide = false })
			local lamp = add({ Name = "Lantern", Size = Vector3.new(0.9, 1.2, 0.9), Position = sp + Vector3.new(dx, 6.6, -1.6), Color = Color3.fromRGB(255, 205, 120), Material = Enum.Material.Neon, CanCollide = false })
			lamp:SetAttribute("NoLego", true)
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 200, 130)
			light.Range = 14
			light.Brightness = 1
			light.Parent = lamp
		end
		-- 글씨만 (간판 판자 없이 천막 위에 떠 있는 글씨)
		local holder = add({ Name = "Title", Size = Vector3.new(16, 3.4, 0.2), Position = sp + Vector3.new(0, 13.4, -2.6), Transparency = 1, CanCollide = false, CanQuery = false })
		holder:SetAttribute("NoLego", true)
		local gui = textGui(holder, Enum.NormalId.Back, Vector2.new(640, 136), title)
		gui.LightInfluence = 0
		gui.Text.Font = Enum.Font.FredokaOne
		gui.Text.TextColor3 = titleColor
		gui.Text.TextStrokeColor3 = Color3.fromRGB(40, 25, 15)
		gui.Text.TextStrokeTransparency = 0
		decorate(add, sp, wood, woodDark)
		prompt(add({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = sp + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false }), promptName, "열기", objectText)
	end

	-- 나무 통 (테두리 쇠띠)
	local function barrel(add, pos, top)
		add({ Name = "Barrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.4, 2.4), CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(140, 90, 52), Mat = "Wood" })
		for _, y in { 0.5, 2.5 } do
			add({ Name = "Hoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 2.5, 2.5), CFrame = CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(80, 80, 85), Mat = "Metal", CanCollide = false })
		end
		if top then
			add({ Name = "BarrelTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.2, 2.2), CFrame = CFrame.new(pos + Vector3.new(0, 3.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = top, CanCollide = false })
		end
	end
	local function crate(add, pos, size, yaw)
		add({ Name = "Crate", Size = Vector3.one * size, CFrame = CFrame.new(pos + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, yaw or 0, 0), Color = Color3.fromRGB(190, 145, 95), Mat = "WoodPlanks" })
	end

	stand("Shop", Layout.Shop, Color3.fromRGB(40, 120, 200), "🪱 미끼 상점", Color3.fromRGB(255, 225, 120), "ShopPrompt", "미끼 상점", function(add, sp)
		-- 지렁이 통, 새우 통
		barrel(add, sp + Vector3.new(-9.6, 0, -2), Color3.fromRGB(225, 120, 130))
		barrel(add, sp + Vector3.new(9.6, 0, -2.5), Color3.fromRGB(255, 150, 100))
		crate(add, sp + Vector3.new(-9.4, 0, -5.4), 2.2, 0.3)
		-- 계산대 위 미끼 그릇과 꿈틀 지렁이
		for i, color in { Color3.fromRGB(225, 120, 130), Color3.fromRGB(255, 210, 40), Color3.fromRGB(90, 255, 230) } do
			local base = sp + Vector3.new(-4 + (i - 1) * 4, 4.0, -3.6)
			add({ Name = "Bowl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 2, 2), CFrame = CFrame.new(base + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(235, 235, 240), Mat = "Marble", CanCollide = false })
			for k = 0, 2 do
				add({ Name = "Bait", Size = Vector3.new(0.35, 0.35, 0.9), CFrame = CFrame.new(base + Vector3.new(-0.4 + k * 0.4, 0.95, 0)) * CFrame.Angles(0, k * 0.9, 0), Color = color, CanCollide = false })
			end
		end
		-- 선반 위 루어 상자, 걸려 있는 그물
		for i = 0, 4 do
			add({ Name = "LureBox", Size = Vector3.new(1.6, 1.2, 1), Position = sp + Vector3.new(-5.6 + i * 2.8, 3.35, -9.8), Color = ({ Color3.fromRGB(255, 120, 60), Color3.fromRGB(80, 170, 255), Color3.fromRGB(255, 210, 40), Color3.fromRGB(170, 90, 230), Color3.fromRGB(90, 220, 120) })[i + 1], CanCollide = false })
		end
		local net = add({ Name = "Net", Size = Vector3.new(6, 3, 0.1), Position = sp + Vector3.new(2, 6.8, -10.1), Color = Color3.fromRGB(230, 220, 190), Mat = "Fabric", Transparency = 0.35, CanCollide = false })
		net.CastShadow = false
	end)

	stand("SellShop", Layout.SellShop, Color3.fromRGB(220, 70, 60), "💰 물고기 판매", Color3.fromRGB(150, 255, 170), "SellPrompt", "물고기 판매", function(add, sp)
		-- 얼음 진열대 위 물고기
		add({ Name = "IceBed", Size = Vector3.new(9, 0.5, 2.6), Position = sp + Vector3.new(-1.5, 4.25, -3.6), Color = Color3.fromRGB(210, 240, 255), Mat = "Ice", CanCollide = false })
		for i, id in { 1, 2, 3 } do
			local fish = Biomes.GetFish(Biomes.List[i].FishIds[id])
			if fish then
				local m = FishModel.Build(fish, false)
				local _, size = m:GetBoundingBox()
				m:ScaleTo(math.min(1, 2.4 / math.max(size.X, size.Z)))
				m:PivotTo(CFrame.new(sp + Vector3.new(-4.5 + (i - 1) * 3, 4.9, -3.6)) * CFrame.Angles(0, math.rad(90), math.rad(90)))
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						d.CanQuery = false
						d:SetAttribute("NoLego", true)
					end
				end
				m.Parent = add({ Name = "FishHolder", Size = Vector3.one * 0.2, Position = sp + Vector3.new(0, 4.6, -3.6), Transparency = 1, CanCollide = false, CanQuery = false })
			end
		end
		-- 저울
		add({ Name = "ScaleBase", Size = Vector3.new(1.6, 0.6, 1.4), Position = sp + Vector3.new(4.8, 4.3, -3.6), Color = Color3.fromRGB(70, 75, 85), Mat = "Metal" })
		add({ Name = "ScalePan", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2, 2), CFrame = CFrame.new(sp + Vector3.new(4.8, 4.75, -3.6)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(210, 210, 220), Mat = "Metal", CanCollide = false })
		-- 동전 자루, 상자
		for _, dx in { -9.4, 9.6 } do
			add({ Name = "CoinBag", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), Position = sp + Vector3.new(dx, 1.1, -2.4), Color = Color3.fromRGB(190, 160, 110), Mat = "Fabric" })
			for k = 0, 3 do
				add({ Name = "Coin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 0.8, 0.8), CFrame = CFrame.new(sp + Vector3.new(dx + 1.4, 0.1 + k * 0.2, -1.2)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 205, 50), Mat = "Foil", CanCollide = false })
			end
		end
		crate(add, sp + Vector3.new(9.4, 0, -5.6), 2.2, -0.2)
		barrel(add, sp + Vector3.new(-9.6, 0, -6), Color3.fromRGB(200, 235, 255))
	end)

	for i = 1, Layout.TankCount do
		buildTank(hub, i)
	end
end

local function setupLighting()
	Lighting.ClockTime = 13
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(95, 115, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 160, 200)
	Lighting.GlobalShadows = true
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(80, 175, 225)
	atmosphere.Decay = Color3.fromRGB(20, 70, 130)
	atmosphere.Glare = 0
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	sky.Parent = Lighting
end

-------------------------------------------------------------------------------

-- 수족관 위에는 주인 이름만 (빈 수족관이면 안 보임)
function MapService.SetPlotOwner(plot, player: Player?)
	if player then
		plot.NameLabel.Text = player.DisplayName
		plot.NameLabel.Parent.Enabled = true
	else
		plot.NameLabel.Text = ""
		plot.NameLabel.Parent.Enabled = false
		MapService.SetUpgradeBoard(plot, "", nil)
	end
end

-- 수족관 앞 나무 팻말 글씨와 버튼 색 (color 가 nil 이면 회색 버튼)
function MapService.SetUpgradeBoard(plot, text: string, color: Color3?)
	setSignText(plot.UpgradeBoard, text)
	plot.UpgradeButton.Color = color or Color3.fromRGB(140, 140, 140)
end

-- 내 수족관 앞 (운동기구 원과 업그레이드 버튼을 피한 나무 길 위) 으로 보내기
function MapService.TeleportHome(player: Player)
	local plot = MapService.GetPlot(player)
	local character = player.Character
	if not plot or not character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local c = plot.Center
	local pos = Vector3.new(c.X + 1, 3.2, c.Z + plot.Size / 2 + 21)
	character:PivotTo(CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z)))
end

-- 화면 위 이동 버튼
local function onTeleport(player: Player, target)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp or not S.PlayerState.Cooldown(player, "Teleport", 1) then
		return
	end
	if S.PlayerState.Get(player).Fishing then
		return -- 낚시 중엔 이동 안 됨
	end
	local hc = Layout.HoleCenter
	if target == "Home" then
		MapService.TeleportHome(player)
	elseif target == "Shop" then
		-- 미끼 상점과 판매 상점 사이, 상점 쪽을 바라봄
		local pos = Vector3.new((Layout.Shop.X + Layout.SellShop.X) / 2, 3.2, Layout.Shop.Z + 4)
		character:PivotTo(CFrame.lookAt(pos, Vector3.new(pos.X, pos.Y, Layout.Shop.Z - 10)))
	elseif target == "Throw" then
		-- 낚시터 (구멍 앞), 구멍을 바라봄
		local pos = hc + Vector3.new(0, 3.2, Layout.HoleHalf + 6)
		character:PivotTo(CFrame.lookAt(pos, Vector3.new(hc.X, pos.Y, hc.Z)))
	end
end

function MapService.OnTankUpgradePressed(callback)
	table.insert(tankUpgradeCallbacks, callback)
end

MapService.SetSignText = setSignText

function MapService.GetPlots()
	return plots
end

function MapService.GetPlot(player: Player)
	for _, plot in plots do
		if plot.Owner == player then
			return plot
		end
	end
	return nil
end

function MapService.OnPlotClicked(callback)
	table.insert(plotClickCallbacks, callback)
end

function MapService.Init(services)
	S = services
	mapFolder = workspace:FindFirstChild("Map")
	if mapFolder then
		mapFolder:Destroy()
	end
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	buildSeabed()
	buildHub()
	buildShaft()
	Lego.Apply(mapFolder)
	buildDome() -- 돔은 레고 재질을 입히지 않음
	setupLighting()
end

function MapService.Start()
	require(Shared.Remotes).Get("Teleport").OnServerEvent:Connect(onTeleport)
	S.DataService.OnLoaded(function(player)
		for _, plot in plots do
			if not plot.Owner then
				plot.Owner = player
				plot.Water:SetAttribute("OwnerUserId", player.UserId)
				plot.UpgradePad:SetAttribute("OwnerUserId", player.UserId)
				MapService.SetPlotOwner(plot, player)
				break
			end
		end
		if S.TankService then
			S.TankService.Render(player)
		end
		if S.GymService then
			S.GymService.Render(player)
		end
	end)
	S.DataService.OnRemoving(function(player)
		local plot = MapService.GetPlot(player)
		if plot then
			plot.Owner = nil
			plot.Water:SetAttribute("OwnerUserId", nil)
			plot.UpgradePad:SetAttribute("OwnerUserId", nil)
			plot.FishFolder:ClearAllChildren()
			MapService.SetPlotOwner(plot, nil)
			if S.GymService then
				S.GymService.RenderPlot(plot)
			end
		end
	end)
end

return MapService
