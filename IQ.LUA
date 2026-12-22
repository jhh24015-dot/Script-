-- IQ Hub + Skin - merged, ASCII only
-- Loader: loadstring(game:HttpGet("https://raw.githubusercontent.com/jhh24015-dot/Script-/main/IQ.LUA"))()

print("[HUB] booting")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local guiParent = player:WaitForChild("PlayerGui", 10) or player

local state = {
    speed = false, steal = false, lock = false, speedMult = 2,
    skin = false, glow = true, aura = true, trail = true,
}

local BASE_WALK = 16
local stealRunning = false
local lockRunning = false
local speedRunning = false
local skinFolder = nil
local skinAttachments = {}
local skinTrails = {}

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

-- speed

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

-- steal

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

-- lock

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

-- skin

local function clearSkin()
    if skinFolder then
        pcall(function() skinFolder:Destroy() end)
        skinFolder = nil
    end
    for _, a in ipairs(skinAttachments) do pcall(function() a:Destroy() end) end
    skinAttachments = {}
    for _, t in ipairs(skinTrails) do pcall(function() t:Destroy() end) end
    skinTrails = {}
end

local function buildGlow(char)
    local h = Instance.new("Highlight")
    h.Name = "SkinGlow"
    h.Adornee = char
    h.FillColor = Color3.fromRGB(120, 200, 255)
    h.FillTransparency = 0.6
    h.OutlineColor = Color3.fromRGB(0, 170, 255)
    h.OutlineTransparency = 0.1
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = skinFolder
end

local function buildAura(hrp)
    local att = Instance.new("Attachment")
    att.Name = "SkinAuraAtt"
    att.Position = Vector3.new(0, 0, 0)
    att.Parent = hrp
    table.insert(skinAttachments, att)
    local pe = Instance.new("ParticleEmitter")
    pe.Name = "SkinAura"
    pe.Texture = "rbxassetid://2418764281"
    pe.Color = ColorSequence.new(Color3.fromRGB(0, 200, 255), Color3.fromRGB(200, 100, 255))
    pe.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.5),
        NumberSequenceKeypoint.new(1, 0),
    })
    pe.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.3),
        NumberSequenceKeypoint.new(0.7, 0.7),
        NumberSequenceKeypoint.new(1, 1),
    })
    pe.Rate = 25
    pe.Lifetime = NumberRange.new(0.6, 1.0)
    pe.Speed = NumberRange.new(1, 3)
    pe.SpreadAngle = Vector2.new(180, 180)
    pe.Acceleration = Vector3.new(0, 1.5, 0)
    pe.LightEmission = 1
    pe.LightInfluence = 0
    pe.Parent = att
end

local function buildTrail(hrp)
    local a0 = Instance.new("Attachment")
    a0.Name = "SkinTrailA0"
    a0.Position = Vector3.new(0, 0.4, 0)
    a0.Parent = hrp
    table.insert(skinAttachments, a0)
    local a1 = Instance.new("Attachment")
    a1.Name = "SkinTrailA1"
    a1.Position = Vector3.new(0, -0.4, 0)
    a1.Parent = hrp
    table.insert(skinAttachments, a1)
    local tr = Instance.new("Trail")
    tr.Name = "SkinTrail"
    tr.Attachment0 = a0
    tr.Attachment1 = a1
    tr.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 170, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 100, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 180)),
    })
    tr.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.25),
        NumberSequenceKeypoint.new(1, 1),
    })
    tr.Lifetime = 0.4
    tr.MinLength = 0.1
    tr.FaceCamera = true
    tr.LightEmission = 1
    tr.LightInfluence = 0
    tr.Parent = hrp
    table.insert(skinTrails, tr)
end

local function applySkin()
    local char = getChar()
    local hrp = getHRP()
    if not char or not hrp then return false end
    clearSkin()
    skinFolder = Instance.new("Folder")
    skinFolder.Name = "SkinFolder"
    skinFolder.Parent = char
    if state.glow then buildGlow(char) end
    if state.aura then buildAura(hrp) end
    if state.trail then buildTrail(hrp) end
    state.skin = true
    return true
end

local function removeSkin()
    clearSkin()
    state.skin = false
end

player.CharacterAdded:Connect(function(char)
    task.wait(1)
    if state.skin then applySkin() end
end)

-- UI

local gui = Instance.new("ScreenGui")
gui.Name = "IQHub"
gui.ResetOnSpawn = false
gui.Parent = guiParent

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 260, 0, 470)
main.Position = UDim2.new(0.5, -130, 0.5, -235)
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

