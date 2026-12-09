-- La cama-caminadora: mientras duermes en tu cama, sube tu velocidad.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Formulas = require(Shared.Formulas)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)

local BedService = {}

local function setSleeping(player: Player, value: boolean)
	local session = DataService.getSession(player)
	if session then
		session.Sleeping = value
		player:SetAttribute("Sleeping", value)
	end
end

function BedService.stop(player: Player)
	setSleeping(player, false)
end

local function onSleep(player: Player, bed: BasePart)
	local session = DataService.getSession(player)
	local plot = PlotService.getPlot(player)
	if not (session and plot and plot.Bed == bed) then
		return
	end
	if session.Carrying then
		return
	end
	local character = player.Character
	if character then
		character:PivotTo(bed.CFrame * CFrame.new(0, 3, 0))
	end
	setSleeping(player, true)
end

function BedService.init(map)
	for _, plot in map.Plots do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SleepPrompt"
		prompt.ActionText = "Sleep"
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("LocKey", "prompt.sleep")
		prompt:SetAttribute("OwnerFromParent", true)
		prompt.Triggered:Connect(function(player)
			onSleep(player, plot.Bed)
		end)
		prompt.Parent = plot.Bed
	end

	task.spawn(function()
		while true do
			task.wait(GameConfig.Bed.TickSeconds)
			for _, player in Players:GetPlayers() do
				local session = DataService.getSession(player)
				if session and session.Sleeping then
					local plot = PlotService.getPlot(player)
					local character = player.Character
					local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if not (plot and root) or (root.Position - plot.Bed.Position).Magnitude > GameConfig.Bed.SleepRadius then
						setSleeping(player, false)
					else
						DataService.update(player, function(data)
							local mult = DataService.passValue(player, "SleepMultiplier", 1)
							data.Speed += Formulas.bedGain(data.BedLevel, mult)
						end)
					end
				end
			end
		end
	end)
end

return BedService
