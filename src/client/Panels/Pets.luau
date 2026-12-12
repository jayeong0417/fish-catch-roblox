--!nocheck
-- 펫 창 (화면 오른쪽 "펫" 버튼): 수족관 안 물고기를 3D 카드로 + 최고 펫 장착
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local FishView = ctx.FishView
	local T = Kit.Theme
	local frame, content = Kit.panel(ctx.Gui, "🐠 펫", 640, 560)
	local panel = { Frame = frame }

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.clear(content)
		frame.Title.Text = string.format("🐠 수족관  %d / %d", #data.Tank, data.Computed.Slots)

		local top = Kit.row(content, 64, 0)
		Kit.full(Kit.label(top, "💵 " .. Format.Number(data.Computed.IncomePerSecond) .. "/초", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -240, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Yellow }), data.Computed.IncomePerSecond)
		Kit.button(top, "⭐ 최고 펫 장착", T.Orange, function()
			Remotes.Get("EquipBest"):FireServer()
		end, { Size = UDim2.fromOffset(200, 48), Position = UDim2.new(1, -210, 0, 8) })

		local grid = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = content })
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(140, 166), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for i, uid in data.Tank do
			local fish = Biomes.GetFish(data.Fish[uid])
			if fish then
				local rarity = Rarities.List[fish.Rarity]
				local card = Kit.new("Frame", { BackgroundColor3 = T.Row, LayoutOrder = i, Parent = grid })
				Kit.corner(card, 6)
				Kit.new("UIStroke", { Color = rarity.Color, Thickness = 3, Parent = card })
				FishView.Fish(card, fish, { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 76) })
				local name = Kit.label(card, fish.Name, { Position = UDim2.fromOffset(4, 82), Size = UDim2.new(1, -8, 0, 20), TextColor3 = rarity.Color })
				name:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 17
				local sub = Kit.full(Kit.label(card, rarity.Name .. " · 💵" .. Format.Number(fish.Income) .. "/초", { Position = UDim2.fromOffset(4, 102), Size = UDim2.new(1, -8, 0, 16), TextColor3 = T.Sub }), fish.Income)
				sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 13
				Kit.button(card, "빼기", T.Red, function()
					Remotes.Get("RemoveFromTank"):FireServer(uid)
				end, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 124) })
			end
		end
		-- 빈 칸 (몇 칸 더 넣을 수 있는지)
		for i = #data.Tank + 1, data.Computed.Slots do
			local card = Kit.new("Frame", { BackgroundColor3 = T.Row, BackgroundTransparency = 0.5, LayoutOrder = i, Parent = grid })
			Kit.corner(card, 6)
			Kit.new("UIStroke", { Color = Kit.Darker(T.Row, 0.5), Thickness = 2, Transparency = 0.3, Parent = card })
			Kit.label(card, "+", { Size = UDim2.fromScale(1, 1), TextColor3 = T.Sub, TextTransparency = 0.4 })
		end
		content.CanvasPosition = scroll
	end

	function panel.Open()
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
