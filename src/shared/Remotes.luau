-- Crea (servidor) u obtiene (cliente) los remotes del juego.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER_NAME = "Remotes"
local DEFINITIONS = {
	Request = "RemoteFunction", -- cliente pide una acción (comprar, mejorar...)
	Notify = "RemoteEvent", -- servidor manda un aviso {key, args}
	Effect = "RemoteEvent", -- servidor pide un efecto local (ej. "Knockback", dirección)
}

local Remotes = {}

local function getFolder(): Folder
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
		for name, className in DEFINITIONS do
			if not folder:FindFirstChild(name) then
				local remote = Instance.new(className)
				remote.Name = name
				remote.Parent = folder
			end
		end
		return folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

function Remotes.get(name: string): Instance
	local folder = getFolder()
	if RunService:IsServer() then
		return folder:FindFirstChild(name) :: Instance
	end
	return folder:WaitForChild(name)
end

return Remotes
