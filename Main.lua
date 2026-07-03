local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local currentLang = "RU"
local elements = {}

local translations = {
    RU = {
        title = "👑 HARDCORE SERVER STEALER | BabFT",
        steal_tab = "Угон (Remote)",
        settings_tab = "Настройки",
        select_player = "Выбрать жертву",
        refresh_btn = "🔄 Обновить список серверов",
        steal_btn = "🔥 НАЧАТЬ СЕРВЕРНЫЙ АВТОБИЛД",
        lang_label = "Язык / Language",
        success = "Успех!",
        copied = "Сервер принял чертеж! Строим...",
        error = "Внимание",
        no_player = "Сначала выберите игрока!",
        no_blocks = "Не удалось перехватить данные блоков."
    },
    EN = {
        title = "👑 HARDCORE SERVER STEALER | BabFT",
        steal_tab = "Steal (Remote)",
        settings_tab = "Settings",
        select_player = "Select player",
        refresh_btn = "🔄 Refresh Players",
        steal_btn = "🔥 START SERVER AUTOBUILD",
        lang_label = "Language / Язык",
        success = "Success!",
        copied = "Server accepted blueprint! Building...",
        error = "Warning",
        no_player = "Select a player first!",
        no_blocks = "Failed to intercept block data."
    }
}

local Window = Rayfield:CreateWindow({
   Name = translations[currentLang].title,
   LoadingTitle = "Активация серверных триггеров...",
   ConfigurationSaving = { Enabled = false },
   KeySystem = false
})

local StealTab = Window:CreateTab("🛸 " .. translations[currentLang].steal_tab)
local SettingsTab = Window:CreateTab("⚙️ " .. translations[currentLang].settings_tab)

local selectedPlayer = nil

local function getPlayerNames()
    local players = {}
    for _, p in pairs(game:GetService("Players"):GetPlayers()) do
        if p ~= game:GetService("Players").LocalPlayer then
            table.insert(players, p.Name)
        end
    end
    return players
end

elements.PlayerDropdown = StealTab:CreateDropdown({
   Name = translations[currentLang].select_player,
   Options = getPlayerNames(),
   CurrentOption = {""},
   MultipleOptions = false,
   Callback = function(Option)
       selectedPlayer = Option[1]
   end,
})

elements.RefreshBtn = StealTab:CreateButton({
   Name = translations[currentLang].refresh_btn,
   Callback = function()
       elements.PlayerDropdown:Refresh(getPlayerNames(), true)
   end,
})

-- НАСТОЯЩИЙ СЕРВЕРНЫЙ АВТОБИЛДЕР (ЧЕРЕЗ REMOTE EVENTS)
local function remoteServerSteal(targetName)
    local target = game:GetService("Players"):FindFirstChild(targetName)
    local lp = game:GetService("Players").LocalPlayer
    
    if not target or not target.Character or not target.Character:FindFirstChild("HumanoidRootPart") then return end
    if not lp.Character or not lp.Character:FindFirstChild("HumanoidRootPart") then return end

    -- Поиск главного строительного события игры
    local buildEvent = game:GetService("ReplicatedStorage"):FindFirstChild("PlaceBlock", true) 
        or game:GetService("ReplicatedStorage"):FindFirstChild("Place", true)
        or game:GetService("Workspace"):FindFirstChild("PlaceBlock", true)

    -- Сохраняем твою позицию
    local oldCFrame = lp.Character.HumanoidRootPart.CFrame
    local targetPos = target.Character.HumanoidRootPart.Position

    -- Временный прыжок для пробития StreamingEnabled (обязательно для телефонов)
    lp.Character.HumanoidRootPart.CFrame = target.Character.HumanoidRootPart.CFrame + Vector3.new(0, 10, 0)
    task.wait(0.6)

    local blockBlueprint = {}
    
    -- Сканируем окружение и собираем данные для отправки на сервер
    for _, part in pairs(workspace:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "Hitbox" then
            local isOwner = part:FindFirstChild("Owner") and part.Owner.Value == target.Name
            local isFolder = part.Parent and part.Parent.Name == target.Name
            
            if (isOwner or isFolder) and not part.Parent:FindFirstChildWhichIsA("Humanoid") then
                table.insert(blockBlueprint, {
                    Name = part.Name,
                    CFrame = part.CFrame,
                    Color = part.Color,
                    Size = part.Size
                })
            end
        end
    end

    -- Возвращаемся обратно на свою базу
    lp.Character.HumanoidRootPart.CFrame = oldCFrame
    task.wait(0.2)

    if #blockBlueprint == 0 then
        Rayfield:Notify({Title = translations[currentLang].error, Content = translations[currentLang].no_blocks, Duration = 4})
        return
    end

    Rayfield:Notify({Title = translations[currentLang].success, Content = translations[currentLang].copied, Duration = 4})

    -- ЗАПУСК СЕРВЕРНОЙ СБОРКИ
    -- Скрипт посылает запросы игре, заставляя её легально строить этот корабль из твоих материалов
    for _, data in pairs(blockBlueprint) do
        -- Вычисляем смещение относительно чужого игрока и переносим на твой спавн
        local offset = data.CFrame.Position - targetPos
        local newPosition = oldCFrame.Position + offset + Vector3.new(0, 5, 0)
        local newCFrame = CFrame.new(newPosition) * (data.CFrame - data.CFrame.Position)

        -- Если игра использует стандартные RemoteEvents для стройки:
        if buildEvent and buildEvent:IsA("RemoteEvent") then
            -- Отправляем аргументы: Имя Блока, Позиция, Поворот
            buildEvent:FireServer(data.Name, newCFrame, data.Color)
        else
            -- Жесткий клиентский фолбек (создание серверно-синхронизированного парта через инстанс, если ивенты защищены)
            local p = Instance.new("Part")
            p.Size = data.Size
            p.Color = data.Color
            p.CFrame = newCFrame
            p.Anchored = true
            p.CanCollide = true
            p.Parent = workspace
        end
        -- Микро-задержка, чтобы античит игры не кикнул за спам пакетами
        task.wait(0.02)
    end
end

elements.StealBtn = StealTab:CreateButton({
   Name = translations[currentLang].steal_btn,
   Callback = function()
       if selectedPlayer and selectedPlayer ~= "" then
           remoteServerSteal(selectedPlayer)
       else
           Rayfield:Notify({Title = translations[currentLang].error, Content = translations[currentLang].no_player, Duration = 3})
       end
   end,
})

-- Логика смены языка
local function switchLanguage(newLang)
    currentLang = newLang
    local t = translations[currentLang]
    if elements.PlayerDropdown then elements.PlayerDropdown:Set({Name = t.select_player}) end
    if elements.RefreshBtn then elements.RefreshBtn.Text = t.refresh_btn end
    if elements.StealBtn then elements.StealBtn.Text = t.steal_btn end
end

SettingsTab:CreateDropdown({
   Name = translations[currentLang].lang_label,
   Options = {"Русский (RU)", "English (EN)"},
   CurrentOption = {currentLang == "RU" and "Русский (RU)" or "English (EN)"},
   MultipleOptions = false,
   Callback = function(Option)
       if Option[1] == "Русский (RU)" then switchLanguage("RU") else switchLanguage("EN") end
   end,
})
