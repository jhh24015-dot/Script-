-- Hot Potato - Fly + Noclip + Speed - new UI, ASCII only
-- Android/Delta. Paste, execute.

print("[HP] booting")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local guiParent = player:WaitForChild("PlayerGui", 10) or player

local state = { fly = false, noclip = false, speed = false }
local speedValue = 32
local flySpeed = 55
local savedParts = {}
local oldCanCollide = {}
local flyVel = nil
local flyGyro = nil
local uiOpen = true

-- helpers

local function getChar()
    local c = player.Character
    if c and c:FindFirstChildOfClass("Humanoid") then return c end
    return nil
end

local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- NOCLIP

local function applyNoclip()
    local char = getChar()
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            savedParts[d] = true
            oldCanCollide[d] = d.CanCollide
            d.CanCollide = false
        end
    end
    local hrp = getHRP()
    if hrp then hrp.CanCollide = false end
end

local function removeNoclip()
    for part, old in pairs(oldCanCollide) do
        if part and part.Parent then
            pcall(function() part.CanCollide = old end)
        end
    end
    oldCanCollide = {}
    savedParts = {}
end

-- FLY

local function startFly()
    local char = getChar()
    local hrp = getHRP()
    if not char or not hrp then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = true end

    if flyVel then flyVel:Destroy() end
    if flyGyro then flyGyro:Destroy() end

    flyVel = Instance.new("BodyVelocity")
    flyVel.Name = "HPV FlyVel"
    flyVel.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyVel.Velocity = Vector3.zero
    flyVel.P = 1250
    flyVel.Parent = hrp

    flyGyro = Instance.new("BodyGyro")
    flyGyro.Name = "HPV FlyGyro"
    flyGyro.MaxTorque = Vector3.new(4e4, 4e4, 4e4)
    flyGyro.P = 10
    flyGyro.D = 50
    flyGyro.CFrame = hrp.CFrame
    flyGyro.Parent = hrp
end

local function stopFly()
    local char = getChar()
    local hrp = getHRP()
    if flyVel then pcall(function() flyVel:Destroy() end) flyVel = nil end
    if flyGyro then pcall(function() flyGyro:Destroy() end) flyGyro = nil end
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = false end
    end
    if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
end

-- FLY loop: WASD + arrows move horizontally, E/Up = up, Q/Down = down
RunService.Heartbeat:Connect(function()
    if not state.fly then return end
    local hrp = getHRP()
    if not hrp or not flyVel or not flyGyro then return end
    local cam = workspace.CurrentCamera
    if not cam then return end

    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        move += Vector3.new(0, 1, 0)
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        move -= Vector3.new(0, 1, 0)
    end

    if move.Magnitude > 0 then
        flyVel.Velocity = move.Unit * flySpeed
    else
        flyVel.Velocity = Vector3.zero
    end
    flyGyro.CFrame = CFrame.new(hrp.Position, hrp.Position + cam.CFrame.LookVector)
end)

-- SPEED

local function applySpeed()
    local char = getChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = speedValue
        hum.JumpPower = 50
        hum.UseJumpPower = true
    end
end

local function restoreSpeed()
    local char = getChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
        hum.UseJumpPower = true
    end
end

-- NOCLIP loop — keeps CanCollide false if new parts appear
RunService.Heartbeat:Connect(function()
    if not state.noclip then return end
    local char = getChar()
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and d.CanCollide then
            if oldCanCollide[d] == nil then
                oldCanCollide[d] = d.CanCollide
            end
            d.CanCollide = false
        end
    end
    local hrp = getHRP()
    if hrp and hrp.CanCollide then hrp.CanCollide = false end
end)

-- reapply on respawn
player.CharacterAdded:Connect(function()
    task.wait(1)
    if state.fly then startFly() end
    if state.noclip then applyNoclip() end
    if state.speed then applySpeed() end
end)

-- UI — new look: neon accent, tabbed, compact

local gui = Instance.new("ScreenGui")
gui.Name = "HotPotatoBench"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local toggleFloat = Instance.new("TextButton")
toggleFloat.Size = UDim2.new(0, 46, 0, 46)
toggleFloat.Position = UDim2.new(0, 12, 0.5, -23)
toggleFloat.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
toggleFloat.BorderSizePixel = 0
toggleFloat.Text = "HP"
toggleFloat.TextColor3 = Color3.fromRGB(0, 230, 200)
toggleFloat.Font = Enum.Font.GothamBold
toggleFloat.TextSize = 14
toggleFloat.Visible = false
toggleFloat.Active = true
toggleFloat.Draggable = true
toggleFloat.Parent = gui
Instance.new("UICorner", toggleFloat).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", toggleFloat).Color = Color3.fromRGB(0, 230, 200)
toggleFloat:FindFirstChildOfClass("UIStroke").Thickness = 1.5

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 230, 0, 300)
panel.Position = UDim2.new(0.5, -115, 0.5, -150)
panel.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(0, 230, 200)
panelStroke.Thickness = 1.5
panelStroke.Transparency = 0.4
panelStroke.Parent = panel

-- header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 46)
header.BackgroundTransparency = 1
header.Parent = panel

