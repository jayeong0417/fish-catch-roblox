--!nocheck
-- 물고기 판매 상점 창 (판매 상점 앞에서 열림): 가방 물고기를 종류별 3D 카드로, 1마리 / 그 종류 전부 / 가방 전부 팔기
-- 수족관에 넣은 물고기는 팔리지 않는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared.Rarities)
local Tanks = require(Shared.Tanks)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local FishView = ctx.FishView
	local groupBag = ctx.GroupBag
	local T = Kit.Theme
	local frame, content = Kit.panel(ctx.Gui, "💰 물고기 판매", 640, 560)
	frame.BackgroundColor3 = Color3.fromRGB(40, 140, 70)
	local panel = { Frame = frame }
	local confirmAll = false

	local function sell(uids)
		if #uids > 0 then
			Remotes.Get("SellFish"):FireServer(uids)
		end
	end

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.clear(content)
		local groups, total = groupBag(data)
		frame.Title.Text = string.format("💰 물고기 판매  🎒 %d", total)

		local all, allPrice = {}, 0
		for _, g in groups do
			for _, uid in g.Uids do
				table.insert(all, uid)
			end
			allPrice += Tanks.SellPrice(g.Fish) * #g.Uids
		end
		local top = Kit.row(content, 64, 0)
		Kit.full(Kit.label(top, "💵 " .. Format.Number(allPrice), { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -250, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(150, 255, 170) }), allPrice)
		Kit.button(top, if confirmAll then "정말 다 팔까요?" else "모두 팔기", if #all > 0 then T.Orange else T.Gray, function()
			if #all == 0 then
				return
			end
			if confirmAll then
				confirmAll = false
				sell(all)
			else
				confirmAll = true
				panel.Refresh()
			end
		end, { Size = UDim2.fromOffset(220, 48), Position = UDim2.new(1, -230, 0, 8) })

		if #groups == 0 then
			Kit.label(content, "텅 비었어요", { TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 1 })
		end

		local grid = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = content })
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(140, 196), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for i, g in groups do
			local fish = g.Fish
			local rarity = Rarities.List[fish.Rarity]
			local price = Tanks.SellPrice(fish)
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
			local sub = Kit.label(card, rarity.Name, { Position = UDim2.fromOffset(4, 102), Size = UDim2.new(1, -8, 0, 16), TextColor3 = T.Sub })
			sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 13
			Kit.full(Kit.button(card, "💵 " .. Format.Number(price), T.Green, function()
				sell({ g.Uids[#g.Uids] })
			end, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 122) }), price)
			if #g.Uids > 1 then
				Kit.full(Kit.button(card, "x" .. #g.Uids .. " 💵" .. Format.Number(price * #g.Uids), T.Blue, function()
					sell(g.Uids)
				end, { Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 160) }), price * #g.Uids)
			end
		end
		content.CanvasPosition = scroll
	end

	function panel.Open()
		confirmAll = false
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
