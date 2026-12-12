--!nocheck
-- 가방 창: 낚은 물고기를 종류별 3D 카드로 보여준다. 꺼내기 -> 내 수족관을 클릭하면 수족관에 들어간다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Tanks = require(Shared.Tanks)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

-- 가방(수족관에 안 넣은) 물고기를 종류별로 묶기. 좋은 물고기 먼저
local function groupBag(data)
	local inTank = {}
	for _, uid in data.Tank do
		inTank[uid] = true
	end
	local groups, byId, total = {}, {}, 0
	for uid, fishId in data.Fish do
		local fish = Biomes.GetFish(fishId)
		if fish and not inTank[uid] then
			total += 1
			local g = byId[fishId]
			if not g then
				g = { Fish = fish, Uids = {} }
				byId[fishId] = g
				table.insert(groups, g)
			end
			table.insert(g.Uids, uid)
		end
	end
	for _, g in groups do
		table.sort(g.Uids)
	end
	table.sort(groups, function(a, b)
		if a.Fish.Income == b.Fish.Income then
			return a.Fish.Id < b.Fish.Id
		end
		return a.Fish.Income > b.Fish.Income
	end)
	return groups, total
end

local function build(ctx)
	local Kit = ctx.Kit
	local FishView = ctx.FishView
	local T = Kit.Theme
	local frame, content = Kit.panel(ctx.Gui, "🎒 가방", 640, 560)
	local panel = { Frame = frame }
	local confirmId = nil

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.clear(content)
		local groups, total = groupBag(data)
		frame.Title.Text = string.format("🎒 가방  %d / %d", total, Tanks.InventoryLimit)

		if #groups == 0 then
			Kit.label(content, "텅 비었어요", { TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 60) })
		end

		local grid = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = content })
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(140, 196), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for i, g in groups do
			local fish = g.Fish
			local rarity = Rarities.List[fish.Rarity]
			local card = Kit.new("Frame", { BackgroundColor3 = T.Row, LayoutOrder = i, Parent = grid })
			Kit.corner(card, 6)
			Kit.new("UIStroke", { Color = rarity.Color, Thickness = 3, Parent = card })
			FishView.Fish(card, fish, { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 76) })
			if #g.Uids > 1 then
				local count = Kit.label(card, "x" .. #g.Uids, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(50, 22), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Yellow, TextStrokeTransparency = 0 })
				count:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 20
			end
			local name = Kit.label(card, fish.Name, { Position = UDim2.fromOffset(4, 82), Size = UDim2.new(1, -8, 0, 20), TextColor3 = rarity.Color })
			name:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 17
			local sub = Kit.full(Kit.label(card, rarity.Name .. " · 💵" .. Format.Number(fish.Income) .. "/초", { Position = UDim2.fromOffset(4, 102), Size = UDim2.new(1, -8, 0, 16), TextColor3 = T.Sub }), fish.Income)
			sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 13
			local holding = table.find(g.Uids, data.Computed.Holding) ~= nil
			Kit.button(card, if holding then "✋" else "꺼내기", if holding then T.Yellow else T.Green, function()
				Remotes.Get("TakeOut"):FireServer(g.Uids[1])
				frame.Visible = false
			end, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 122) })
			Kit.button(card, if confirmId == fish.Id then "정말?" else "놓아주기", T.Red, function()
				if confirmId == fish.Id then
					confirmId = nil
					Remotes.Get("Release"):FireServer(g.Uids[#g.Uids])
				else
					confirmId = fish.Id
					panel.Refresh()
				end
			end, { Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 160) })
		end
		content.CanvasPosition = scroll
	end

	function panel.Open()
		confirmId = nil
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end

return { Build = build, GroupBag = groupBag }
