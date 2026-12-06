--!nocheck
-- 운동기구 옆 동그란 업그레이드 발판. 내 발판 위에 서면 화면 아래에 업그레이드 창이 나온다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gym = require(Shared.Gym)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local UpgradePad = {}

local PAD_RADIUS = 4

function UpgradePad.new(gui, Kit)
	local T = Kit.Theme
	local player = Players.LocalPlayer
	local self = {}
	local data = nil

	local card = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(400, 150),
		BackgroundColor3 = T.Bg,
		BackgroundTransparency = Kit.BgTransparency,
		Visible = false,
		Parent = gui,
	})
	Kit.corner(card, 20)
	Kit.stroke(card)
	Kit.autoScale(card)
	local title = Kit.label(card, "", { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 28), TextColor3 = T.Yellow })
	local info = Kit.label(card, "", { Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 0, 24), TextColor3 = T.Sub })
	local button = Kit.button(card, "", T.Green, function()
		Remotes.Get("UpgradeGym"):FireServer()
	end, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(260, 54) })

	local function myPad()
		for _, pad in CollectionService:GetTagged("UpgradePad") do
			if pad:GetAttribute("OwnerUserId") == player.UserId then
				return pad
			end
		end
		return nil
	end

	function self.Refresh(newData)
		data = newData or data
		if not data then
			return
		end
		local level = data.GymLevel
		local current = Gym.Levels[level]
		local nextLevel = Gym.Levels[level + 1]
		if nextLevel then
			title.Text = string.format("⬆️ %s → %s", current.Name, nextLevel.Name)
			info.Text = string.format("경험치 +%s/초 → +%s/초  (%d/%d단계)", Format.Number(current.Gain), Format.Number(nextLevel.Gain), level, Gym.MaxLevel)
			button.Text = "업그레이드  💵 " .. Format.Number(nextLevel.Cost)
			button.BackgroundColor3 = if data.Cash >= nextLevel.Cost then T.Green else T.Gray
			button.Active = true
		else
			title.Text = "🏆 " .. current.Name
			info.Text = string.format("경험치 +%s/초  ·  최고 단계예요!", Format.Number(current.Gain))
			button.Text = "최고 단계"
			button.BackgroundColor3 = T.Gray
			button.Active = false
		end
	end

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local pad = myPad()
		local on = false
		if hrp and pad then
			local d = Vector3.new(hrp.Position.X - pad.Position.X, 0, hrp.Position.Z - pad.Position.Z)
			on = d.Magnitude <= PAD_RADIUS and math.abs(hrp.Position.Y - pad.Position.Y) < 8
		end
		if on and not card.Visible then
			self.Refresh()
		end
		card.Visible = on
	end)

	return self
end

return UpgradePad
