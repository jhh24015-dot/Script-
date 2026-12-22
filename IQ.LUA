
-- IQ Hub + Skin FULL - all features, ASCII only
-- Loader: loadstring(game:HttpGet("https://raw.githubusercontent.com/jhh24015-dot/Script-/main/IQ.LUA"))()

print("[HUB] booting")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local guiParent = player:WaitForChild("PlayerGui", 10) or player

local BASE_WALK = 16
local state = {
    speed = false, steal = false, lock = false, attack = false,
    speedMult = 2,
    skin = false, glow = true, aura = true, trail = true,
}
local stealTarget = nil
local stealInProgress = false

local stealRunning, lockRunning, speedRunning, attackRunning = false, false, false, false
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
    if pos.Y < -10 or pos.Y > 10000 then return end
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

local function getBaseRegion(base)
    local min, max
    for _, d in ipairs(base:GetDescendants()) do
        if d:IsA("BasePart") then
            local p = d.Position
            if not min then min, max = p, p
            else
                min = Vector3.new(math.min(min.X,p.X), math.min(min.Y,p.Y), math.min(min.Z,p.Z))
                max = Vector3.new(math.max(max.X,p.X), math.max(max.Y,p.Y), math.max(max.Z,p.Z))
            end
        end
    end
    return min, max
end

local function inBox(pos, min, max, pad)
    pad = pad or 10
    return pos.X >= min.X-pad and pos.X <= max.X+pad
       and pos.Z >= min.Z-pad and pos.Z <= max.Z+pad
       and pos.Y >= min.Y-pad and pos.Y <= max.Y+pad
end

local function getBrainrotInBase(base)
    for _, d in ipairs(base:GetChildren()) do
        if d:IsA("Model") and d.Name ~= "Base" then
            for _, dd in ipairs(d:GetDescendants()) do
                if dd:IsA("ProximityPrompt") and dd.Enabled then
                    return d.Name
                end
            end
        end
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
                if not stealInProgress then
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
        end
        RunService.Heartbeat:Wait()
    end
    speedRunning = false
end

-- steal

local function isStealPrompt(prompt)
    local text = ((prompt.ObjectText or "") .. " " .. (prompt.ActionText or "") .. " " .. prompt.Name):lower()
    if text:find("lock") or text:find("defend") or text:find("shield") then return false end
    if text:find("teleport") or text:find("leave") or text:find("sell") then return false end
    return true
end

local function stealFromPrompt(prompt)
    local part = prompt.Parent
    if part and not part:IsA("BasePart") then
        part = part:FindFirstChildWhichIsA("BasePart", true)
    end
    if not part or not part:IsA("BasePart") then return false end

    stealInProgress = true
    safeTP(part.Position + Vector3.new(0, 1.5, 0))
    task.wait(0.2)
    firePrompt(prompt)
    task.wait(2.0)
    if prompt.Parent and prompt.Enabled then
        task.wait(0.3)
        firePrompt(prompt)
        task.wait(1.2)
    end
    stealInProgress = false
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
                    local owner = getBaseOwner(b)
                    local ok = stealTarget == nil
                        or owner == stealTarget
                        or owner == stealTarget.UserId
                        or owner == stealTarget.Name
                    if ok then
                        for _, d in ipairs(b:GetDescendants()) do
                            if not state.steal then break end
                            if d:IsA("ProximityPrompt") and d.Enabled and isStealPrompt(d) then
                                stealFromPrompt(d)
                                break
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
        if d:IsA("IntValue") and d.Name:lower():find("lock") and d.Value == 1 then return true end
    end
    return false
end

