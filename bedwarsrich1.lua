--=============================================================
-- BedWars (Easy.gg) Toolkit : Reach / Hitbox / Currency Spoof
-- executors: Delta, Xeno, Solara, Wave ...
--=============================================================
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local LocalPlayer       = Players.LocalPlayer

local CFG = {
    Reach      = 18,     -- ★ 내가 정하는 사거리 (studs). 12~22 권장
    Emerald    = 0,      -- 표시용 에메랄드 개수
    Diamond    = 0,      -- 표시용 다이아 개수
    ResendHit  = false,  -- SwordHit 리모트로 내 타겟 재전송 (실데미지, 기본 OFF)
}

-- 1) 히트박스 확장 ----------------------------------------------
local function inflate(character)
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local s = CFG.Reach
    if root.Size ~= Vector3.new(s, s, s) then
        root.Size       = Vector3.new(s, s, s)
        root.Transparency = 1
        root.CanCollide   = false
    end
end

task.spawn(function()
    while task.wait(0.15) do
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                inflate(plr.Character)
            end
        end
    end
end)

-- 2) 재화 표시값 조작 (로컬) ------------------------------------
local KEY_MAP = {
    emerald = { "Emerald", "Emeralds", "emerald", "emeralds" },
    diamond = { "Diamond", "Diamonds", "diamond", "diamonds" },
}

local function setValues(names, amount)
    local n = 0
    for _, root in ipairs({ ReplicatedStorage, LocalPlayer }) do
        for _, d in ipairs(root:GetDescendants()) do
            if (d:IsA("IntValue") or d:IsA("NumberValue")) and table.find(names, d.Name) then
                d.Value = amount
                n += 1
            end
        end
    end
    return n
end

-- 3) 사거리 내 최근접 적 -----------------------------------------
local function nearestEnemy()
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local best, bestD = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local ch = plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local rt  = ch and ch:FindFirstChild("HumanoidRootPart")
            if hum and rt and hum.Health > 0 then
                local d = (rt.Position - myRoot.Position).Magnitude
                if d <= CFG.Reach and d < bestD then best, bestD = rt.Parent, d end
            end
        end
    end
    return best, bestD
end

-- 4) SwordHit 리모트 후킹 (실데미지 재전송) ----------------------
local swordRemotes = {}
for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
    if d:IsA("RemoteEvent") then
        local nm = d.Name:lower()
        if nm:find("sword") or (nm:find("hit") and nm:find("sword")) then
            table.insert(swordRemotes, d)
        end
    end
end
print(("[BW] sword remotes: %d%s"):format(#swordRemotes,
    #swordRemotes > 0 and (" -> " .. table.concat((function()
        local t = {} for _, r in ipairs(swordRemotes) do t[#t+1] = r:GetFullName() end return t
    end)(), ", ")) or ""))

if #swordRemotes > 0 and hookmetamethod then
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local m = getnamecallmethod()
        if m == "FireServer" and CFG.ResendHit and table.find(swordRemotes, self) then
            local args = { ... }
            local target, dist = nearestEnemy()
            if target then
                task.spawn(function()
                    for _, a in ipairs(args) do
                        if typeof(a) == "Instance" and a:IsA("Model") then
                            self:FireServer(target)   -- 타겟만 바꿔서 한 번 더
                            return
                        end
                    end
                end)
            end
        end
        return old(self, ...)
    end)
end

-- 5) 제어 GUI ---------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BW_Toolkit"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 230, 0, 210)
frame.Position = UDim2.new(0, 20, 0.5, -105)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local function textbox(y, placeholder, default, callback)
    local t = Instance.new("TextBox")
    t.Size = UDim2.new(1, -20, 0, 30)
    t.Position = UDim2.new(0, 10, 0, y)
    t.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    t.TextColor3 = Color3.fromRGB(240, 240, 240)
    t.PlaceholderText = placeholder
    t.PlaceholderColor3 = Color3.fromRGB(130, 130, 145)
    t.Font = Enum.Font.Code
    t.TextSize = 14
    t.Text = tostring(default)
    t.ClearTextOnFocus = false
    t.Parent = frame
    t.FocusLost:Connect(function(enter)
        if not enter then return end
        local n = tonumber(t.Text)
        if n then callback(n) end
    end)
    return t
end

textbox(10, "사거리 (studs)", CFG.Reach, function(n)
    CFG.Reach = math.clamp(n, 1, 60)
end)

textbox(48, "에메랄드 개수", CFG.Emerald, function(n)
    local c = setValues(KEY_MAP.emerald, math.floor(n))
    print(("[BW] emerald -> %d (matched %d values)"):format(n, c))
end)

textbox(86, "다이아 개수", CFG.Diamond, function(n)
    local c = setValues(KEY_MAP.diamond, math.floor(n))
    print(("[BW] diamond -> %d (matched %d values)"):format(n, c))
end)

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -20, 0, 30)
toggle.Position = UDim2.new(0, 10, 0, 124)
toggle.BackgroundColor3 = Color3.fromRGB(45, 80, 45)
toggle.TextColor3 = Color3.fromRGB(240, 240, 240)
toggle.Font = Enum.Font.Code
toggle.TextSize = 14
toggle.Text = "ResendHit: OFF"
toggle.Parent = frame
toggle.MouseButton1Click:Connect(function()
    CFG.ResendHit = not CFG.ResendHit
    toggle.Text = "ResendHit: " .. (CFG.ResendHit and "ON" or "OFF")
end)

local dump = Instance.new("TextButton")
dump.Size = UDim2.new(1, -20, 0, 30)
dump.Position = UDim2.new(0, 10, 0, 160)
dump.BackgroundColor3 = Color3.fromRGB(45, 45, 70)
dump.TextColor3 = Color3.fromRGB(240, 240, 240)
dump.Font = Enum.Font.Code
dump.TextSize = 14
dump.Text = "리모트 이름 콘솔에 덤프"
dump.Parent = frame
dump.MouseButton1Click:Connect(function()
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") or d:IsA("RemoteFunction") then
            print(d:GetFullName())
        end
    end
end)
