--!nocheck
-- 맵을 파트로 자동 생성한다 (레고 스터드 재질, 심플한 구성).
-- 바다 얕은 곳 모래 바닥 위에 큰 공기방울(유리 돔) 기지가 있고, 그 안에서 걸어 다닌다.
-- 기지 가운데 구멍으로 미끼를 떨어뜨리면 아래로 깊은 구멍(수직 통로)이 이어지고,
-- 깊이마다 바이옴(벽 색, 장식)이 바뀐다. 좌표는 src/shared/Layout.luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Layout = require(Shared.Layout)
local Lego = require(Shared.Lego)

local MapService = {}
local S

local SAND = Color3.fromRGB(232, 212, 160)
local FLOOR = Color3.fromRGB(163, 162, 165)
local FLOOR_DARK = Color3.fromRGB(140, 140, 145)
local YELLOW = Color3.fromRGB(245, 205, 48)
local RED = Color3.fromRGB(196, 40, 28)

local mapFolder
local plots = {}
local plotClickCallbacks = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	for k, v in props do
		if k ~= "Parent" then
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

local function sign(parent, text, cframe, width, color)
	local board = part({
		Name = "Sign",
		Size = Vector3.new(width, width * 0.3, 0.6),
		CFrame = cframe,
		Color = color or Color3.fromRGB(99, 95, 98),
		CanCollide = false,
		Parent = parent,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		textGui(board, face, Vector2.new(400, 120), text)
	end
	return board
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
	part({ Name = "Sand", Size = Vector3.new(E * 2, 4, E - (hc.Z + o)), Position = Vector3.new(0, -3, (hc.Z + o + E) / 2), Color = SAND, Parent = sea })
	part({ Name = "Sand", Size = Vector3.new(E * 2, 4, (hc.Z - o) + E), Position = Vector3.new(0, -3, (hc.Z - o - E) / 2), Color = SAND, Parent = sea })
	part({ Name = "Sand", Size = Vector3.new(E + (hc.X - o), 4, o * 2), Position = Vector3.new((hc.X - o - E) / 2, -3, hc.Z), Color = SAND, Parent = sea })
	part({ Name = "Sand", Size = Vector3.new(E - (hc.X + o), 4, o * 2), Position = Vector3.new((hc.X + o + E) / 2, -3, hc.Z), Color = SAND, Parent = sea })

	local rng = Random.new(7)
	local coralColors = { Color3.fromRGB(255, 110, 140), Color3.fromRGB(255, 170, 60), Color3.fromRGB(170, 90, 230), Color3.fromRGB(80, 200, 220) }
	for i = 1, 34 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(Layout.DomeRadius + 12, 330)
		local base = Vector3.new(math.cos(angle) * radius, -1, math.sin(angle) * radius)
		local kind = i % 3
		if kind == 0 then
			-- 해초: 초록 블록을 위로 쌓기
			local height = rng:NextInteger(5, 11)
			for h = 0, height - 1 do
				local sway = math.sin(h * 0.7 + i) * 0.8
				part({ Name = "Kelp", Size = Vector3.new(1.2, 3, 1.2), Position = base + Vector3.new(sway, 1.5 + h * 3, 0), Color = if h % 2 == 0 then Color3.fromRGB(40, 150, 60) else Color3.fromRGB(70, 180, 70), CanCollide = false, Parent = sea })
			end
		elseif kind == 1 then
			-- 산호: 가지처럼 블록 쌓기
			local color = coralColors[rng:NextInteger(1, #coralColors)]
			part({ Name = "Coral", Size = Vector3.new(3, 4, 3), Position = base + Vector3.new(0, 2, 0), Color = color, Parent = sea })
			for _ = 1, 3 do
				local dir = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
				local h = rng:NextNumber(4, 8)
				part({ Name = "Coral", Size = Vector3.new(1.4, h, 1.4), Position = base + dir * 2 + Vector3.new(0, 4 + h / 2, 0), Color = color, CanCollide = false, Parent = sea })
			end
		else
			-- 바위
			local size = rng:NextNumber(4, 10)
			part({ Name = "Rock", Size = Vector3.new(size, size * 0.6, size * 0.8), Position = base + Vector3.new(0, size * 0.3, 0), Color = Color3.fromRGB(110, 115, 120), Orientation = Vector3.new(0, rng:NextNumber(0, 90), 0), Parent = sea })
		end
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
		part({ Name = "BubbleRim", Size = Vector3.new(len, 2, 3), CFrame = CFrame.lookAt(dir * R + Vector3.new(0, 0, 0), Vector3.new(0, 0, 0)), Color = Color3.fromRGB(240, 245, 250), Parent = dome })
		local wlen = 2 * math.pi * Layout.WalkRadius / seg + 1
		part({ Name = "InvisibleWall", Size = Vector3.new(wlen, 120, 1), CFrame = CFrame.lookAt(dir * Layout.WalkRadius + Vector3.new(0, 60, 0), Vector3.new(0, 60, 0)), Transparency = 1, CanQuery = false, Parent = dome })
	end
end

-------------------------------------------------------------------------------
-- 기지 바닥 (가운데 구멍만 비움) + 구멍 난간 + 던지는 곳
-------------------------------------------------------------------------------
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
		local color = if row % 2 == 0 then FLOOR else FLOOR_DARK
		if half > 2 then
			local overlapsHole = z1 > hc.Z - hh and z0 < hc.Z + hh
			if overlapsHole then
				local leftW = (hc.X - hh) - (-half)
				local rightW = half - (hc.X + hh)
				part({ Name = "Floor", Size = Vector3.new(leftW, 2, z1 - z0), Position = Vector3.new(-half + leftW / 2, -1, zm), Color = color, Parent = hub })
				part({ Name = "Floor", Size = Vector3.new(rightW, 2, z1 - z0), Position = Vector3.new(hc.X + hh + rightW / 2, -1, zm), Color = color, Parent = hub })
			else
				part({ Name = "Floor", Size = Vector3.new(half * 2, 2, z1 - z0), Position = Vector3.new(0, -1, zm), Color = color, Parent = hub })
			end
		end
		z = z1
		row += 1
	end

	-- 던지는 곳 (노란 테두리 바닥)
	local zh = Layout.ZoneHalf
	local band = zh - hh
	for _, side in { -1, 1 } do
		part({ Name = "ThrowZone", Size = Vector3.new(zh * 2, 0.2, band), Position = hc + Vector3.new(0, 0.1, side * (hh + band / 2)), Color = YELLOW, CanCollide = false, Parent = hub })
		part({ Name = "ThrowZone", Size = Vector3.new(band, 0.2, hh * 2), Position = hc + Vector3.new(side * (hh + band / 2), 0.1, 0), Color = YELLOW, CanCollide = false, Parent = hub })
	end
	-- 난간 (빨강/하양 번갈아)
	for _, side in { -1, 1 } do
		for i = 0, 4 do
			local offset = -hh + 2 + i * 4
			local color = if i % 2 == 0 then RED else Color3.new(1, 1, 1)
			part({ Name = "Rail", Size = Vector3.new(4, 2.4, 1), Position = hc + Vector3.new(offset, 1.2, side * (hh + 0.5)), Color = color, Parent = hub })
			part({ Name = "Rail", Size = Vector3.new(1, 2.4, 4), Position = hc + Vector3.new(side * (hh + 0.5), 1.2, offset), Color = color, Parent = hub })
		end
		part({ Name = "RailCorner", Size = Vector3.new(1, 2.4, 1), Position = hc + Vector3.new(side * (hh + 0.5), 1.2, hh + 0.5), Color = RED, Parent = hub })
		part({ Name = "RailCorner", Size = Vector3.new(1, 2.4, 1), Position = hc + Vector3.new(side * (hh + 0.5), 1.2, -hh - 0.5), Color = RED, Parent = hub })
	end
	-- 사람이 구멍에 빠지지 않게 투명 뚜껑
	part({ Name = "HoleCover", Size = Vector3.new(hh * 2, 1, hh * 2), Position = hc + Vector3.new(0, -0.5, 0), Transparency = 1, CanQuery = false, Parent = hub })
	-- 물 표면
	local water = part({ Name = "WaterSurface", Size = Vector3.new(hh * 2, 0.4, hh * 2), Position = hc + Vector3.new(0, -1.6, 0), Color = Color3.fromRGB(40, 150, 220), Material = Enum.Material.SmoothPlastic, Transparency = 0.45, CanCollide = false, CanQuery = false, CastShadow = false, Parent = hub })
	water:SetAttribute("NoLego", true)
	-- 안내 표지판
	local signPos = hc + Vector3.new(0, 9, -zh - 2)
	sign(hub, "🎣 여기서 미끼를 던져요!", CFrame.lookAt(signPos, signPos + Vector3.new(0, 0, 1)), 18, Color3.fromRGB(13, 105, 172))
	for _, x in { -7, 7 } do
		part({ Name = "SignPost", Size = Vector3.new(0.8, 7, 0.8), Position = hc + Vector3.new(x, 3.5, -zh - 2), Color = Color3.fromRGB(99, 95, 98), CanCollide = false, Parent = hub })
	end
end

-------------------------------------------------------------------------------
-- 깊은 구멍 (바이옴마다 벽 색, 장식이 다름)
-------------------------------------------------------------------------------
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
		local _ = walls

		-- 바이옴 이름판 (뒤쪽 벽 안쪽, 카메라 쪽을 봄)
		local board = part({ Name = "BiomeSign", Size = Vector3.new(14, 4, 0.4), Position = Vector3.new(hc.X, top - 4, hc.Z - hh + 0.2), Color = Color3.fromRGB(27, 42, 53), CanCollide = false, Parent = shaft })
		textGui(board, Enum.NormalId.Back, Vector2.new(420, 120), string.format("%s  %dm", biome.Name, biome.Start))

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
			local deco = part({ Name = "Decor", Size = size, Position = pos, Color = color, CanCollide = false, CanQuery = false, Parent = shaft })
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
	part({ Name = "ShaftBottom", Size = Vector3.new(outer, 4, outer), Position = Vector3.new(hc.X, -Biomes.MaxDepth - 2, hc.Z), Color = Color3.fromRGB(40, 40, 50), Parent = shaft })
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

	local frameColor = Color3.fromRGB(13, 105, 172)
	part({ Name = "TankBase", Size = Vector3.new(size + 1, 1, size + 1), Position = Vector3.new(x, 0.5, z), Color = frameColor, Parent = model })
	part({ Name = "TankSand", Size = Vector3.new(size - 1, 0.6, size - 1), Position = Vector3.new(x, 1.3, z), Color = SAND, Parent = model })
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
		part({ Name = "Rim", Size = Vector3.new(size + 1, 0.8, 1), Position = Vector3.new(x, 1 + H + 0.4, z + side * half), Color = frameColor, Parent = model })
		part({ Name = "Rim", Size = Vector3.new(1, 0.8, size + 1), Position = Vector3.new(x + side * half, 1 + H + 0.4, z), Color = frameColor, Parent = model })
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
	part({ Name = "TankRock", Size = Vector3.new(3, 1.6, 2.4), Position = Vector3.new(x + 7, 2.4, z + 7), Color = Color3.fromRGB(120, 120, 125), CanCollide = false, CanQuery = false, Parent = model })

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
	local plaque = sign(model, "빈 수족관", CFrame.new(x - half / 2 - 1, 3.6, z + half + 1.2), 7, Color3.fromRGB(99, 95, 98))
	part({ Name = "PlaquePost", Size = Vector3.new(0.5, 2.6, 0.5), Position = Vector3.new(x - half / 2 - 1, 1.3, z + half + 1.2), Color = Color3.fromRGB(99, 95, 98), CanCollide = false, Parent = model })

	-- 개인 운동기구 자리 (앞 왼쪽) + 업그레이드 표지판·버튼 (앞 오른쪽)
	local equipCenter = Vector3.new(x - 6, 0, z + half + 9)
	local equipFolder = Instance.new("Folder")
	equipFolder.Name = "Equipment"
	equipFolder.Parent = model
	local trainPart = part({ Name = "TrainSpot", Size = Vector3.new(6, 4, 6), Position = equipCenter + Vector3.new(0, 2, 0), Transparency = 1, CanCollide = false, Parent = model })
	local trainPrompt = prompt(trainPart, "TrainPrompt", "운동하기", "운동기구")
	trainPrompt.MaxActivationDistance = 12
	local upgradeSign = sign(model, "", CFrame.new(x + 7, 6, equipCenter.Z), 10, Color3.fromRGB(27, 42, 53))
	upgradeSign.Size = Vector3.new(10, 6, 0.6)
	for _, gui in upgradeSign:GetChildren() do
		if gui:IsA("SurfaceGui") then
			gui.CanvasSize = Vector2.new(400, 240)
		end
	end
	for _, px in { x + 3, x + 11 } do
		part({ Name = "SignLeg", Size = Vector3.new(0.6, 3, 0.6), Position = Vector3.new(px, 1.5, equipCenter.Z), Color = Color3.fromRGB(99, 95, 98), Parent = model })
	end
	local upgradeButton = part({ Name = "UpgradeButton", Size = Vector3.new(6, 1.4, 2.4), Position = Vector3.new(x + 7, 0.7, equipCenter.Z + 2.6), Color = Color3.fromRGB(75, 151, 75), Parent = model })
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Back } do
		local gui = textGui(upgradeButton, face, Vector2.new(300, 90), "업그레이드")
		gui.Text.TextStrokeTransparency = 0.3
	end
	local upgradeClick = Instance.new("ClickDetector")
	upgradeClick.MaxActivationDistance = 30
	upgradeClick.Parent = upgradeButton

	local fishFolder = Instance.new("Folder")
	fishFolder.Name = "Fish"
	fishFolder.Parent = model

	local plot = {
		Index = i,
		Model = model,
		Water = water,
		NameLabel = nameLabel,
		Plaque = plaque,
		EquipFolder = equipFolder,
		EquipBase = CFrame.new(equipCenter) * CFrame.Angles(0, math.rad(180), 0),
		EquipCenter = equipCenter,
		TrainPrompt = trainPrompt,
		UpgradeSign = upgradeSign,
		UpgradeClick = upgradeClick,
		FishFolder = fishFolder,
		Center = Vector3.new(x, 1.6, z),
		Size = size,
		WaterHeight = H - 1,
		Owner = nil,
	}
	plots[i] = plot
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

	-- 미끼 상점
	local shop = Instance.new("Model")
	shop.Name = "Shop"
	shop.Parent = hub
	local sp = Layout.Shop
	local wood = Color3.fromRGB(160, 95, 53)
	part({ Name = "Counter", Size = Vector3.new(16, 4, 4), Position = sp + Vector3.new(0, 2, -4), Color = wood, Parent = shop })
	for _, dx in { -7.5, 7.5 } do
		part({ Name = "Pole", Size = Vector3.new(1, 10, 1), Position = sp + Vector3.new(dx, 5, -6), Color = wood, Parent = shop })
	end
	part({ Name = "Roof", Size = Vector3.new(18, 1, 8), Position = sp + Vector3.new(0, 10.5, -5), Color = Color3.fromRGB(13, 105, 172), Parent = shop })
	part({ Name = "BaitBucket", Size = Vector3.new(2, 2, 2), Position = sp + Vector3.new(-4, 5, -4), Color = Color3.fromRGB(225, 120, 130), Parent = shop })
	part({ Name = "BaitBucket", Size = Vector3.new(2, 2, 2), Position = sp + Vector3.new(4, 5, -4), Color = Color3.fromRGB(255, 210, 40), Parent = shop })
	sign(shop, "🪱 미끼 상점", CFrame.new(sp + Vector3.new(0, 13, -1)), 14, Color3.fromRGB(218, 133, 65))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = sp + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false, Parent = shop }), "ShopPrompt", "상점 열기", "미끼 상점")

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
	atmosphere.Density = 0.42
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(80, 175, 225)
	atmosphere.Decay = Color3.fromRGB(20, 70, 130)
	atmosphere.Glare = 0
	atmosphere.Haze = 2
	atmosphere.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	sky.Parent = Lighting
end

-------------------------------------------------------------------------------

-- 수족관 위에는 주인 이름만 (빈 수족관이면 안 보임), 앞 팻말에는 주인 / 빈 수족관
function MapService.SetPlotOwner(plot, player: Player?)
	if player then
		plot.NameLabel.Text = player.DisplayName
		plot.NameLabel.Parent.Enabled = true
		setSignText(plot.Plaque, player.DisplayName .. "의 수족관")
	else
		plot.NameLabel.Text = ""
		plot.NameLabel.Parent.Enabled = false
		setSignText(plot.Plaque, "빈 수족관")
	end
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
	S.DataService.OnLoaded(function(player)
		for _, plot in plots do
			if not plot.Owner then
				plot.Owner = player
				plot.Water:SetAttribute("OwnerUserId", player.UserId)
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
			plot.FishFolder:ClearAllChildren()
			MapService.SetPlotOwner(plot, nil)
			if S.GymService then
				S.GymService.RenderPlot(plot)
			end
		end
	end)
end

return MapService
