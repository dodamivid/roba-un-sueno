-- Charcos pegajosos: mientras pisas uno, tu velocidad baja (SlowMult del charco).
-- Se revisa en el servidor porque él es quien fija WalkSpeed (así no se pelea con DataService).
-- Las barredoras se manejan en el cliente (ObstacleController), que es dueño de la física del personaje.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)

local ObstacleService = {}

local CHECK_EVERY = 0.1

local puddles = {}

local function addPuddle(part: Instance)
	if part:IsA("BasePart") then
		table.insert(puddles, {
			X = part.Position.X,
			Z = part.Position.Z,
			Radius = part:GetAttribute("Radius") or part.Size.Y / 2,
			Mult = part:GetAttribute("SlowMult") or 0.6,
		})
	end
end

local function slowAt(position: Vector3): number?
	if position.Y > 8 then
		return nil -- saltando muy alto o en otra parte
	end
	for _, p in puddles do
		local dx, dz = position.X - p.X, position.Z - p.Z
		if dx * dx + dz * dz <= p.Radius * p.Radius then
			return p.Mult
		end
	end
	return nil
end

function ObstacleService.init()
	for _, part in CollectionService:GetTagged("Puddle") do
		addPuddle(part)
	end
	CollectionService:GetInstanceAddedSignal("Puddle"):Connect(addPuddle)

	task.spawn(function()
		while true do
			task.wait(CHECK_EVERY)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local mult = if root then slowAt(root.Position) else nil
				if player:GetAttribute("SlowMult") ~= mult then
					player:SetAttribute("SlowMult", mult)
					DataService.refreshWalkSpeed(player)
				end
			end
		end
	end)
end

return ObstacleService
