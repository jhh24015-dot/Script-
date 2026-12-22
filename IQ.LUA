-- IQ Hub - self-contained, ASCII only
-- Loader: loadstring(game:HttpGet("RAW_URL"))()

print("[HUB] booting")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local guiParent = player:WaitForChild("PlayerGui", 10) or player

local state = { speed = false, steal = false, lock = false, speedMult = 2 }
local BASE_WALK = 16
local stealRunning = false
local lockRunning = false
local speedRunning = false

local function getChar()
    local c = player.Character
    if c and c:FindFirstChildOfClass("Humanoid") then return c end
    return nil
end

local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function safeTP(pos)
    local hrp = getHRP()
    if not hrp then return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.CFrame = CFrame.new(pos)
end

local function firePrompt(prompt)
    if not prompt or not prompt.Parent then return end
    pcall(function()
        prompt.MaxActivationDistance = 1000000
        prompt.RequiresLineOfSight = false
    end)
    pcall(function()
        if fireproximityprompt then fireproximityprompt(prompt) end
    end)
    pcall(function()
        prompt:InputHoldBegin()
        task.wait(0.15)
        prompt:InputHoldEnd()
    end)
end

local function getBases() return workspace:FindFirstChild("Bases") end

local function getBaseOwner(base)
    local o = base:FindFirstChild("Owner") or base:FindFirstChild("OwnerId")
    if o then return o.Value end
    return base:GetAttribute("OwnerId") or base:GetAttribute("Owner")
end

local function isMyBase(base)
    local o = getBaseOwner(base)
    if not o then return false end
    return o == player or o == player.UserId or o == player.Name
end

local function getMyBase()
    local bases = getBases()
    if not bases then return nil end
    for _, b in ipairs(bases:GetChildren()) do
        if isMyBase(b) then return b end
    end
    return nil
end

local function speedLoop()
    if speedRunning then return end
    speedRunning = true
    while state.speed do
        local hrp = getHRP()
        local char = getChar()
        if hrp and char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = BASE_WALK
                local dir = hum.MoveDirection
                if dir.Magnitude > 0.05 then
                    local target = BASE_WALK * state.speedMult
                    hrp.AssemblyLinearVelocity = Vector3.new(
                        dir.X * target,
                        hrp.AssemblyLinearVelocity.Y,
                        dir.Z * target
                    )
                end
            end
        end
        RunService.Heartbeat:Wait()
    end
    speedRunning = false
end

local function isStealPrompt(prompt)
    local text = ((prompt.ObjectText or "") .. " " .. (prompt.ActionText or "") .. " " .. prompt.Name):lower()
    if text:find("lock") or text:find("defend") or text:find("shield") then return false end
    return true
end

local function stealLoop()
    if stealRunning then return end
    stealRunning = true
    while state.steal do
        local bases = getBases()
        if bases then
            for _, b in ipairs(bases:GetChildren()) do
                if not isMyBase(b) and state.steal then
                    for _, d in ipairs(b:GetDescendants()) do
                        if not state.steal then break end
                        if d:IsA("ProximityPrompt") and d.Enabled and isStealPrompt(d) then
                            local part = d.Parent
                            if part and not part:IsA("BasePart") then
                                part = part:FindFirstChildWhichIsA("BasePart", true)
                            end
                            if part and part:IsA("BasePart") then
                                safeTP(part.Position + Vector3.new(0, 1.5, 0))
                                task.wait(0.15)
                                firePrompt(d)
                                task.wait(2.0)
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.2)
    end
    stealRunning = false
end

local function isBaseLocked(base)
    for _, d in ipairs(base:GetDescendants()) do
        if d:IsA("BoolValue") and d.Name:lower():find("lock") and d.Value then return true end
    end
    return false
end

local function lockLoop()
    if lockRunning then return end
    lockRunning = true
    while state.lock do
        local base = getMyBase()
        if base and not isBaseLocked(base) then
            for _, d in ipairs(base:GetDescendants()) do
                if d:IsA("ProximityPrompt") and d.Enabled then
                    local text = ((d.ObjectText or "") .. " " .. (d.ActionText or "") .. " " .. d.Name):lower()
                    if text:find("lock") or text:find("defend") or text:find("shield") then
                        local part = d.Parent
                        if part and not part:IsA("BasePart") then
                            part = part:FindFirstChildWhichIsA("BasePart", true)
                        end
                        if part and part:IsA("BasePart") then
                            safeTP(part.Position + Vector3.new(0, 1.5, 0))
                            task.wait(0.15)
                            firePrompt(d)
                            task.wait(0.6)
                        end
                        break
                    end
                end
            end
        end
        task.wait(0.6)
    end
    lockRunning = false
