local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Toast")
local stats = player:WaitForChild("leaderstats")
local lira = stats:WaitForChild("Lira")

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function box(name, position, size, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = position
	label.Size = size
	label.BackgroundColor3 = color
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextWrapped = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = label
	label.Parent = gui
	return label
end

local money = box("Money", UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.3, 0.07), Color3.fromRGB(46, 154, 160))
local goal = box("Goal", UDim2.fromScale(0.5, 0.1), UDim2.fromScale(0.4, 0.05), Color3.fromRGB(143, 96, 62))
local toast = box("Toast", UDim2.fromScale(0.5, 0.17), UDim2.fromScale(0.6, 0.08), Color3.fromRGB(176, 58, 46))
toast.Visible = false

local function update()
	money.Text = string.format("%d lira  (+%d/s)", lira.Value, math.floor(player:GetAttribute("Income") or 0))
	goal.Text = "Next: " .. (player:GetAttribute("Goal") or "...")
end

lira.Changed:Connect(update)
player:GetAttributeChangedSignal("Goal"):Connect(update)
player:GetAttributeChangedSignal("Income"):Connect(update)
update()

local shown = 0
remote.OnClientEvent:Connect(function(text)
	shown += 1
	local mine = shown
	toast.Text = text
	toast.Visible = true
	task.delay(4, function()
		if mine == shown then
			toast.Visible = false
		end
	end)
end)
