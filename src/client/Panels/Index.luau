--!nocheck
-- 도감 창: 지금까지 낚은 물고기를 바이옴별로 보여준다. 아직 못 낚은 물고기는 ??? 로 보인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Format = require(Shared.Format)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content, tabs = Kit.panel(ctx.Gui, "📖 도감", 620, 560)
	local panel = { Frame = frame }
	local current = 1

	local function card(parent, fish, caught, order)
		local rarity = Rarities.List[fish.Rarity]
		local c = Kit.new("Frame", { BackgroundColor3 = T.Row, BackgroundTransparency = if caught then 0.1 else 0.5, LayoutOrder = order, Parent = parent })
		Kit.corner(c, 12)
		Kit.new("UIStroke", { Color = if caught then rarity.Color else Color3.fromRGB(90, 100, 120), Thickness = 2, Transparency = if caught then 0.1 else 0.5, Parent = c })
		local swatch = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(40, 26), BackgroundColor3 = if caught then fish.Color else Color3.fromRGB(40, 45, 60), Parent = c })
		Kit.corner(swatch, 13)
		Kit.label(swatch, if caught then "" else "?", { Size = UDim2.fromScale(1, 1), TextColor3 = T.Sub })
		local name = Kit.label(c, if caught then fish.Name else "???", { Position = UDim2.fromOffset(4, 38), Size = UDim2.new(1, -8, 0, 20), TextColor3 = if caught then T.Text else T.Sub })
		name:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 16
		local sub = Kit.label(c, if caught then rarity.Name .. " · 💵" .. Format.Number(fish.Income) .. "/초" else rarity.Name, { Position = UDim2.fromOffset(4, 58), Size = UDim2.new(1, -8, 0, 16), TextColor3 = rarity.Color, TextTransparency = if caught then 0 else 0.4 })
		sub:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = 13
		return c
	end

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local total = 0
		for _ in data.Index do
			total += 1
		end
		frame.Title.Text = string.format("📖 도감  %d / %d", total, #Biomes.FishList)

		-- 바이옴 선택 버튼 (두 줄)
		Kit.clear(tabs)
		tabs.Size = UDim2.new(1, -24, 0, 84)
		if not tabs:FindFirstChildOfClass("UIGridLayout") then
			Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(142, 38), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabs })
		end
		local layout = tabs:FindFirstChildOfClass("UIListLayout")
		if layout then
			layout:Destroy()
		end
		for i, biome in Biomes.List do
			local count = 0
			for _, id in biome.FishIds do
				if data.Index[id] then
					count += 1
				end
			end
			local b = Kit.button(tabs, string.format("%s %d/%d", biome.Name, count, #biome.FishIds), if i == current then T.Yellow else T.Gray, function()
				current = i
				content.CanvasPosition = Vector2.zero
				panel.Refresh()
			end, { LayoutOrder = i })
			if i == current then
				b.TextColor3 = Color3.new(0.1, 0.1, 0.1)
			end
		end
		content.Position = UDim2.fromOffset(12, 146)
		content.Size = UDim2.new(1, -24, 1, -158)

		Kit.clear(content)
		local biome = Biomes.List[current]
		Kit.label(content, string.format("깊이 %d~%dm", biome.Start, biome.End), { TextColor3 = T.Sub, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 22) })
		local holder = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = content })
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(130, 80), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
		for r, id in biome.FishIds do
			card(holder, Biomes.GetFish(id), data.Index[id] == true, r)
		end
	end

	function panel.Open()
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
