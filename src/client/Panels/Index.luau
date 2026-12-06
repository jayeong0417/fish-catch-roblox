--!nocheck
-- 도감 창: 지금까지 낚은 물고기를 바이옴별로 보여준다.
--   왼쪽: 바이옴 버튼 (누르면 그 바이옴으로 스크롤)
--   오른쪽: 아래로 내리면 바이옴마다 색 띠와 구분선, 물고기 모습(3D). 못 낚은 물고기는 검은 그림자와 ???.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local FishModel = require(Shared.FishModel)
local Format = require(Shared.Format)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content = Kit.panel(ctx.Gui, "📖 도감", 760, 580)
	local panel = { Frame = frame }

	-- 왼쪽 바이옴 버튼 자리 + 오른쪽 목록 자리
	local side = Kit.new("Frame", { Position = UDim2.fromOffset(14, 62), Size = UDim2.new(0, 150, 1, -76), BackgroundTransparency = 1, Parent = frame })
	Kit.list(side, 12)
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 8), Parent = side })
	content.Position = UDim2.fromOffset(176, 58)
	content.Size = UDim2.new(1, -188, 1, -70)
	content.ScrollBarThickness = 10

	local built = false
	local sections = {} -- [biomeIndex] = { Frame, Count, Cards = { [fishId] = card } }
	local sideButtons = {}

	local function scrollTo(i)
		local section = sections[i]
		if section then
			local y = section.Frame.AbsolutePosition.Y - content.AbsolutePosition.Y + content.CanvasPosition.Y
			content.CanvasPosition = Vector2.new(0, math.max(0, y - 4))
		end
	end

	local function viewport(parent, fish)
		local vp = Kit.new("ViewportFrame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.new(1, -12, 0, 64),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(200, 200, 200),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(-1, -1, -0.5),
			Parent = parent,
		})
		local model = FishModel.Build(fish, false)
		for _, d in model:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
				d:Destroy()
			end
		end
		local cf, size = model:GetBoundingBox()
		local center = cf.Position
		local dist = math.max(size.X, size.Y, size.Z) * 1.15 + 1
		model.Parent = vp
		local camera = Instance.new("Camera")
		camera.FieldOfView = 40
		camera.CFrame = CFrame.lookAt(center + Vector3.new(dist * 1.3, dist * 0.45, -dist * 0.6), center)
		camera.Parent = vp
		vp.CurrentCamera = camera
		return vp
	end

	local function build()
		built = true
		for i, biome in Biomes.List do
			-- 왼쪽 버튼 (바이옴 색)
			local b = Kit.button(side, biome.Icon .. " " .. biome.Name, biome.UiColor, function()
				scrollTo(i)
			end, { Size = UDim2.fromOffset(150, 44), LayoutOrder = i })
			sideButtons[i] = b

			-- 오른쪽 섹션
			local sectionFrame = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, Parent = content })
			Kit.list(sectionFrame, 10)
			if i > 1 then
				-- 바이옴 나누는 선
				local line = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(10, 50, 90), BorderSizePixel = 0, LayoutOrder = 0, Parent = sectionFrame })
				Kit.corner(line, 2)
			end
			local header = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = biome.UiColor, LayoutOrder = 1, Parent = sectionFrame })
			Kit.brick(header, 14)
			Kit.label(header, string.format("%s %s", biome.Icon, biome.Name), { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.6, 0, 1, -12), TextXAlignment = Enum.TextXAlignment.Left })
			local count = Kit.label(header, "", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.new(0.4, -12, 1, -16), TextXAlignment = Enum.TextXAlignment.Right })
			local depth = Kit.label(sectionFrame, string.format("깊이 %d~%dm", biome.Start, biome.End), { Size = UDim2.new(1, 0, 0, 18), TextColor3 = T.Sub, LayoutOrder = 2 })
			depth:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 16
			local grid = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = sectionFrame })
			Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(128, 112), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
			Kit.new("UIPadding", { PaddingBottom = UDim.new(0, 12), Parent = grid })

			local cards = {}
			for r, id in biome.FishIds do
				local fish = Biomes.GetFish(id)
				local rarity = Rarities.List[fish.Rarity]
				local card = Kit.new("Frame", { BackgroundColor3 = biome.UiColor:Lerp(Color3.fromRGB(20, 30, 45), 0.7), LayoutOrder = r, Parent = grid })
				Kit.corner(card, 6)
				local stroke = Kit.new("UIStroke", { Color = rarity.Color, Thickness = 3, Parent = card })
				local vp = viewport(card, fish)
				local name = Kit.label(card, "", { Position = UDim2.fromOffset(4, 70), Size = UDim2.new(1, -8, 0, 20) })
				name:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 16
				local sub = Kit.label(card, "", { Position = UDim2.fromOffset(4, 90), Size = UDim2.new(1, -8, 0, 16), TextColor3 = rarity.Color })
				sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 13
				cards[id] = { Fish = fish, Rarity = rarity, Viewport = vp, Name = name, Sub = sub, Stroke = stroke }
			end
			sections[i] = { Frame = sectionFrame, Count = count, Cards = cards }
		end

		-- 스크롤 위치에 맞춰 지금 보고 있는 바이옴 버튼 표시
		content:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			local current = 1
			for i, section in sections do
				if section.Frame.AbsolutePosition.Y - content.AbsolutePosition.Y <= 60 then
					current = i
				end
			end
			for i, b in sideButtons do
				b.Size = if i == current then UDim2.fromOffset(150, 50) else UDim2.fromOffset(150, 44)
				b.TextColor3 = if i == current then T.Yellow else T.Text
			end
		end)
	end

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		if not built then
			build()
		end
		local total = 0
		for _ in data.Index do
			total += 1
		end
		frame.Title.Text = string.format("📖 도감  %d / %d", total, #Biomes.FishList)
		for i, biome in Biomes.List do
			local section = sections[i]
			local caughtCount = 0
			for id, card in section.Cards do
				local caught = data.Index[id] == true
				if caught then
					caughtCount += 1
				end
				-- 못 낚은 물고기는 검은 그림자
				card.Viewport.ImageColor3 = if caught then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
				card.Viewport.ImageTransparency = if caught then 0 else 0.35
				card.Name.Text = if caught then card.Fish.Name else "???"
				card.Sub.Text = if caught then card.Rarity.Name .. " · 💵" .. Format.Number(card.Fish.Income) .. "/초" else card.Rarity.Name
				card.Stroke.Transparency = if caught then 0 else 0.6
			end
			section.Count.Text = string.format("%d / %d", caughtCount, #biome.FishIds)
		end
	end

	function panel.Open()
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