-- Main section
local mainHeader = Instance.new("TextLabel")
mainHeader.Size = UDim2.new(1, -16, 0, 18)
mainHeader.Position = UDim2.new(0, 8, 0, 32)
mainHeader.BackgroundTransparency = 1
mainHeader.Text = "  MAIN"
mainHeader.TextColor3 = Color3.fromRGB(120, 170, 230)
mainHeader.TextXAlignment = Enum.TextXAlignment.Left
mainHeader.Font = Enum.Font.Code
mainHeader.TextSize = 10
mainHeader.Parent = main

makeToggle("Speed Boost", 52, "speed", speedLoop)
makeToggle("Auto Steal", 90, "steal", stealLoop)
makeToggle("Auto Lock", 128, "lock", lockLoop)

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -16, 0, 18)
speedLabel.Position = UDim2.new(0, 8, 0, 166)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed x" .. state.speedMult
speedLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Font = Enum.Font.Code
speedLabel.TextSize = 10
speedLabel.Parent = main

local multRow = Instance.new("Frame")
multRow.Size = UDim2.new(1, -16, 0, 24)
multRow.Position = UDim2.new(0, 8, 0, 186)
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

-- Skin section
local skinHeader = Instance.new("TextLabel")
skinHeader.Size = UDim2.new(1, -16, 0, 18)
skinHeader.Position = UDim2.new(0, 8, 0, 222)
skinHeader.BackgroundTransparency = 1
skinHeader.Text = "  SKIN"
skinHeader.TextColor3 = Color3.fromRGB(220, 150, 220)
skinHeader.TextXAlignment = Enum.TextXAlignment.Left
skinHeader.Font = Enum.Font.Code
skinHeader.TextSize = 10
skinHeader.Parent = main

local function makeSkinToggle(label, y, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 26)
    btn.Position = UDim2.new(0, 8, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. label .. "  [ON]"
    btn.TextColor3 = Color3.fromRGB(220, 255, 220)
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Font = Enum.Font.Code
    btn.TextSize = 11
    btn.Parent = main
    btn.MouseButton1Click:Connect(function()
        state[key] = not state[key]
        if state[key] then
            btn.Text = "  " .. label .. "  [ON]"
            btn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
            btn.TextColor3 = Color3.fromRGB(220, 255, 220)
        else
            btn.Text = "  " .. label .. "  [OFF]"
            btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
            btn.TextColor3 = Color3.fromRGB(180, 180, 190)
        end
        if state.skin then applySkin() end
    end)
    return btn
end

makeSkinToggle("Glow", 242, "glow")
makeSkinToggle("Aura", 270, "aura")
makeSkinToggle("Trail", 298, "trail")

local wearBtn = Instance.new("TextButton")
wearBtn.Size = UDim2.new(1, -16, 0, 30)
wearBtn.Position = UDim2.new(0, 8, 0, 330)
wearBtn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
wearBtn.BorderSizePixel = 0
wearBtn.Text = "  WEAR SKIN"
wearBtn.TextColor3 = Color3.fromRGB(230, 255, 230)
wearBtn.TextXAlignment = Enum.TextXAlignment.Left
wearBtn.Font = Enum.Font.Code
wearBtn.TextSize = 12
wearBtn.Parent = main
wearBtn.MouseButton1Click:Connect(function()
    if state.skin then
        removeSkin()
        wearBtn.Text = "  WEAR SKIN"
        wearBtn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
    else
        if applySkin() then
            wearBtn.Text = "  REMOVE SKIN"
            wearBtn.BackgroundColor3 = Color3.fromRGB(90, 40, 40)
        end
    end
end)

local note = Instance.new("TextLabel")
note.Size = UDim2.new(1, -16, 0, 70)
note.Position = UDim2.new(0, 8, 0, 368)
note.BackgroundTransparency = 1
note.Text = "MAIN: speed, steal, lock.\nSKIN: glow, aura, trail - respawn keeps.\ndrag title bar to move."
note.TextColor3 = Color3.fromRGB(110, 110, 120)
note.Font = Enum.Font.Code
note.TextSize = 9
note.TextXAlignment = Enum.TextXAlignment.Left
note.TextYAlignment = Enum.TextYAlignment.Top
note.TextWrapped = true
note.Parent = main

print("[HUB] ready - main + skin")
