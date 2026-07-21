-- =============================================
--  Скрипт: ESP + Noclip для Delta Executor
--  Версия: 1.0 (июль 2026)
--  Управление: клавиши [F] — включить/выключить ESP
--              [N] — включить/выключить Noclip
-- =============================================

-- Подключаем сервисы
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

-- Настройки (можно менять)
local ESP_COLOR = Color3.fromRGB(255, 0, 0)      -- цвет рамки ESP
local HEALTH_COLOR_GOOD = Color3.fromRGB(0, 255, 0)
local HEALTH_COLOR_BAD = Color3.fromRGB(255, 0, 0)

-- Состояния
local espEnabled = false
local noclipEnabled = false

-- Хранилище объектов рисования
local espObjects = {}

-- ========== Функция создания ESP для игрока ==========
local function createESP(player)
    if espObjects[player] then return end  -- уже есть

    local character = player.Character
    if not character then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChild("Humanoid")
    if not root or not humanoid then return end

    -- Создаём объекты Drawing
    local box = Drawing.new("Box")
    box.Thickness = 2
    box.Color = ESP_COLOR
    box.Transparency = 0.8
    box.Filled = false

    local healthBarBg = Drawing.new("Line")
    healthBarBg.Color = Color3.new(0.2, 0.2, 0.2)
    healthBarBg.Thickness = 4

    local healthBarFg = Drawing.new("Line")
    healthBarFg.Color = HEALTH_COLOR_GOOD
    healthBarFg.Thickness = 4

    local nameLabel = Drawing.new("Text")
    nameLabel.Text = player.Name
    nameLabel.Color = Color3.new(1, 1, 1)
    nameLabel.Size = 14
    nameLabel.Center = true
    nameLabel.Outlined = true
    nameLabel.OutlineColor = Color3.new(0, 0, 0)

    -- Сохраняем
    espObjects[player] = {
        Box = box,
        HealthBg = healthBarBg,
        HealthFg = healthBarFg,
        Name = nameLabel,
        Humanoid = humanoid,
        Root = root,
        Active = true
    }
end

-- ========== Обновление позиций и состояния ESP ==========
local function updateESP()
    for player, data in pairs(espObjects) do
        -- Проверяем, существует ли игрок и персонаж
        if not player or not player.Character or not data.Root.Parent then
            -- Удаляем объекты
            data.Box:Remove()
            data.HealthBg:Remove()
            data.HealthFg:Remove()
            data.Name:Remove()
            espObjects[player] = nil
        else
            local root = data.Root
            local humanoid = data.Humanoid
            local pos, onScreen = workspace.CurrentCamera:WorldToScreenPoint(root.Position)

            if onScreen and humanoid.Health > 0 then
                -- Размеры бокса (приблизительные)
                local size = 5  -- высота в студиях
                local screenSize = Vector2.new(100, 180) -- будет адаптировано
                -- Получаем 3D размер
                local head = player.Character:FindFirstChild("Head")
                local headPos = head and head.Position or root.Position + Vector3.new(0, 2, 0)
                local footPos = root.Position - Vector3.new(0, 2, 0)

                local headScreen, _ = workspace.CurrentCamera:WorldToScreenPoint(headPos)
                local footScreen, _ = workspace.CurrentCamera:WorldToScreenPoint(footPos)

                if headScreen and footScreen then
                    local height = math.abs(headScreen.Y - footScreen.Y)
                    local width = height * 0.4
                    local centerX = (headScreen.X + footScreen.X) / 2

                    -- Обновляем бокс
                    data.Box.Size = Vector2.new(width, height)
                    data.Box.Position = Vector2.new(centerX - width/2, headScreen.Y)
                    data.Box.Visible = true

                    -- Полоска здоровья (под ногами)
                    local healthPercent = humanoid.Health / humanoid.MaxHealth
                    local barWidth = width * 0.8
                    local barX = centerX - barWidth/2
                    local barY = footScreen.Y + 10

                    data.HealthBg.PointA = Vector2.new(barX, barY)
                    data.HealthBg.PointB = Vector2.new(barX + barWidth, barY)
                    data.HealthBg.Visible = true

                    data.HealthFg.PointA = Vector2.new(barX, barY)
                    data.HealthFg.PointB = Vector2.new(barX + barWidth * healthPercent, barY)
                    data.HealthFg.Color = healthPercent > 0.5 and HEALTH_COLOR_GOOD or HEALTH_COLOR_BAD
                    data.HealthFg.Visible = true

                    -- Имя (над головой)
                    data.Name.Position = Vector2.new(centerX, headScreen.Y - 20)
                    data.Name.Visible = true
                else
                    data.Box.Visible = false
                    data.HealthBg.Visible = false
                    data.HealthFg.Visible = false
                    data.Name.Visible = false
                end
            else
                data.Box.Visible = false
                data.HealthBg.Visible = false
                data.HealthFg.Visible = false
                data.Name.Visible = false
            end
        end
    end
end

-- ========== Очистка ESP при отключении ==========
local function clearESP()
    for player, data in pairs(espObjects) do
        data.Box:Remove()
        data.HealthBg:Remove()
        data.HealthFg:Remove()
        data.Name:Remove()
    end
    espObjects = {}
end

-- ========== Noclip ==========
local function toggleNoclip(state)
    noclipEnabled = state
    if noclipEnabled then
        print("[Noclip] Включён")
    else
        print("[Noclip] Выключен")
    end
end

-- Обработчик Noclip (через RunService)
local function noclipLoop()
    if not noclipEnabled then return end
    local character = LocalPlayer.Character
    if not character then return end
    -- Отключаем коллизии для всех частей
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end

-- ========== Обработка нажатий клавиш ==========
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.KeyCode == Enum.KeyCode.F then
        espEnabled = not espEnabled
        if espEnabled then
            print("[ESP] Включён")
            -- Создаём ESP для всех существующих игроков
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    createESP(player)
                end
            end
        else
            print("[ESP] Выключен")
            clearESP()
        end
    end

    if input.KeyCode == Enum.KeyCode.N then
        toggleNoclip(not noclipEnabled)
    end
end)

-- ========== Добавление новых игроков ==========
Players.PlayerAdded:Connect(function(player)
    if espEnabled and player ~= LocalPlayer then
        player.CharacterAdded:Connect(function()
            createESP(player)
        end)
    end
end)

-- ========== Обновление каждый кадр ==========
RunService.RenderStepped:Connect(function()
    if espEnabled then
        updateESP()
    end
    if noclipEnabled then
        noclipLoop()
    end
end)

-- ========== Стартовое сообщение ==========
print("Скрипт загружен! Управление:")
print("[F] - Вкл/Выкл ESP")
print("[N] - Вкл/Выкл Noclip")
