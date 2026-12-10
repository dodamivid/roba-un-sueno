-- Multiplicador de la velocidad que ganas al dormir. Junta todo:
--   x pase Cama King Size  x renacimientos  x almohada  x estela   (se multiplican)
--   x (1 + racha diaria + grupo + Premium + amigos)                (bonos que se suman)
--   x sueño profundo (crece mientras sigues dormido; el Antifaz lo mejora)
-- El total sin el sueño profundo se publica en el Attribute "SleepMult" para el HUD y la tienda.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Cosmetics = require(Shared.Config.Cosmetics)
local Formulas = require(Shared.Formulas)

local DataService = require(script.Parent.DataService)

local BonusService = {}

local notify: (Player, string, any?) -> () = function() end
local inGroup: { [Player]: boolean } = {}
local friendCount: { [Player]: number } = {}

local function equippedMult(data, kind: string): number
	local id = data.Equipped and data.Equipped[kind]
	local item = id and Cosmetics[kind][id]
	return if item then item.Mult else 1
end

-- Bonos que se suman: devuelve el +% total
function BonusService.additive(player: Player, data): number
	local b = GameConfig.Bonuses
	local total = math.min((data.Streak or 0) * b.StreakEach, b.StreakMax)
	if inGroup[player] then
		total += b.Group
	end
	if player.MembershipType == Enum.MembershipType.Premium then
		total += b.Premium
	end
	total += math.min((friendCount[player] or 0) * b.FriendEach, b.FriendMax)
	return total
end

-- Multiplicador total sin el sueño profundo
function BonusService.staticMultiplier(player: Player, data): number
	local mult = DataService.passValue(player, "SleepMultiplier", 1)
	mult *= Formulas.rebirthMultiplier(data.Rebirths or 0)
	mult *= equippedMult(data, "Pillow")
	mult *= equippedMult(data, "Trail")
	mult *= 1 + BonusService.additive(player, data)
	return math.floor(mult * 100 + 0.5) / 100
end

-- Multiplicador para este tick de cama (incluye el sueño profundo)
function BonusService.sleepMultiplier(player: Player, data): number
	local session = DataService.getSession(player)
	local since = session and session.SleepSince
	local deep = 1
	if since then
		local hasMask = DataService.passValue(player, "DeepSleep", 0) > 0
		deep = Formulas.deepSleepMultiplier(os.clock() - since, hasMask)
	end
	return BonusService.staticMultiplier(player, data) * deep
end

-- ===== Racha diaria =====
local function updateStreak(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local today = math.floor(os.time() / 86400)
	if data.LastDay == today then
		return
	end
	DataService.update(player, function(d)
		if d.LastDay == today - 1 then
			d.Streak = (d.Streak or 0) + 1
		else
			d.Streak = 1
		end
		d.LastDay = today
	end)
	local b = GameConfig.Bonuses
	local pct = math.floor(math.min(data.Streak * b.StreakEach, b.StreakMax) * 100 + 0.5)
	task.delay(4, function()
		if player.Parent then
			notify(player, "notify.streak", { n = data.Streak, pct = pct })
		end
	end)
end

-- ===== Grupo y amigos =====
local function checkGroup(player: Player)
	local id = GameConfig.Bonuses.GroupId
	if id and id ~= 0 then
		local ok, result = pcall(player.IsInGroup, player, id)
		inGroup[player] = ok and result == true
	end
end

local function recountFriends()
	local list = Players:GetPlayers()
	for _, player in list do
		local count = 0
		for _, other in list do
			if other ~= player then
				local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
				if ok and isFriend then
					count += 1
				end
			end
		end
		if friendCount[player] ~= count then
			friendCount[player] = count
			DataService.sync(player)
		end
	end
end

function BonusService.init(notifyFn)
	notify = notifyFn
	DataService.SleepMultHook = BonusService.staticMultiplier

	DataService.Loaded:Connect(function(player)
		checkGroup(player)
		updateStreak(player)
		task.spawn(recountFriends)
		DataService.sync(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		inGroup[player] = nil
		friendCount[player] = nil
		task.defer(recountFriends)
	end)
end

return BonusService
