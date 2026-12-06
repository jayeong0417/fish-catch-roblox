--!nocheck
-- 상점 창: 미끼 / 수족관 / 로벅스
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Baits = require(Shared.Baits)
local Tanks = require(Shared.Tanks)
local Products = require(Shared.Products)
local Rarities = require(Shared.Rarities)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content, tabs = Kit.panel(ctx.Gui, "🛒 상점", 600, 540)
	local current = "미끼"
	local TAB_NAMES = { "미끼", "수족관", "로벅스" }

	local panel = { Frame = frame }

	local function infoRow(order, title, sub, color)
		local r = Kit.row(content, 64, order)
		Kit.swatch(r, color or T.Gray)
		Kit.label(r, title, { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -260, 0, 26), TextXAlignment = Enum.TextXAlignment.Left })
		Kit.label(r, sub, { Position = UDim2.fromOffset(64, 34), Size = UDim2.new(1, -260, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Sub })
		return r
	end

	local function buildBaits(data)
		Kit.label(content, "한 번 사면 무한! 비싼 미끼일수록 좋은 물고기가 잘 물어요.", { TextColor3 = T.Sub, LayoutOrder = 0 })
		for i, bait in Baits.List do
			local owned = Baits.Owns(data, bait.Id)
			local tier = Rarities.List[bait.Tier]
			local sub = string.format("행운 x%s · %s", tostring(bait.Luck), if owned then "보유 중 (무한)" else "한 번 사면 무한")
			local r = infoRow(i, bait.Name .. "  [" .. tier.Name .. "]", sub, bait.Color)
			r:FindFirstChildOfClass("TextLabel").TextColor3 = tier.Color
			if owned then
				local equipped = data.EquippedBait == bait.Id
				Kit.button(r, if equipped then "장착됨" else "장착", if equipped then T.Yellow else T.Blue, function()
					Remotes.Get("EquipBait"):FireServer(bait.Id)
				end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
			else
				Kit.button(r, "💰" .. Format.Number(bait.Price), if data.Cash >= bait.Price then T.Green else T.Gray, function()
					Remotes.Get("BuyBait"):FireServer(bait.Id)
				end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
			end
		end
	end

	local function buildTank(data)
		local slots = data.Computed.Slots
		Kit.label(content, "수족관 칸이 많을수록 돈 버는 물고기를 더 넣을 수 있어요!", { TextColor3 = T.Sub, LayoutOrder = 0 })
		infoRow(1, "지금 수족관: " .. slots .. "칸", "돈으로 늘린 횟수 " .. data.TankUpgrades .. "/" .. Tanks.MaxMoneyUpgrades, T.Green)
		if data.TankUpgrades < Tanks.MaxMoneyUpgrades and slots < Tanks.MaxSlots then
			local cost = Tanks.UpgradeCost(data.TankUpgrades)
			local r = infoRow(2, "수족관 1칸 늘리기", "돈으로 확장", T.Yellow)
			Kit.button(r, "💰" .. Format.Number(cost), if data.Cash >= cost then T.Green else T.Gray, function()
				Remotes.Get("UpgradeTank"):FireServer()
			end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
		else
			infoRow(2, "돈으로는 다 늘렸어요!", "로벅스 탭에서 더 늘릴 수 있어요", T.Yellow)
		end
		local p = Products.DevProducts.TankSlot
		local r = infoRow(3, p.Name .. " (로벅스)", p.Desc, T.Purple)
		Kit.button(r, "R$ " .. p.Price, T.Purple, function()
			Remotes.Get("BuyProduct"):FireServer("TankSlot")
		end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
	end

	local function buildRobux(data)
		Kit.label(content, "⭐ 영구 상품 (게임패스)", { LayoutOrder = 0, TextXAlignment = Enum.TextXAlignment.Left })
		for i, key in Products.PassOrder do
			local pass = Products.GamePasses[key]
			local owned = data.Computed.Passes[key]
			local r = infoRow(i, pass.Name, pass.Desc, T.Purple)
			Kit.button(r, if owned then "보유 중" else ("R$ " .. pass.Price), if owned then T.Gray else T.Purple, function()
				if not owned then
					Remotes.Get("BuyProduct"):FireServer(key)
				end
			end, { Size = UDim2.fromOffset(130, 44), Position = UDim2.new(1, -140, 0, 10) })
		end
		Kit.label(content, "🛍 여러 번 살 수 있는 상품", { LayoutOrder = 100, TextXAlignment = Enum.TextXAlignment.Left })
		for i, key in Products.ProductOrder do
			local product = Products.DevProducts[key]
			local r = infoRow(100 + i, product.Name, product.Desc, T.Blue)
			Kit.button(r, "R$ " .. product.Price, T.Purple, function()
				Remotes.Get("BuyProduct"):FireServer(key)
			end, { Size = UDim2.fromOffset(130, 44), Position = UDim2.new(1, -140, 0, 10) })
		end
	end

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.setTabs(frame, tabs, TAB_NAMES, current, function(name)
			current = name
			content.CanvasPosition = Vector2.zero
			panel.Refresh()
		end)
		Kit.clear(content)
		if current == "미끼" then
			buildBaits(data)
		elseif current == "수족관" then
			buildTank(data)
		else
			buildRobux(data)
		end
		content.CanvasPosition = scroll
	end

	function panel.Open(tab)
		if tab then
			current = tab
		end
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