local titleDot = Instance.new("Frame")
titleDot.Size = UDim2.new(0, 8, 0, 8)
titleDot.Position = UDim2.new(0, 18, 0, 20)
titleDot.BackgroundColor3 = Color3.fromRGB(0, 230, 200)
titleDot.BorderSizePixel = 0
titleDot.Parent = header
Instance.new("UICorner", titleDot).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 46)
title.Position = UDim2.new(0, 32, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Hot Potato"
title.TextColor3 = Color3.fromRGB(235, 235, 240)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Parent = header

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.new(0, 30, 0, 30)
hideBtn.Position = UDim2.new(1, -40, 0, 8)
hideBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
hideBtn.BorderSizePixel = 0
hideBtn.Text = "-"
hideBtn.TextColor3 = Color3.fromRGB(200, 200, 210)
hideBtn.Font = Enum.Font.GothamBold
hideBtn.TextSize = 15
hideBtn.Parent = header
Instance.new("UICorner", hideBtn).CornerRadius = UDim.new(0, 8)
hideBtn.MouseButton1Click:Connect(function()
    panel.Visible = false
    toggleFloat.Visible = true
end)
toggleFloat.MouseButton1Click:Connect(function()
    panel.Visible = true
    toggleFloat.Visible = false
end)

-- divider
local div = Instance.new("Frame")
div.Size = UDim2.new(1, -36, 0, 1)
div.Position = UDim2.new(0, 18, 0, 46)
div.BackgroundColor3 = Color3.fromRGB(0, 230, 200)
div.BackgroundTransparency = 0.75
div.BorderSizePixel = 0
div.Parent = panel

-- toggle row builder
local function makeRow(y, label, key, onToggle)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -36, 0, 44)
    row.Position = UDim2.new(0, 18, 0, y)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    row.BorderSizePixel = 0
    row.Parent = panel
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -70, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(220, 220, 230)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.Parent = row

    local sw = Instance.new("TextButton")
    sw.Size = UDim2.new(0, 48, 0, 26)
    sw.Position = UDim2.new(1, -58, 0.5, -13)
    sw.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
    sw.BorderSizePixel = 0
    sw.Text = "OFF"
    sw.TextColor3 = Color3.fromRGB(150, 150, 160)
    sw.Font = Enum.Font.GothamBold
    sw.TextSize = 11
    sw.Parent = row
    Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 230, 200)
    stroke.Thickness = 1
    stroke.Transparency = 0.7
    stroke.Parent = sw

    sw.MouseButton1Click:Connect(function()
        state[key] = not state[key]
        if state[key] then
            sw.Text = "ON"
            sw.BackgroundColor3 = Color3.fromRGB(0, 190, 165)
            sw.TextColor3 = Color3.fromRGB(10, 10, 14)
            stroke.Transparency = 0
        else
            sw.Text = "OFF"
            sw.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
            sw.TextColor3 = Color3.fromRGB(150, 150, 160)
            stroke.Transparency = 0.7
        end
        if onToggle then onToggle(state[key]) end
    end)

    return sw
end

makeRow(58, "Fly", "fly", function(on)
    if on then startFly() else stopFly() end
end)

makeRow(106, "Noclip", "noclip", function(on)
    if on then applyNoclip() else removeNoclip() end
end)

makeRow(154, "Speed", "speed", function(on)
    if on then applySpeed() else restoreSpeed() end
end)

-- speed slider row
local speedLbl = Instance.new("TextLabel")
speedLbl.Size = UDim2.new(1, -36, 0, 16)
speedLbl.Position = UDim2.new(0, 18, 0, 208)
speedLbl.BackgroundTransparency = 1
speedLbl.Text = "Speed: " .. speedValue
speedLbl.TextColor3 = Color3.fromRGB(160, 160, 175)
speedLbl.TextXAlignment = Enum.TextXAlignment.Left
speedLbl.Font = Enum.Font.Gotham
speedLbl.TextSize = 11
speedLbl.Parent = panel

local speedRow = Instance.new("Frame")
speedRow.Size = UDim2.new(1, -36, 0, 26)
speedRow.Position = UDim2.new(0, 18, 0, 228)
speedRow.BackgroundTransparency = 1
speedRow.Parent = panel

local speedVals = {16, 32, 48, 64, 100}
local speedBtns = {}
for i, v in ipairs(speedVals) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1/5, -3, 1, 0)
    b.Position = UDim2.new((i-1)/5, 0, 0, 0)
    b.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    b.BorderSizePixel = 0
    b.Text = tostring(v)
    b.TextColor3 = Color3.fromRGB(150, 150, 160)
    b.Font = Enum.Font.Gotham
    b.TextSize = 10
    b.Parent = speedRow
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(function()
        speedValue = v
        speedLbl.Text = "Speed: " .. v
        for _, bb in ipairs(speedBtns) do
            bb.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
            bb.TextColor3 = Color3.fromRGB(150, 150, 160)
        end
        b.BackgroundColor3 = Color3.fromRGB(0, 190, 165)
        b.TextColor3 = Color3.fromRGB(10, 10, 14)
        if state.speed then applySpeed() end
    end)
    table.insert(speedBtns, b)
end
speedBtns[2].BackgroundColor3 = Color3.fromRGB(0, 190, 165)
speedBtns[2].TextColor3 = Color3.fromRGB(10, 10, 14)

local tip = Instance.new("TextLabel")
tip.Size = UDim2.new(1, -36, 0, 20)
tip.Position = UDim2.new(0, 18, 0, 262)
tip.BackgroundTransparency = 1
tip.Text = "Fly: WASD + E/Q or Space/Ctrl"
tip.TextColor3 = Color3.fromRGB(110, 110, 125)
tip.TextXAlignment = Enum.TextXAlignment.Left
tip.Font = Enum.Font.Gotham
tip.TextSize = 9
tip.Parent = panel

-- RightShift toggle UI
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        panel.Visible = not panel.Visible
        toggleFloat.Visible = not panel.Visible
    end
end)

print("[HP] ready")
