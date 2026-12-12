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

	-- 업그레이드 버튼만 (다음 단계 이름, 경험치 같은 설명은 없음)
	local card = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		Size = UDim2.fromOffset(300, 70),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	Kit.autoScale(card)
	local button = Kit.button(card, "", T.Green, function()
		Remotes.Get("UpgradeGym"):FireServer()
	end, { Size = UDim2.fromScale(1, 1) })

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
		local nextLevel = Gym.Levels[data.GymLevel + 1]
		if nextLevel then
			button.Text = "업그레이드  💵 " .. Format.Number(nextLevel.Cost)
			Kit.full(button, nextLevel.Cost)
			button.BackgroundColor3 = if data.Cash >= nextLevel.Cost then T.Green else T.Gray
			button.Active = true
		else
			button.Text = "MAX"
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