local function findLockTrigger(base)
    for _, d in ipairs(base:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled then
            local text = ((d.ObjectText or "") .. " " .. (d.ActionText or "") .. " " .. d.Name):lower()
            if text:find("lock") or text:find("defend") or text:find("shield") or text:find("protect") then
                return d, "prompt"
            end
        end
    end
    for _, d in ipairs(base:GetDescendants()) do
        if d:IsA("ClickDetector") then
            local n = d.Name:lower()
            if n:find("lock") or n:find("defend") or n:find("shield") or n:find("protect") then
                return d, "click"
            end
        end
    end
    for _, d in ipairs(base:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name:lower()
            if (n:find("lock") and not n:find("locked")) or n:find("padlock") or n:find("shield") then
                return d, "part"
            end
        end
    end
    return nil, nil
end

local function lockLoop()
    if lockRunning then return end
    lockRunning = true
    while state.lock do
        local base = getMyBase()
        if base and not isBaseLocked(base) then
            local trigger, kind = findLockTrigger(base)
            if trigger then
                stealInProgress = true
                if kind == "prompt" then
                    local part = trigger.Parent
                    if part and not part:IsA("BasePart") then
                        part = part:FindFirstChildWhichIsA("BasePart", true)
                    end
                    if part and part:IsA("BasePart") then
                        safeTP(part.Position + Vector3.new(0, 1.5, 0))
                        task.wait(0.2)
                        firePrompt(trigger)
                        task.wait(0.8)
                    end
                elseif kind == "click" then
                    local part = trigger.Parent
                    if part and part:IsA("BasePart") then
                        safeTP(part.Position + Vector3.new(0, 1.5, 0))
                        task.wait(0.2)
                        pcall(function() fireclickdetector(trigger) end)
                        task.wait(0.5)
                    end
                elseif kind == "part" then
                    safeTP(trigger.Position + Vector3.new(0, 1, 0))
                    task.wait(0.4)
                    local hrp = getHRP()
                    if hrp then hrp.CFrame = CFrame.new(trigger.Position + Vector3.new(0, 1, 0)) end
                    task.wait(0.4)
                end
                stealInProgress = false
            end
        end
        task.wait(0.6)
    end
    lockRunning = false
end

-- attack

local function findBat()
    local c = player.Character
    if c then
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") then
                local n = t.Name:lower()
                if n:find("bat") or n:find("stick") or n:find("club") or n:find("sword") then return t end
            end
        end
    end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local n = t.Name:lower()
                if n:find("bat") or n:find("stick") or n:find("club") or n:find("sword") then return t end
            end
        end
    end
    return nil
end

local function equipBat()
    local bat = findBat()
    if not bat then return nil end
    if bat.Parent == player.Character then return bat end
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum:EquipTool(bat) end) end
    return findBat()
end

local function attackPlayer(target)
    if not target or not target.Character then return end
    local thrp = target.Character:FindFirstChild("HumanoidRootPart")
    if not thrp then return end
    stealInProgress = true
    safeTP(thrp.Position + Vector3.new(math.random(-2,2), 2, math.random(-2,2)))
    task.wait(0.1)
    local bat = equipBat()
    if bat then
        for i = 1, 3 do
            pcall(function() bat:Activate() end)
            task.wait(0.12)
        end
    end
    stealInProgress = false
end

local function attackLoop()
    if attackRunning then return end
    attackRunning = true
    while state.attack do
        local base = getMyBase()
        if base then
            local min, max = getBaseRegion(base)
            if min and max then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= player and p.Character then
                        local thrp = p.Character:FindFirstChild("HumanoidRootPart")
                        local hum = p.Character:FindFirstChildOfClass("Humanoid")
                        if thrp and hum and hum.Health > 0 then
                            if inBox(thrp.Position, min, max, 15) then
                                attackPlayer(p)
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.15)
    end
    attackRunning = false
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

local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.new(0, 44, 0, 44)
miniBtn.Position = UDim2.new(0, 8, 0.5, -22)
miniBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
miniBtn.BorderSizePixel = 0
miniBtn.Text = "BB"
miniBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
miniBtn.Font = Enum.Font.Code
miniBtn.TextSize = 13
miniBtn.Visible = false
miniBtn.Active = true
miniBtn.Draggable = true
miniBtn.Parent = gui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 250, 0, 520)
main.Position = UDim2.new(0.5, -125, 0.5, -260)
main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local titleBar = Instance.new("TextLabel")
titleBar.Size = UDim2.new(1, -28, 0, 28)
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
    main.Visible = false
    miniBtn.Visible = true
