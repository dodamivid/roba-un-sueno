-- Helpers para crear interfaz por código con un estilo consistente.
local UI = {}

UI.Theme = {
	Font = Enum.Font.FredokaOne,
	Panel = Color3.fromRGB(34, 28, 64),
	PanelLight = Color3.fromRGB(56, 46, 102),
	Accent = Color3.fromRGB(140, 110, 255),
	Good = Color3.fromRGB(90, 210, 140),
	Disabled = Color3.fromRGB(90, 90, 110),
	Gold = Color3.fromRGB(255, 210, 90),
	Text = Color3.fromRGB(245, 240, 255),
	SubText = Color3.fromRGB(190, 180, 230),
}

function UI.new(className: string, props, children: { Instance }?)
	local inst = Instance.new(className)
	for key, value in props or {} do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UI.corner(radius: number?)
	return UI.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UI.stroke(color: Color3?, thickness: number?)
	return UI.new("UIStroke", {
		Color = color or Color3.new(0, 0, 0),
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UI.padding(px: number)
	return UI.new("UIPadding", {
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
	})
end

function UI.label(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = UI.Theme.Font,
		TextColor3 = UI.Theme.Text,
		TextScaled = true,
		TextStrokeTransparency = 0.6,
	}
	local maxText = props.MaxTextSize or 28
	props.MaxTextSize = nil
	for k, v in props do
		defaults[k] = v
	end
	return UI.new("TextLabel", defaults, { UI.new("UITextSizeConstraint", { MaxTextSize = maxText }) })
end

function UI.button(props)
	local defaults = {
		AutoButtonColor = true,
		BackgroundColor3 = UI.Theme.Accent,
		Font = UI.Theme.Font,
		TextColor3 = UI.Theme.Text,
		TextScaled = true,
	}
	local maxText = props.MaxTextSize or 24
	props.MaxTextSize = nil
	for k, v in props do
		defaults[k] = v
	end
	return UI.new("TextButton", defaults, {
		UI.corner(10),
		UI.stroke(Color3.fromRGB(20, 10, 40), 2),
		UI.padding(6),
		UI.new("UITextSizeConstraint", { MaxTextSize = maxText }),
	})
end

return UI