end

local gui = Instance.new("ScreenGui")
gui.Name = "IQHub"
gui.ResetOnSpawn = false
gui.Parent = guiParent

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 260, 0, 340)
main.Position = UDim2.new(0.5, -130, 0.5, -170)
main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local titleBar = Instance.new("TextLabel")
titleBar.Size = UDim2.new(1, 0, 0, 28)
titleBar.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
titleBar.BorderSizePixel = 0
titleBar.Text = "  IQ Hub"
titleBar.TextColor3 = Color3.fromRGB(230, 230, 235)
titleBar.TextXAlignment = Enum.TextXAlignment.Left
titleBar.Font = Enum.Font.Code
titleBar.TextSize = 13
titleBar.Parent = main

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -28, 0, 0)
closeBtn.BackgroundColor3 = Color3.fromRGB(55, 30, 30)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(230, 150, 150)
closeBtn.Font = Enum.Font.Code
closeBtn.TextSize = 13
closeBtn.Parent = main
closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

local function makeToggle(label, y, key, loopFn)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 34)
    btn.Position = UDim2.new(0, 8, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. label .. "  [OFF]"
    btn.TextColor3 = Color3.fromRGB(180, 180, 190)
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Font = Enum.Font.Code
    btn.TextSize = 12
    btn.Parent = main
    btn.MouseButton1Click:Connect(function()
        state[key] = not state[key]
        if state[key] then
            btn.Text = "  " .. label .. "  [ON]"
            btn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
            btn.TextColor3 = Color3.fromRGB(220, 255, 220)
            if loopFn then task.spawn(loopFn) end
        else
            btn.Text = "  " .. label .. "  [OFF]"
            btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
            btn.TextColor3 = Color3.fromRGB(180, 180, 190)
        end
    end)
    return btn
end

makeToggle("Speed Boost", 40, "speed", speedLoop)
makeToggle("Auto Steal", 80, "steal", stealLoop)
makeToggle("Auto Lock", 120, "lock", lockLoop)

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -16, 0, 20)
speedLabel.Position = UDim2.new(0, 8, 0, 164)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed x" .. state.speedMult
speedLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Font = Enum.Font.Code
speedLabel.TextSize = 11
speedLabel.Parent = main

local multRow = Instance.new("Frame")
multRow.Size = UDim2.new(1, -16, 0, 26)
multRow.Position = UDim2.new(0, 8, 0, 188)
multRow.BackgroundTransparency = 1
multRow.Parent = main

local mults = {1.5, 2, 2.5, 3, 4, 5, 10}
local multButtons = {}
for i, m in ipairs(mults) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1/7, -2, 1, 0)
    b.Position = UDim2.new((i-1)/7, 0, 0, 0)
    b.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
    b.BorderSizePixel = 0
    b.Text = tostring(m)
    b.TextColor3 = Color3.fromRGB(180, 180, 190)
    b.Font = Enum.Font.Code
    b.TextSize = 10
    b.Parent = multRow
    b.MouseButton1Click:Connect(function()
        state.speedMult = m
        speedLabel.Text = "Speed x" .. m
        for _, bb in ipairs(multButtons) do
            bb.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
            bb.TextColor3 = Color3.fromRGB(180, 180, 190)
        end
        b.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
        b.TextColor3 = Color3.fromRGB(220, 255, 220)
    end)
    table.insert(multButtons, b)
end
multButtons[2].BackgroundColor3 = Color3.fromRGB(40, 90, 50)
multButtons[2].TextColor3 = Color3.fromRGB(220, 255, 220)

local note = Instance.new("TextLabel")
note.Size = UDim2.new(1, -16, 0, 60)
note.Position = UDim2.new(0, 8, 0, 224)
note.BackgroundTransparency = 1
note.Text = "Loaded via loadstring from GitHub.\nToggle on/off, drag the title bar."
note.TextColor3 = Color3.fromRGB(110, 110, 120)
note.Font = Enum.Font.Code
note.TextSize = 9
note.TextXAlignment = Enum.TextXAlignment.Left
note.TextYAlignment = Enum.TextYAlignment.Top
note.TextWrapped = true
note.Parent = main

print("[HUB] ready")