end)
miniBtn.MouseButton1Click:Connect(function()
    main.Visible = true
    miniBtn.Visible = false
end)

local function makeToggle(label, y, key, loopFn)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 26)
    btn.Position = UDim2.new(0, 8, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. label .. "  [OFF]"
    btn.TextColor3 = Color3.fromRGB(180, 180, 190)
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
            if loopFn then task.spawn(loopFn) end
        else
            btn.Text = "  " .. label .. "  [OFF]"
            btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
            btn.TextColor3 = Color3.fromRGB(180, 180, 190)
        end
    end)
    return btn
end

-- MAIN header
local mainHeader = Instance.new("TextLabel")
mainHeader.Size = UDim2.new(1, -16, 0, 16)
mainHeader.Position = UDim2.new(0, 8, 0, 32)
mainHeader.BackgroundTransparency = 1
mainHeader.Text = "  MAIN"
mainHeader.TextColor3 = Color3.fromRGB(120, 170, 230)
mainHeader.TextXAlignment = Enum.TextXAlignment.Left
mainHeader.Font = Enum.Font.Code
mainHeader.TextSize = 10
mainHeader.Parent = main

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -16, 0, 16)
speedLabel.Position = UDim2.new(0, 8, 0, 50)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed x" .. state.speedMult
speedLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Font = Enum.Font.Code
speedLabel.TextSize = 10
speedLabel.Parent = main

local multRow = Instance.new("Frame")
multRow.Size = UDim2.new(1, -16, 0, 22)
multRow.Position = UDim2.new(0, 8, 0, 68)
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

local stealLabel = Instance.new("TextLabel")
stealLabel.Size = UDim2.new(1, -16, 0, 16)
stealLabel.Position = UDim2.new(0, 8, 0, 94)
stealLabel.BackgroundTransparency = 1
stealLabel.Text = "Target: ALL"
stealLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
stealLabel.TextXAlignment = Enum.TextXAlignment.Left
stealLabel.Font = Enum.Font.Code
stealLabel.TextSize = 10
stealLabel.Parent = main

local playerScroll = Instance.new("ScrollingFrame")
playerScroll.Size = UDim2.new(1, -16, 0, 68)
playerScroll.Position = UDim2.new(0, 8, 0, 112)
playerScroll.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
playerScroll.BorderSizePixel = 0
playerScroll.ScrollBarThickness = 3
playerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
playerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
playerScroll.Parent = main

local playerList = Instance.new("UIListLayout")
playerList.SortOrder = Enum.SortOrder.LayoutOrder
playerList.Padding = UDim.new(0, 2)
playerList.Parent = playerScroll

