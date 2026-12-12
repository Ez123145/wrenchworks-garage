-- Small UI kit: colors, frames, labels, buttons, lists, toasts. Everything scales with the screen.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Ui = {}

Ui.C = {
	bg = Color3.fromRGB(13, 15, 20), panel = Color3.fromRGB(20, 24, 31), panel2 = Color3.fromRGB(29, 34, 44),
	text = Color3.fromRGB(238, 240, 243), muted = Color3.fromRGB(150, 160, 172), accent = Color3.fromRGB(255, 138, 43),
	green = Color3.fromRGB(46, 190, 90), red = Color3.fromRGB(230, 70, 70), blue = Color3.fromRGB(43, 160, 255),
	purple = Color3.fromRGB(123, 77, 255), gold = Color3.fromRGB(255, 208, 43),
}
local C = Ui.C

function Ui.make(class, props, children)
	local o = Instance.new(class)
	for k, v in props or {} do
		if k ~= "Parent" then o[k] = v end
	end
	for _, c in children or {} do c.Parent = o end
	if props and props.Parent then o.Parent = props.Parent end
	return o
end
local make = Ui.make

function Ui.corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, r or 10) })
end
function Ui.pad(n)
	return make("UIPadding", { PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n), PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n) })
end
function Ui.list(gap, horizontal)
	return make("UIListLayout", { Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical })
end

function Ui.panel(props)
	props.BackgroundColor3 = props.BackgroundColor3 or C.panel
	props.BackgroundTransparency = props.BackgroundTransparency or 0.06
	props.BorderSizePixel = 0
	return make("Frame", props, { Ui.corner(props._r or 12) })
end

function Ui.label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or C.text
	props.TextSize = props.TextSize or 16
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextWrapped = if props.TextWrapped == nil then true else props.TextWrapped
	props.RichText = true
	return make("TextLabel", props)
end

function Ui.button(props, onClick)
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextSize = props.TextSize or 16
	props.BackgroundColor3 = props.BackgroundColor3 or C.panel2
	props.AutoButtonColor = true
	props.BorderSizePixel = 0
	props.RichText = true
	local b = make("TextButton", props, { Ui.corner(props._r or 10) })
	if onClick then b.Activated:Connect(onClick) end
	return b
end

function Ui.scroll(props)
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = 6
	props.ScrollBarImageColor3 = C.muted
	props.CanvasSize = UDim2.new()
	props.AutomaticCanvasSize = Enum.AutomaticSize.Y
	return make("ScrollingFrame", props)
end

function Ui.clear(f)
	for _, c in f:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UICorner") and not c:IsA("UIGridLayout") then c:Destroy() end
	end
end

function Ui.money(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return "$" .. out
end

function Ui.init()
	local player = Players.LocalPlayer
	local gui = make("ScreenGui", { Name = "StreetTuners", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, Parent = player:WaitForChild("PlayerGui") })
	Ui.gui = gui
	-- the whole UI is designed for 1280x720 and scaled to the screen
	local root = make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromOffset(1280, 720), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gui })
	local scale = make("UIScale", { Parent = root })
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local s = math.min(v.X / 1280, v.Y / 720)
		scale.Scale = s
		root.Size = UDim2.fromOffset(v.X / s, v.Y / s)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	Ui.root = root
	Ui.toastHolder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 600, 0, 200), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), ZIndex = 50, Parent = root }, { Ui.list(6) })
	Ui.toastHolder.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

function Ui.toast(text, color)
	local t = Ui.panel({ Size = UDim2.fromOffset(560, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.panel2, ZIndex = 50, Parent = Ui.toastHolder })
	Ui.pad(10).Parent = t
	make("UIStroke", { Color = color or C.accent, Thickness = 2, Parent = t })
	Ui.label({ Text = text, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 51, Parent = t })
	task.delay(3.2, function()
		TweenService:Create(t, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		task.wait(0.3)
		t:Destroy()
	end)
end

return Ui
