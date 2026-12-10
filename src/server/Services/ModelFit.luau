-- Ayudas para acomodar modelos generados (Studio /generate), que llegan con el pivote y la
-- orientación "como sea":
--   orient: gira el modelo según la forma de su caja (p. ej. lo más delgado hacia arriba = acostado)
--   scaleLongest: escala para que su lado más largo mida N
--   place: lo coloca por su caja (centro o base), no por su pivote
local ModelFit = {}

local WORLD = { X = Vector3.xAxis, Y = Vector3.yAxis, Z = Vector3.zAxis }

-- rule = { Thin = "X"|"Y"|"Z", Long = "X"|"Y"|"Z", Yaw = grados? }
-- Lleva el eje más delgado de la caja a Thin y el más largo a Long (en el marco de `at`), y
-- luego aplica Yaw (giro extra alrededor de Y) para afinar a mano desde la config.
function ModelFit.orient(model: Model, at: CFrame, rule)
	local box, size = model:GetBoundingBox()
	local rot = box - box.Position
	local axes = {
		{ Dir = rot.XVector, Len = size.X },
		{ Dir = rot.YVector, Len = size.Y },
		{ Dir = rot.ZVector, Len = size.Z },
	}
	table.sort(axes, function(a, b)
		return a.Len < b.Len
	end)
	local target = at - at.Position
	if rule and rule.Thin and rule.Long and rule.Thin ~= rule.Long then
		local thinTo = target:VectorToWorldSpace(WORLD[rule.Thin])
		local longTo = target:VectorToWorldSpace(WORLD[rule.Long])
		-- rotación que lleva thin->thinTo y long->longTo (completa el tercer eje con producto cruz)
		local fromThin, fromLong = axes[1].Dir, axes[3].Dir
		local from = CFrame.fromMatrix(Vector3.zero, fromLong, fromThin, fromLong:Cross(fromThin))
		local to = CFrame.fromMatrix(Vector3.zero, longTo, thinTo, longTo:Cross(thinTo))
		local delta = to * from:Inverse()
		local center = box.Position
		model:PivotTo(CFrame.new(center) * delta * CFrame.new(-center) * model:GetPivot())
	else
		-- sin regla: sólo toma la orientación de `at`
		local center = box.Position
		local delta = target * rot:Inverse()
		model:PivotTo(CFrame.new(center) * delta * CFrame.new(-center) * model:GetPivot())
	end
	local yaw = rule and rule.Yaw
	if yaw and yaw ~= 0 then
		local b = model:GetBoundingBox()
		local turn = CFrame.fromAxisAngle(target.YVector, math.rad(yaw))
		model:PivotTo(CFrame.new(b.Position) * turn * CFrame.new(-b.Position) * model:GetPivot())
	end
end

function ModelFit.scaleLongest(model: Model, length: number)
	local _, size = model:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z, 0.01)
	model:ScaleTo(model:GetScale() * length / longest)
end

-- Coloca la caja del modelo en `at`: anchor "bottom" apoya la base; si no, centra.
-- (Usa la caja alineada al mundo para que "abajo" sea abajo de verdad.)
function ModelFit.place(model: Model, at: CFrame, anchor: string?)
	local minV, maxV = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local half = p.ExtentsSize / 2
			minV = minV:Min(p.Position - half)
			maxV = maxV:Max(p.Position + half)
		end
	end
	if minV.X == math.huge then
		return
	end
	local center = (minV + maxV) / 2
	local current = if anchor == "bottom" then Vector3.new(center.X, minV.Y, center.Z) else center
	model:PivotTo(model:GetPivot() + (at.Position - current))
end

-- Caja alineada al mundo usando las piezas visibles (ignora raíces invisibles)
local function worldBox(model: Model): (Vector3, Vector3)
	local minV, maxV = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local half = p.ExtentsSize / 2
			minV = minV:Min(p.Position - half)
			maxV = maxV:Max(p.Position + half)
		end
	end
	return minV, maxV
end

local function rotateAboutCenter(model: Model, rotation: CFrame)
	local minV, maxV = worldBox(model)
	local center = (minV + maxV) / 2
	model:PivotTo(CFrame.new(center) * rotation * CFrame.new(-center) * model:GetPivot())
end

-- Acuesta el modelo probando giros de 90° y quedándose con el que queda MÁS BAJITO
-- (mide las piezas reales, no el pivote). Luego lo gira para que su lado largo quede en X.
function ModelFit.layFlat(model: Model)
	local options = { CFrame.identity, CFrame.Angles(math.rad(90), 0, 0), CFrame.Angles(0, 0, math.rad(90)) }
	local best, bestHeight = CFrame.identity, math.huge
	local start = model:GetPivot()
	for _, rotation in options do
		model:PivotTo(start)
		rotateAboutCenter(model, rotation)
		local minV, maxV = worldBox(model)
		local height = maxV.Y - minV.Y
		if height < bestHeight - 0.01 then
			best, bestHeight = rotation, height
		end
	end
	model:PivotTo(start)
	rotateAboutCenter(model, best)
	local minV, maxV = worldBox(model)
	if (maxV.Z - minV.Z) > (maxV.X - minV.X) then
		rotateAboutCenter(model, CFrame.Angles(0, math.rad(90), 0))
	end
end

-- ===== Ajuste manual (herramienta 🧩 del modo prueba) =====
-- cfg = { Rot = {x, y, z} grados, Up = studs extra hacia arriba, Size = lado más largo }
-- Viene de workspace Attribute "DevFit_<nombre>" (en vivo) o de GameConfig.ItemFit.Manual[nombre].
local HttpService = game:GetService("HttpService")

function ModelFit.manualFor(name: string)
	local raw = workspace:GetAttribute("DevFit_" .. name)
	if type(raw) == "string" and raw ~= "" then
		local ok, value = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and type(value) == "table" then
			return value
		end
	end
	local GameConfig = require(game:GetService("ReplicatedStorage").Shared.Config.GameConfig)
	local manual = GameConfig.ItemFit.Manual
	return manual and manual[name] or nil
end

function ModelFit.manual(model: Model, at: CFrame, cfg, defaultSize: number, anchor: string?)
	local frame = at - at.Position
	model:PivotTo(CFrame.new(at.Position) * frame)
	local rot = cfg.Rot or { 0, 0, 0 }
	local turn = frame * CFrame.Angles(math.rad(rot[1] or 0), math.rad(rot[2] or 0), math.rad(rot[3] or 0)) * frame:Inverse()
	rotateAboutCenter(model, turn)
	ModelFit.scaleLongest(model, cfg.Size or defaultSize)
	ModelFit.place(model, at + Vector3.new(0, cfg.Up or 0, 0), anchor)
end

-- Todo junto
function ModelFit.fit(model: Model, at: CFrame, length: number, rule, anchor: string?)
	ModelFit.scaleLongest(model, length)
	ModelFit.orient(model, at, rule)
	ModelFit.place(model, at, anchor)
end

return ModelFit