local function refreshPlayerList()
    for _, c in ipairs(playerScroll:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local allBtn = Instance.new("TextButton")
    allBtn.Size = UDim2.new(1, -6, 0, 20)
    allBtn.BackgroundColor3 = stealTarget == nil and Color3.fromRGB(40, 90, 50) or Color3.fromRGB(32, 32, 40)
    allBtn.BorderSizePixel = 0
    allBtn.Text = "  ALL"
    allBtn.TextColor3 = stealTarget == nil and Color3.fromRGB(220, 255, 220) or Color3.fromRGB(180, 180, 190)
    allBtn.TextXAlignment = Enum.TextXAlignment.Left
    allBtn.Font = Enum.Font.Code
    allBtn.TextSize = 10
    allBtn.Parent = playerScroll
    allBtn.MouseButton1Click:Connect(function()
        stealTarget = nil
        stealLabel.Text = "Target: ALL"
        refreshPlayerList()
    end)
    local bases = getBases()
    if bases then
        for _, b in ipairs(bases:GetChildren()) do
            if not isMyBase(b) then
                local owner = getBaseOwner(b)
                local ownerPlayer
                if typeof(owner) == "Instance" then ownerPlayer = owner
                else
                    for _, pp in ipairs(Players:GetPlayers()) do
                        if pp.UserId == owner or pp.Name == owner then ownerPlayer = pp; break end
                    end
                end
                local bname = getBrainrotInBase(b) or "?"
                if ownerPlayer then
                    local selected = stealTarget == ownerPlayer
                    local btn = Instance.new("TextButton")
                    btn.Size = UDim2.new(1, -6, 0, 20)
                    btn.BackgroundColor3 = selected and Color3.fromRGB(40, 90, 50) or Color3.fromRGB(32, 32, 40)
                    btn.BorderSizePixel = 0
                    btn.Text = "  " .. ownerPlayer.Name .. " - " .. bname
                    btn.TextColor3 = selected and Color3.fromRGB(220, 255, 220) or Color3.fromRGB(180, 180, 190)
                    btn.TextXAlignment = Enum.TextXAlignment.Left
                    btn.Font = Enum.Font.Code
                    btn.TextSize = 10
                    btn.TextTruncate = Enum.TextTruncate.AtEnd
                    btn.Parent = playerScroll
                    btn.MouseButton1Click:Connect(function()
                        stealTarget = ownerPlayer
                        stealLabel.Text = "Target: " .. ownerPlayer.Name
                        refreshPlayerList()
                    end)
                end
            end
        end
    end
end
refreshPlayerList()
task.spawn(function()
    while true do
        task.wait(4)
        refreshPlayerList()
    end
end)

makeToggle("Speed Boost", 186, "speed", speedLoop)
makeToggle("Auto Steal", 216, "steal", stealLoop)
makeToggle("Auto Lock", 246, "lock", lockLoop)
makeToggle("Auto Attack", 276, "attack", attackLoop)

-- SKIN header
local skinHeader = Instance.new("TextLabel")
skinHeader.Size = UDim2.new(1, -16, 0, 16)
skinHeader.Position = UDim2.new(0, 8, 0, 306)
skinHeader.BackgroundTransparency = 1
skinHeader.Text = "  SKIN"
skinHeader.TextColor3 = Color3.fromRGB(220, 150, 220)
skinHeader.TextXAlignment = Enum.TextXAlignment.Left
skinHeader.Font = Enum.Font.Code
skinHeader.TextSize = 10
skinHeader.Parent = main

local function makeSkinToggle(label, y, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 22)
    btn.Position = UDim2.new(0, 8, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. label .. "  [ON]"
    btn.TextColor3 = Color3.fromRGB(220, 255, 220)
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Font = Enum.Font.Code
    btn.TextSize = 10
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

makeSkinToggle("Glow", 324, "glow")
makeSkinToggle("Aura", 350, "aura")
makeSkinToggle("Trail", 376, "trail")

local wearBtn = Instance.new("TextButton")
wearBtn.Size = UDim2.new(1, -16, 0, 28)
wearBtn.Position = UDim2.new(0, 8, 0, 402)
wearBtn.BackgroundColor3 = Color3.fromRGB(40, 90, 50)
wearBtn.BorderSizePixel = 0
wearBtn.Text = "  WEAR SKIN"
wearBtn.TextColor3 = Color3.fromRGB(230, 255, 230)
wearBtn.TextXAlignment = Enum.TextXAlignment.Left
wearBtn.Font = Enum.Font.Code
wearBtn.TextSize = 11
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
note.Position = UDim2.new(0, 8, 0, 438)
note.BackgroundTransparency = 1
note.Text = "MAIN: speed, steal (target), lock, attack.\nSKIN: glow, aura, trail - respawn keeps.\nX hides to BB, RightShift toggles."
note.TextColor3 = Color3.fromRGB(110, 110, 120)
note.Font = Enum.Font.Code
note.TextSize = 9
note.TextXAlignment = Enum.TextXAlignment.Left
note.TextYAlignment = Enum.TextYAlignment.Top
note.TextWrapped = true
note.Parent = main

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        main.Visible = not main.Visible
        miniBtn.Visible = not main.Visible
    end
end)

print("[HUB] ready - full")
