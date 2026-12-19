-- System MM2 Lite: пистолет, нож, ESP и интерфейс. Без дополнительных модулей.
-- Совместимость зависит от актуальных объектов и правил сервера MM2.
local env = (getgenv and getgenv()) or _G
if env.SystemMM2 and env.SystemMM2.Unload then pcall(env.SystemMM2.Unload) end
if env.SystemMM2Lite and env.SystemMM2Lite.Unload then pcall(env.SystemMM2Lite.Unload) end
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Http = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local running = true
local links = {}
local WALK_STEP_NAME = "SystemMM2LiteWalk"

-- Все значения ниже НЕ откалиброваны и НЕ проверены на текущем билде MM2.
-- Источник указан рядом с каждым значением.
local CONFIG = {
    gunDropName = "GunDrop",   -- имя упавшего пистолета в Workspace: из чужих скриптов, на этом билде не измерено
    gunLead = 0.14,            -- начальное упреждение выстрела сверх пинга, сек: из исходного скрипта, меняется в меню
    knifeLead = 0.19,          -- начальное упреждение броска сверх пинга и полёта, сек: из исходного скрипта, меняется в меню
    shotCooldown = 1.2,        -- пауза авто-выстрела, сек: из исходного скрипта
    knifeCooldown = 1.5,       -- пауза авто-броска, сек: из исходного скрипта
    knifeMaxDistance = 120,    -- дальность авто-броска, studs: новое значение, не откалибровано
    autoPeriod = 0.03,         -- период решений авто-режимов, сек (около 30 Гц): новое значение
    equipTimeout = 0.6,        -- сколько максимум ждать, пока Tool окажется в персонаже, сек: новое значение
    remoteGrace = 0.25,        -- пауза перед запасным RemoteEvent "Shoot", если CreateBeam не нашёлся, сек: новое значение
    remoteWait = 1.5,          -- сколько искать обработчик выстрела при первом обращении, сек: из исходного скрипта
    manualDebounce = 0.2,      -- защита кнопок от двойного тапа, сек: новое значение
    velocityWindow = 0.12,     -- окно измерения скорости цели, сек: новое значение, не откалибровано
    useMeasuredVelocity = true, -- true: скорость по перемещениям цели; false: свойство AssemblyLinearVelocity
    espInterval = 0.1,         -- период обновления ESP, сек
    gunTpMaxDistance = 1000,   -- ТП к пистолету только если он не дальше этого, studs: было 40, дальний пистолет отклонялся
    gunTpWait = 1.5,           -- сколько максимум стоять у пистолета до возврата (плюс пинг), сек: не откалибровано
    gunTpConfirm = 0.5,        -- сколько после возврата ждать появления Gun для статуса, сек: новое значение
    pickupWindow = 1.5,        -- подбором считается появление Gun не позже стольки секунд после того, как исчез упавший пистолет: новое значение
    steadyDelta = 8,           -- авто-режим ждёт, пока скорость цели меняется не больше этого, studs/s: новое значение, не откалибровано
    steadyMaxWait = 0.6,       -- после стольких секунд видимости действовать, даже если цель виляет, сек: новое значение
    knifeMeasureTime = 1.5,    -- сколько после броска следить за летящим ножом, сек: новое значение
    hitWindow = 1.2,           -- сколько ждать смерти цели после действия (плюс полёт ножа), сек: новое значение
    tpShotDistance = 6,        -- режим "Вплотную": расстояние до цели при выстреле, studs: новое значение, не откалибровано
    tpKnifeDistance = 3,       -- то же для ножа, studs: новое значение, не откалибровано
    tpSettle = 0.2,            -- сколько стоять у цели до действия (плюс пинг), чтобы сервер увидел позицию, сек: новое значение
    tpAfter = 0.2,             -- сколько стоять после действия до возврата (плюс пинг), сек: новое значение
    killAttempts = 3,          -- режим "Добивать": максимум попыток по одной цели: новое значение
    sureAttempts = 6,          -- режим "Бить наверняка": максимум попыток по одной цели: новое значение
    wallOriginDistance = 3,    -- режим "Сквозь стены": подменённая точка выстрела на таком расстоянии от прицела, studs: не откалибровано
    lineClearance = 0.2,       -- запас по сторонам от линии при прицеле в щель, studs: не откалибровано
    gapRescan = 0.1,           -- как часто заново искать щель до закрытой цели, сек: новое значение
    roleBannerTime = 6,        -- сколько секунд показывать плашку роли при скрытом интерфейсе: новое значение
    -- Защита: все значения ниже новые и не откалиброваны. Защита ходит пешком (Humanoid:Move), без телепорта.
    escapeRadius = 18,         -- "Отход": угроза ближе этого, studs; меняется в меню
    escapeCooldown = 0.3,      -- как часто пересчитывать путь отхода, сек (при телепорте было 1.0)
    escapeStep = 12,           -- длина одного отрезка отхода, studs; путь пересчитывается каждые escapeCooldown
    escapeSafeScale = 1.5,     -- отход идёт, пока любая угроза ближе радиус отхода * это число
    walkArrive = 0.15,            -- до цели ходьбы осталось меньше этого: считать дошедшим, studs
    walkSpeedFallback = 16,    -- скорость ходьбы, если Humanoid.WalkSpeed не больше нуля, studs/s
    lagFreeze = 0.3,           -- угроза "зависла": скорость есть, а позиция не меняется столько секунд
    lagRadiusScale = 2,        -- во сколько раз больше радиус отхода, пока угроза зависла
    blinkSpeed = 150,          -- рывок: позиция игрока за кадр сместилась быстрее этого, studs/s (телепорт, выход из лаг-свитча)
    blinkMinJump = 12,         -- и сместилась не меньше этого за один кадр, studs (отсекает просадки FPS)
    blinkHold = 1.5,           -- сколько после рывка радиус остаётся увеличенным, сек
    blinkRadiusScale = 2.5,    -- во сколько раз больше радиус отхода после рывка
    fastSpeed = 45,            -- игрок с ножом быстрее этого по земле считается ускоренным, studs/s
    fastRadiusScale = 2,       -- во сколько раз больше радиус отхода для ускоренного игрока
    dodgeMinSpeed = 40,        -- летящей считается деталь быстрее этого, studs/s
    dodgeWindow = 0.8,         -- уклоняться, если до сближения меньше этого, сек: было 0.5, чтобы успевать от дальних бросков
    dodgeRadius = 3,           -- начальный "радиус попадания ножа": пролетит ближе этого, значит уклоняемся, studs; не измерен, меняется в меню
    dodgeMargin = 0.7,         -- на сколько дальше радиуса нужно разойтись с ножом, studs: не откалибровано
    dodgeStepMin = 0.5,        -- самый маленький шаг уклонения, studs
    dodgeStepMax = 4,          -- шаг больше этого не делаем, studs (и не дальше, чем успеть пройти до сближения)
    dodgeStepGrow = 0.5,       -- на сколько увеличивать шаг при подборе, studs
    dodgeCooldown = 0.25,      -- пауза между решениями об уклонении, сек: было 0.4
    dodgeTrackTime = 3,        -- сколько следить за новой деталью, сек
    dodgeMaxSteps = 3,         -- сколько раз уклоняться от одной и той же детали (она может менять курс)
    dodgeArmedGrace = 1.5,     -- сколько сек после того, как у кого-то видели нож в руках, детали ещё отслеживаются: новое значение
    dodgeBeams = true,         -- уклоняться и от луча (Beam) выстрела; имя и устройство луча на этом билде неизвестны
    dodgeBeamWait = 0.3,       -- сколько ждать, пока у нового Beam появятся Attachment0 и Attachment1, сек
    dodgeBeamMinLength = 10,   -- короче этого Beam не считается выстрелом, studs
    dodgeBeamRadius = 3,       -- луч, прошедший к персонажу ближе этого, вызывает шаг, studs
    dodgeLogLimit = 12,        -- сколько первых уклонений печатать в F9 (чтобы узнать настоящие имена снарядов)
    keepGuiNames = {},         -- игровые ScreenGui, которые не скрывать: {["Имя"] = true}; имена на этом билде неизвестны
}

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(links, c)
    return c
end
local function create(class, props, parent)
    local o = Instance.new(class)
    for k,v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, radius) create("UICorner", {CornerRadius = UDim.new(0, radius)}, o) end
local function border(o, alpha)
    return create("UIStroke", {Color = Color3.fromRGB(155, 161, 174), Transparency = alpha or 0.77, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function text(parent, value, size, color, props)
    local p = {BackgroundTransparency = 1, Text = value, TextSize = size, TextColor3 = color, Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true}
    for k,v in pairs(props or {}) do p[k] = v end
    return create("TextLabel", p, parent)
end

-- Палитра.
local white, muted = Color3.fromRGB(244,245,248), Color3.fromRGB(159,165,175)
local glass, card = Color3.fromRGB(13,14,16), Color3.fromRGB(20,21,23)
local active = Color3.fromRGB(67,67,70)
local strokeGray, strokeFree = Color3.fromRGB(155,161,174), Color3.fromRGB(110,165,255)

-- Сохранение: закреплённые плашки (x, y, locked).
local FILE = "SystemMM2Lite.json"
local saved = {pins = {}, tune = {}, knifeSamples = {}}
pcall(function()
    if isfile and readfile and isfile(FILE) then
        local data = Http:JSONDecode(readfile(FILE))
        if type(data) == "table" then
            for key in pairs(saved) do
                if type(data[key]) == "table" then saved[key] = data[key] end
            end
        end
    end
end)
local saving = false
local function flush()
    if not writefile then return end
    pcall(function() writefile(FILE, Http:JSONEncode(saved)) end)
end
local function save()
    if saving or not writefile then return end
    saving = true
    task.delay(0.5, function()
        saving = false
        flush()
    end)
end

-- Настраиваемые из меню значения; сохраняются в файл.
local TUNE_LIMITS = {gunLead = {0, 0.4}, knifeLead = {0, 0.4}, knifeMaxDistance = {20, 120}, escapeRadius = {8, 60}, dodgeRadius = {1, 8}}
local tune = {}
for key,range in pairs(TUNE_LIMITS) do
    tune[key] = math.clamp(tonumber(saved.tune[key]) or CONFIG[key], range[1], range[2])
end
saved.tune = tune
-- Скорость ножа: медиана замеров этой игры; nil, пока замеров нет.
local function knifeSpeed()
    local list = {}
    for _,v in ipairs(saved.knifeSamples) do
        if type(v) == "number" and v > 30 and v < 1000 then table.insert(list, v) end
    end
    if #list == 0 then return nil, 0 end
    table.sort(list)
    return list[math.floor((#list + 1) / 2)], #list
end

local gui = create("ScreenGui", {Name = "SystemMM2Lite", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 998, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end
-- Контейнер для Highlight и BillboardGui ESP (рядом с основным интерфейсом).
local espFolder = create("Folder", {Name = "SystemMM2LiteESP"}, gui.Parent)

-- Состояние оружия и диагностические сообщения.
local state = {autoShot = false, autoKnife = false, hideUI = false, espPlayers = false, espInnocent = false, espGun = false,
    closeMode = false, finish = true, wallbang = false, sure = false, pickupShot = true,
    escape = false, dodge = false, dodgeArmedOnly = false, roleBanner = true, ownBar = true,
    espMurderer = true, espSheriff = true, targetHud = true, bulletTracer = true}
local function ignoresWalls() return state.closeMode or state.wallbang or state.sure end
local roleData = {}
-- Состояние раунда известно только после серверного события данных игрока.
local roundHadPlayer, roundLocked = false, false
-- Экранные элементы скрытого интерфейса (плашка роли, кнопки предметов); наполняется ниже, до этого пусто.
local hud = {}
hud.tracers = create("Folder", {Name = "SystemMM2LiteTracers"}, Workspace)
local shootInfo, knifeInfo = "Выключен", "Выключен"
local weaponBusy = false
local teleporting = false
local shootErrorUntil, knifeErrorUntil = 0, 0
local espError = nil
local function setInfo(kind, msg, important)
    local now = os.clock()
    if kind == "gun" then
        if important then shootErrorUntil = now + 3 end
        if important or now >= shootErrorUntil then shootInfo = msg end
    else
        if important then knifeErrorUntil = now + 3 end
        if important or now >= knifeErrorUntil then knifeInfo = msg end
    end
end
local function character(p)
    local c = p and p.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local root = c and c:FindFirstChild("HumanoidRootPart")
    if h and root and h.Health > 0 then return c,h,root end
end
-- Backpack чужих игроков клиенту, как правило, не виден: у других игроков находится только экипированное оружие.
local function toolIn(p, name)
    local c = p.Character
    local b = p:FindFirstChildOfClass("Backpack")
    return (c and c:FindFirstChild(name)) or (b and b:FindFirstChild(name))
end

-- Роль игрока: сначала данные сервера (PlayerDataChanged), затем оружие в руках.
-- Распознаются Murderer / Sheriff / Hero / Innocent / Dead; незнакомая строка роли возвращается как есть.
local function normalizeRole(r)
    if type(r) ~= "string" then return nil end
    local l = r:lower()
    if l == "murderer" then return "Murderer" end
    if l == "sheriff" then return "Sheriff" end
    if l == "hero" then return "Hero" end
    if l == "innocent" then return "Innocent" end
    return r
end
-- Роль только из данных сервера (без догадок по оружию); nil, если данных нет или игрок мёртв.
local function serverRole(p)
    local data = roleData[p.Name] or roleData[tostring(p.UserId)]
    if type(data) ~= "table" or data.Dead == true then return nil end
    return normalizeRole(data.Role)
end
local function roleOf(p)
    local data = roleData[p.Name] or roleData[tostring(p.UserId)]
    if type(data) == "table" then
        if data.Dead == true then return "Dead" end
        local r = normalizeRole(data.Role)
        if r then return r end
    end
    if toolIn(p, "Knife") then return "Murderer" end
    if toolIn(p, "Gun") then return "Sheriff" end
    return "Innocent"
end
local function equip(name)
    if roundLocked then return nil, "Раунд завершён" end
    local c,h = character(player)
    if not c then return nil, "Нет живого персонажа" end
    local tool = toolIn(player, name)
    if not tool or not tool:IsA("Tool") then return nil, name == "Gun" and "Нет пистолета" or "Нет ножа" end
    if tool.Parent == c then return tool end
    local ok = pcall(function() h:EquipTool(tool) end)
    if not ok then return nil, "Не удалось достать оружие" end
    -- EquipTool переносит Tool сразу; цикл по кадрам лишь страхует от задержки и выходит при первой возможности.
    local deadline = os.clock() + CONFIG.equipTimeout
    while tool.Parent ~= c and os.clock() < deadline and running do RunService.Heartbeat:Wait() end
    if tool.Parent ~= c then return nil, "Оружие не экипировано" end
    return tool
end
local function murderer()
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= player and character(p) and roleOf(p) == "Murderer" then return p end
    end
end
-- Все, кто способен убить ножом: игроки с ролью убийцы и любой игрок с ножом в руках (в том числе "читак" с чужой ролью).
local function threats()
    local list = {}
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            local c = character(p)
            if c then
                local role = roleOf(p)
                if role ~= "Dead" and (role == "Murderer" or c:FindFirstChild("Knife")) then table.insert(list, p) end
            end
        end
    end
    return list
end

-- Скорость цели измеряется по её реальным перемещениям (кольцевой буфер позиций, обновляется каждый кадр).
local SAMPLES = 60
local motion = {}
-- blinks[p] = до какого os.clock() игрок считается "рывком": позиция скакнула быстрее, чем можно бежать.
local blinks = {}
local function sampleMotion(now)
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            local c,_,r = character(p)
            if not c then
                motion[p] = nil
            else
                local m = motion[p]
                -- Рывок: телепорт или выход из лаг-свитча. Считается до сброса истории и только для того же Character.
                if m and m.character == c then
                    local dt = now - m.time[m.head]
                    local jump = (r.Position - m.last).Magnitude
                    if dt > 0 and jump >= CONFIG.blinkMinJump and jump / dt >= CONFIG.blinkSpeed then
                        blinks[p] = now + CONFIG.blinkHold
                    end
                end
                -- Новый Character или телепорт: история недействительна.
                if m and (m.character ~= c or (r.Position - m.last).Magnitude > 60) then m = nil end
                if not m then
                    m = {character = c, pos = {}, time = {}, count = 0, head = 0, last = r.Position}
                    motion[p] = m
                end
                m.head = m.head % SAMPLES + 1
                m.pos[m.head], m.time[m.head] = r.Position, now
                m.count = math.min(m.count + 1, SAMPLES)
                m.last = r.Position
            end
        end
    end
end
local function velocityOf(p, r)
    if CONFIG.useMeasuredVelocity then
        local m = motion[p]
        if m and m.count >= 3 then
            local newest = m.head
            local nt, np = m.time[newest], m.pos[newest]
            local oldest
            for k = 1, m.count - 1 do
                local idx = (newest - k - 1) % SAMPLES + 1
                oldest = idx
                if nt - m.time[idx] >= CONFIG.velocityWindow then break end
            end
            if oldest then
                local dt = nt - m.time[oldest]
                if dt >= 0.05 then return (np - m.pos[oldest]) / dt end
            end
        end
    end
    return r.AssemblyLinearVelocity
end
-- Ровное ли движение: сравниваются горизонтальные скорости за два соседних отрезка по 0.1 с.
local function steady(p)
    local m = motion[p]
    if not m or m.count < 3 then return false end
    local newest = m.head
    local mid, old
    for k = 1, m.count - 1 do
        local idx = (newest - k - 1) % SAMPLES + 1
        if not mid then
            if m.time[newest] - m.time[idx] >= 0.1 then mid = idx end
        elseif m.time[mid] - m.time[idx] >= 0.1 then
            old = idx
            break
        end
    end
    if not old then return false end
    local recent = (m.pos[newest] - m.pos[mid]) / (m.time[newest] - m.time[mid])
    local earlier = (m.pos[mid] - m.pos[old]) / (m.time[mid] - m.time[old])
    return Vector3.new(recent.X - earlier.X, 0, recent.Z - earlier.Z).Magnitude <= CONFIG.steadyDelta
end
-- Где окажется точка base на теле цели через t секунд. В прыжке и падении учитывается гравитация и пол.
local function futurePosition(p, base, t, params)
    local _,h,r = character(p)
    if not r then return base end
    local v = velocityOf(p, r)
    local point = base + Vector3.new(v.X, 0, v.Z) * t
    local stand = h.RigType == Enum.HumanoidRigType.R15 and (h.HipHeight + r.Size.Y / 2) or 3
    local ground = Workspace:Raycast(r.Position, Vector3.new(0, -50, 0), params)
    local airborne = v.Y > 15 or (ground and r.Position.Y - ground.Position.Y > stand + 1)
        or (not ground and math.abs(v.Y) > 6)
    if airborne then
        local y = r.Position.Y + v.Y * t - 0.5 * Workspace.Gravity * t * t
        local landing = Workspace:Raycast(Vector3.new(point.X, r.Position.Y + 2, point.Z), Vector3.new(0, -60, 0), params)
        if landing then y = math.max(y, landing.Position.Y + stand) end
        point = point + Vector3.new(0, y - r.Position.Y, 0)
    end
    return point
end
-- Направления подхода к цели: сначала сзади по линии её движения (тогда задержка сдвигает цель вдоль выстрела,
-- а не в сторону), затем спереди и с боков.
local function approachOffsets(target, r)
    local v = velocityOf(target, r)
    local dir = Vector3.new(v.X, 0, v.Z)
    if dir.Magnitude < 2 then dir = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z) end
    if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
    dir = dir.Unit
    local side = Vector3.new(-dir.Z, 0, dir.X)
    return {-dir, dir, side, -side}
end
-- Подменённая точка выстрела рядом с точкой прицела, без препятствия между ними.
local function originNear(target, r, aim, params)
    for _,offset in ipairs(approachOffsets(target, r)) do
        local origin = aim + offset * CONFIG.wallOriginDistance
        if not Workspace:Raycast(aim, origin - aim, params) then return origin end
    end
    return aim + Vector3.new(0, CONFIG.wallOriginDistance, 0)
end
-- Tool может не иметь GetPivot: запасной вариант — CFrame рукояти или персонажа.
local function pivotOf(tool)
    local ok, cf = pcall(function() return tool:GetPivot() end)
    if ok and typeof(cf) == "CFrame" then return cf end
    local handle = tool:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart") then return handle.CFrame end
    local _,_,myRoot = character(player)
    return myRoot and myRoot.CFrame or CFrame.new()
end

local function lineParams(c, tc)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {c, tc}
    pcall(function() params.RespectCanCollide = true end)
    return params
end
local function clearLine(origin, point, params)
    return not Workspace:Raycast(origin, point - origin, params)
end
-- Линия не впритык к краю: свободны и четыре параллельных луча вокруг неё.
local function roomy(origin, point, params)
    local dir = (point - origin).Unit
    local side = dir:Cross(Vector3.new(0, 1, 0))
    if side.Magnitude < 0.01 then side = Vector3.new(1, 0, 0) end
    side = side.Unit
    local up = side:Cross(dir)
    for _,offset in ipairs({side, -side, up, -up}) do
        local shift = offset * CONFIG.lineClearance
        if not clearLine(origin + shift, point + shift, params) then return false end
    end
    return true
end
-- Откуда может пойти выстрел: нож в руке (или корень для пистолета) и голова.
-- Первая точка берётся, только если она не торчит за стеной.
local function originsFor(kind, params)
    local c,_,myRoot = character(player)
    if not c then return {} end
    local head = (c:FindFirstChild("Head") or myRoot).Position
    local first = myRoot.Position
    local knife = kind == "knife" and c:FindFirstChild("Knife")
    if knife then first = pivotOf(knife).Position end
    if clearLine(head, first, params) then return {first, head} end
    return {head}
end
-- Стандартные части R15 и R6, от корпуса к конечностям.
local BODY_PARTS = {"UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso", "Head",
    "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand",
    "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot",
    "Left Arm", "Right Arm", "Left Leg", "Right Leg"}
-- Доли размера части: сначала центры, затем края, которые видны в узкую щель.
local BODY_OFFSETS = {Vector3.new(0, 0, 0), Vector3.new(0.4, 0, 0), Vector3.new(-0.4, 0, 0),
    Vector3.new(0, 0.4, 0), Vector3.new(0, -0.4, 0), Vector3.new(0, 0, 0.4), Vector3.new(0, 0, -0.4)}
-- Ищет пару "точка выстрела, точка на теле" без препятствий. shift: на сколько цель сместится за время упреждения.
local function findClear(tc, origins, shift, params)
    local tightOrigin, tightPoint
    for _,offset in ipairs(BODY_OFFSETS) do
        for _,name in ipairs(BODY_PARTS) do
            local part = tc:FindFirstChild(name)
            if part and part:IsA("BasePart") then
                local point = part.CFrame:PointToWorldSpace(part.Size * offset) + shift
                for _,origin in ipairs(origins) do
                    if clearLine(origin, point, params) then
                        if roomy(origin, point, params) then return origin, point end
                        if not tightPoint then tightOrigin, tightPoint = origin, point end
                    end
                end
            end
        end
    end
    return tightOrigin, tightPoint
end
-- Возвращает точку прицела, время упреждения, точку выстрела и флаг "линия свободна".
-- speed задаётся только для летящего снаряда (нож).
local function predicted(p, baseLead, speed, through, kind)
    local c = character(player)
    local tc,_,r = character(p)
    if not (c and tc) then return nil end
    local params = lineParams(c, tc)
    local ok,ping = pcall(function() return player:GetNetworkPing() end)
    local latency = baseLead + (ok and math.clamp(ping, 0, 0.3) or 0)
    local t = math.clamp(latency, 0, 0.6)
    if through then
        -- Выстрел начинается рядом с целью: путь снаряда постоянный, стены между нами и целью не важны.
        if speed then t = math.clamp(latency + CONFIG.wallOriginDistance / speed, 0, 1.5) end
        local point = futurePosition(p, r.Position, t, params)
        return point, t, originNear(p, r, point, params), true
    end
    local origins = originsFor(kind, params)
    local function shiftAt(seconds) return futurePosition(p, r.Position, seconds, params) - r.Position end
    if speed then
        -- Перехват: время полёта зависит от точки, а точка от времени; нескольких шагов достаточно.
        for _ = 1, 4 do
            t = math.clamp(latency + (r.Position + shiftAt(t) - origins[1]).Magnitude / speed, 0, 1.5)
        end
    end
    for _,scale in ipairs({1, 0.6, 0.3}) do
        local from, point = findClear(tc, origins, shiftAt(t * scale), params)
        if point then return point, t, from, true end
    end
    return r.Position + shiftAt(t), t, nil, false
end
-- Есть ли до цели хоть одна свободная линия, включая щели. Отрицательный результат держится CONFIG.gapRescan.
local blockedUntil = {gun = setmetatable({}, {__mode = "k"}), knife = setmetatable({}, {__mode = "k"})}
local function visible(target, kind)
    local c = character(player)
    local tc = character(target)
    if not (c and tc) then return false end
    local now = os.clock()
    if (blockedUntil[kind][target] or 0) > now then return false end
    local params = lineParams(c, tc)
    if findClear(tc, originsFor(kind, params), Vector3.zero, params) then return true end
    blockedUntil[kind][target] = now + CONFIG.gapRescan
    return false
end
-- Ближайший живой игрок. С requireVisible: в зоне броска и в прямой видимости; лучи пускаются от ближних к дальним до первого видимого.
local function nearest(requireVisible)
    local _,_,myRoot = character(player)
    if not myRoot then return nil end
    local list = {}
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            local _,_,r = character(p)
            if r then
                local d = (r.Position - myRoot.Position).Magnitude
                if not requireVisible or d <= tune.knifeMaxDistance then table.insert(list, {p, d}) end
            end
        end
    end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for _,item in ipairs(list) do
        if not requireVisible or visible(item[1], "knife") then return item[1], item[2] end
    end
end
-- Обработчики оружия ищутся один раз на экземпляр Tool и кэшируются: следующий выстрел не тратит время на поиск.
local remoteCache = setmetatable({}, {__mode = "k"})
local function findBeamRemote(gun)
    local kl = gun:FindFirstChild("KnifeLocal")
    local beam = kl and kl:FindFirstChild("CreateBeam")
    local rf = beam and beam:FindFirstChild("RemoteFunction")
    if rf and rf:IsA("RemoteFunction") then return rf end
end
local function resolveGunRemote(gun, maxWait)
    local cached = remoteCache[gun]
    if cached and cached.remote.Parent then
        if cached.kind == "function" then return cached.kind, cached.remote end
        local rf = findBeamRemote(gun)
        if rf then remoteCache[gun] = {kind = "function", remote = rf}; return "function", rf end
        return cached.kind, cached.remote
    end
    local deadline = os.clock() + maxWait
    local fallbackAt
    while running do
        local rf = findBeamRemote(gun)
        if rf then
            remoteCache[gun] = {kind = "function", remote = rf}
            return "function", rf
        end
        -- Запасной RemoteEvent "Shoot" берём только после короткой паузы: CreateBeam может появиться сразу после экипировки.
        local ev = gun:FindFirstChild("Shoot")
        if ev and ev:IsA("RemoteEvent") then
            fallbackAt = fallbackAt or os.clock()
            if os.clock() - fallbackAt >= CONFIG.remoteGrace then
                remoteCache[gun] = {kind = "event", remote = ev}
                return "event", ev
            end
        end
        if os.clock() >= deadline or not gun.Parent then break end
        RunService.Heartbeat:Wait()
    end
    return nil
end
local function resolveKnifeRemote(knife)
    local cached = remoteCache[knife]
    if cached and cached.remote.Parent then return cached.kind, cached.remote end
    local remote = knife:FindFirstChild("Throw")
    if remote and remote:IsA("RemoteEvent") then
        remoteCache[knife] = {kind = "throw", remote = remote}
        return "throw", remote
    end
    local events = knife:FindFirstChild("Events")
    local alternate = events and events:FindFirstChild("KnifeThrown")
    if alternate and alternate:IsA("RemoteEvent") then
        remoteCache[knife] = {kind = "thrown", remote = alternate}
        return "thrown", alternate
    end
    return nil
end
local function remoteReady(tool)
    local cached = remoteCache[tool]
    return cached ~= nil and cached.remote.Parent ~= nil
end

-- Счётчик для калибровки: умерла ли цель вскоре после нашего действия (чужое убийство тоже засчитается).
local stats = {gun = {shots = 0, hits = 0}, knife = {shots = 0, hits = 0}}
local lastFired = {gun = -math.huge, knife = -math.huge}
local lastFlight = {gun = 0, knife = 0}
local function trackHit(kind, target, flight)
    if hud.target then pcall(hud.target, target) end
    lastFired[kind], lastFlight[kind] = os.clock(), flight
    local h = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if not h then return end
    local s = stats[kind]
    s.shots = s.shots + 1
    task.spawn(function()
        local deadline = os.clock() + CONFIG.hitWindow + flight
        while running and os.clock() < deadline do
            if h.Health <= 0 or roleOf(target) == "Dead" then s.hits = s.hits + 1; return end
            RunService.Heartbeat:Wait()
        end
    end)
end
local function belongsToPlayer(part)
    for _,p in ipairs(Players:GetPlayers()) do
        if p.Character and part:IsDescendantOf(p.Character) then return true end
    end
    return false
end
-- Имя летящего ножа на этом билде неизвестно, поэтому берётся новая деталь рядом с персонажем,
-- дальше всех пролетевшая в сторону прицела. Вызывать до FireServer, чтобы не пропустить появление.
local function watchThrow(origin, aim)
    local heading = aim - origin
    if heading.Magnitude < 1 then return end
    heading = heading.Unit
    local found = {}
    local added = Workspace.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then found[d] = {} end
    end)
    task.spawn(function()
        local deadline = os.clock() + CONFIG.knifeMeasureTime
        while running and os.clock() < deadline do
            RunService.Heartbeat:Wait()
            local now = os.clock()
            for part,f in pairs(found) do
                if part.Parent then
                    local pos = part.Position
                    if not f.from then
                        if (pos - origin).Magnitude > 20 or belongsToPlayer(part) then found[part] = nil
                        else f.from, f.start, f.to, f.stop = pos, now, pos, now end
                    elseif (pos - f.to).Magnitude > 0.05 then
                        f.to, f.stop = pos, now
                    elseif f.to == f.from then
                        f.start = now
                    end
                end
            end
        end
        added:Disconnect()
        local speed, longest = nil, 10
        for _,f in pairs(found) do
            if f.from then
                local path = f.to - f.from
                local length, duration = path.Magnitude, f.stop - f.start
                if length > longest and duration >= 0.08 and path.Unit:Dot(heading) > 0.9 then
                    longest, speed = length, length / duration
                end
            end
        end
        if speed and speed > 30 and speed < 1000 then
            table.insert(saved.knifeSamples, math.floor(speed + 0.5))
            while #saved.knifeSamples > 7 do table.remove(saved.knifeSamples, 1) end
            save()
        end
    end)
end

-- Выстрел не ждёт ответ сервера: RemoteFunction вызывается в отдельном потоке, ошибка придёт в статус позже.
-- through подменяет точку выстрела; работает только там, где remote её принимает.
local function shoot(target, through, auto)
    if not target or not character(target) then return false, "Убийца не определён" end
    local gun, why = equip("Gun")
    if not gun then return false, why end
    local kind, remote = resolveGunRemote(gun, CONFIG.remoteWait)
    if not kind then return false, "Обработчик выстрела не найден" end
    local aim, _, from, clear = predicted(target, tune.gunLead, nil, through, "gun")
    if not aim then return false, "Цель недоступна" end
    if auto and not clear then return false, "Нет просвета до цели" end
    if hud.trace then pcall(hud.trace, from or (gun:FindFirstChild("Handle") and gun.Handle.Position), aim) end
    if kind == "function" then
        task.spawn(function()
            local ok, err = pcall(function() return remote:InvokeServer(1, aim, "AH2") end)
            if not ok then setInfo("gun", "Ошибка выстрела: " .. tostring(err), true) end
        end)
        trackHit("gun", target, 0)
        return true, "Выстрел отправлен (CreateBeam)"
    end
    local _,_,myRoot = character(player)
    if not myRoot then return false, "Нет живого персонажа" end
    local ok, err = pcall(function() remote:FireServer(CFrame.new(from or myRoot.Position), CFrame.new(aim)) end)
    if not ok then return false, "Ошибка выстрела: " .. tostring(err) end
    trackHit("gun", target, 0)
    return true, "Выстрел отправлен (Shoot)"
end
local function throw(target, through, auto)
    if not target or not character(target) then return false, "Цель не найдена" end
    local knife, why = equip("Knife")
    if not knife then return false, why end
    local kind, remote = resolveKnifeRemote(knife)
    if not kind then return false, "Обработчик броска не найден" end
    local speed = knifeSpeed()
    local aim, flight, from, clear = predicted(target, tune.knifeLead, speed, through, "knife")
    if not aim then return false, "Цель недоступна" end
    if auto and not clear then return false, "Нет просвета до цели" end
    local _,_,myRoot = character(player)
    if not myRoot then return false, "Нет живого персонажа" end
    local hand = pivotOf(knife)
    local start
    if through then start = CFrame.lookAt(from, aim)
    else start = hand.Rotation + (from or hand.Position) end
    -- Замер скорости ищет нож рядом с персонажем, при подменённом старте он появляется не там.
    if not through then watchThrow(myRoot.Position, aim) end
    local ok, err = pcall(function()
        if kind == "throw" then remote:FireServer(start, aim)
        else remote:FireServer(start, CFrame.new(aim)) end
    end)
    if not ok then return false, "Ошибка броска: " .. tostring(err) end
    trackHit("knife", target, speed and flight or 0)
    return true, "Бросок отправлен"
end
-- Место рядом с целью: нужны свободная линия до цели (другие игроки тоже мешают) и пол снизу.
local function spotNear(target, distance)
    local c = character(player)
    local tc,_,r = character(target)
    if not (c and tc) then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {c, tc}
    pcall(function() params.RespectCanCollide = true end)
    local offsets = approachOffsets(target, r)
    for _,scale in ipairs({1, 0.6}) do
        for _,offset in ipairs(offsets) do
            local spot = r.Position + offset * (distance * scale)
            if not Workspace:Raycast(r.Position, spot - r.Position, params)
                and Workspace:Raycast(spot, Vector3.new(0, -20, 0), params) then
                return spot
            end
        end
    end
    return nil
end
-- Действие вплотную: переместиться к цели, дать серверу увидеть позицию, выстрелить или ударить, вернуться.
local function closeAttack(kind, target)
    local c,h,myRoot = character(player)
    if not c then return false, "Нет живого персонажа" end
    if not target or not character(target) then return false, "Цель не найдена" end
    -- Оружие и обработчик готовятся до перемещения, чтобы не стоять рядом с целью лишнее время.
    local tool, why = equip(kind == "gun" and "Gun" or "Knife")
    if not tool then return false, why end
    if kind == "gun" and not resolveGunRemote(tool, CONFIG.remoteWait) then return false, "Обработчик выстрела не найден" end
    local spot = spotNear(target, kind == "gun" and CONFIG.tpShotDistance or CONFIG.tpKnifeDistance)
    local _,_,targetRoot = character(target)
    if not spot or not targetRoot then return false, "Нет свободного места рядом с целью" end
    local offset = spot - targetRoot.Position
    local home = myRoot.CFrame
    local function alive() return running and player.Character == c and h.Health > 0 end
    local function hold(seconds)
        local deadline = os.clock() + seconds
        while alive() and os.clock() < deadline do
            local _,_,r = character(target)
            if not r then return end
            local position = r.Position + offset
            myRoot.CFrame = CFrame.lookAt(position, Vector3.new(r.Position.X, position.Y, r.Position.Z))
            myRoot.AssemblyLinearVelocity = Vector3.zero
            RunService.Heartbeat:Wait()
        end
    end
    teleporting = true
    local ran, ok, msg = pcall(function()
        local got, ping = pcall(function() return player:GetNetworkPing() end)
        local lag = got and math.clamp(ping, 0, 0.3) or 0
        hold(CONFIG.tpSettle + lag)
        if not alive() then return false, "Персонаж погиб" end
        if kind == "knife" then
            -- Сначала удар в упор, потом бросок. firetouchinterest есть не во всех экзекуторах.
            pcall(function() tool:Activate() end)
            local handle = tool:FindFirstChild("Handle")
            local _,_,r = character(target)
            if firetouchinterest and handle and r then
                pcall(function() firetouchinterest(handle, r, 0); firetouchinterest(handle, r, 1) end)
            end
            hold(0.1)
            if not character(target) then return true, "Удар ножом в упор" end
        end
        local sent, info = (kind == "gun" and shoot or throw)(target)
        hold(CONFIG.tpAfter + lag)
        return sent, info
    end)
    if player.Character == c and myRoot.Parent and h.Health > 0 then
        myRoot.CFrame = home
        myRoot.AssemblyLinearVelocity = Vector3.zero
    end
    teleporting = false
    if not ran then return false, "Ошибка: " .. tostring(ok) end
    return ok, msg
end
-- Атака одной цели. "Сквозь стены": сначала подмена точки выстрела без перемещения, если цель жива — телепорт.
-- "Добивать": повторять, пока цель не умрёт или не кончатся попытки.
-- "Бить наверняка": каждая попытка вплотную, стены не важны, до CONFIG.sureAttempts попыток; если места рядом с целью нет, запасной выстрел с подменой точки.
local function attack(kind, target, auto)
    local tc,th = character(target)
    local me = character(player)
    if not tc then return false, kind == "gun" and "Убийца не определён" or "Цель не найдена" end
    if not me then return false, "Нет живого персонажа" end
    local attempts = math.max(state.finish and CONFIG.killAttempts or 1, state.wallbang and 2 or 1,
        state.sure and CONFIG.sureAttempts or 1)
    local cooldown = kind == "gun" and CONFIG.shotCooldown or CONFIG.knifeCooldown
    local toggle = kind == "gun" and "autoShot" or "autoKnife"
    local function down() return th.Health <= 0 or roleOf(target) == "Dead" end
    local sent, msg, method, done = false, "Действие прервано", "", 0
    for n = 1, attempts do
        if n > 1 then
            while running and os.clock() - lastFired[kind] < cooldown do RunService.Heartbeat:Wait() end
        end
        if not running or (auto and not state[toggle]) then break end
        if character(player) ~= me then msg = "Персонаж погиб"; break end
        if down() then break end
        if target.Character ~= tc then msg = "Цель возродилась или вышла"; break end
        local useTp = state.closeMode or state.sure
        local through = state.wallbang and not useTp
        if through and n > 1 then useTp, through = true, false end
        if through and kind == "gun" then
            local gun, why = equip("Gun")
            if not gun then return false, why end
            -- CreateBeam принимает только точку прицела, подменять там нечего: сразу телепорт.
            if resolveGunRemote(gun, CONFIG.remoteWait) ~= "event" then useTp, through = true, false end
        end
        if n > 1 and not useTp and not visible(target, kind) then msg = "Цель скрылась за препятствием"; break end
        method = useTp and "ТП" or (through and "подмена точки" or "с места")
        if useTp then
            sent, msg = closeAttack(kind, target)
            if not sent and state.sure and character(player) == me and not down() then
                sent, msg = (kind == "gun" and shoot or throw)(target, true, false)
                method = "подмена точки (запас)"
            end
        else sent, msg = (kind == "gun" and shoot or throw)(target, through, auto) end
        if not sent then break end
        done = n
        if attempts == 1 then return sent, msg end
        local deadline = os.clock() + CONFIG.hitWindow + lastFlight[kind]
        while running and os.clock() < deadline and not down() do RunService.Heartbeat:Wait() end
        if down() then break end
    end
    if down() then
        return true, done > 0 and ("Цель мертва: " .. method .. ", попытка " .. done) or "Цель уже мертва"
    end
    if done == attempts then return false, "Цель жива после " .. done .. " попыток (" .. method .. ")" end
    return sent, msg
end
task.spawn(function()
    local ok, event = pcall(function()
        local remotes = ReplicatedStorage:WaitForChild("Remotes", 5)
        local gameplay = remotes and remotes:WaitForChild("Gameplay", 5)
        return gameplay and gameplay:WaitForChild("PlayerDataChanged", 5)
    end)
    if ok and event and event:IsA("RemoteEvent") and running then
        connect(event.OnClientEvent, function(data)
            roleData = type(data) == "table" and data or {}
            local own = roleData[player.Name] or roleData[tostring(player.UserId)]
            local active = type(own) == "table" and own.Dead ~= true
                and own.Role ~= nil and normalizeRole(own.Role) ~= "Dead"
            if active then
                roundHadPlayer, roundLocked = true, false
            elseif roundHadPlayer then
                roundHadPlayer, roundLocked = false, true
                local _, h = character(player)
                if h then pcall(function() h:UnequipTools() end) end
            end
            if hud.noteRole then pcall(hud.noteRole) end
            if hud.update then pcall(hud.update) end
        end)
    end
end)
connect(Players.PlayerRemoving, function(p)
    roleData[p.Name] = nil; roleData[tostring(p.UserId)] = nil; motion[p] = nil; blinks[p] = nil
end)

-- ESP: только цветная подсветка персонажей и пистолета, без плашек и надписей.
-- Движок рисует не больше 31 Highlight одновременно; в раунде MM2 игроков заметно меньше.
local ROLE_STYLE = {
    Murderer = {text = "Убийца", color = Color3.fromRGB(255, 70, 70)},
    Sheriff = {text = "Шериф", color = Color3.fromRGB(70, 150, 255)},
    Hero = {text = "Герой", color = Color3.fromRGB(80, 225, 255)},
    Innocent = {text = "Мирный", color = Color3.fromRGB(95, 225, 125)},
}
local GUN_COLOR = Color3.fromRGB(255, 200, 40)
local function newHighlight(adornee, color)
    return create("Highlight", {Adornee = adornee, FillColor = color, OutlineColor = color,
        FillTransparency = 0.82, OutlineTransparency = 0.05, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espFolder)
end
local function newBillboard(adornee, offset, color)
    local tag = create("BillboardGui", {Adornee = adornee, AlwaysOnTop = true, Size = UDim2.fromOffset(170, 40),
        StudsOffset = offset, LightInfluence = 0, ResetOnSpawn = false}, espFolder)
    local label = create("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 13, TextColor3 = color, TextStrokeColor3 = Color3.new(0,0,0), TextStrokeTransparency = 0.35, Text = ""}, tag)
    return tag, label
end
local function destroyEsp(e)
    if e.tag then e.tag:Destroy() end
    if e.highlight then e.highlight:Destroy() end
end

local playerEsp = {}
local function dropPlayerEsp(p)
    local e = playerEsp[p]
    if e then destroyEsp(e); playerEsp[p] = nil end
end
local function updatePlayersEsp()
    local seen = {}
    if state.espPlayers then
        for _,p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                local c,_,r = character(p)
                local role = c and roleOf(p)
                if c and ((role == "Murderer" and state.espMurderer) or ((role == "Sheriff" or role == "Hero") and state.espSheriff) or (role == "Innocent" and state.espInnocent)) then
                    seen[p] = true
                    local style = ROLE_STYLE[role] or {text = tostring(role), color = white}
                    local e = playerEsp[p]
                    -- Респавн даёт новый Character: старые объекты ESP пересоздаются.
                    if e and (e.character ~= c or not e.highlight.Parent) then dropPlayerEsp(p); e = nil end
                    if not e then
                        e = {character = c, highlight = newHighlight(c, style.color)}
                        playerEsp[p] = e
                    end
                    if e.role ~= role then
                        e.role = role
                        e.highlight.FillColor = style.color
                        e.highlight.OutlineColor = style.color
                    end
                end
            end
        end
    end
    for p in pairs(playerEsp) do
        if not seen[p] then dropPlayerEsp(p) end
    end
end

-- Упавший пистолет: отслеживаем появление/удаление объектов с именем CONFIG.gunDropName.
local gunDrops, gunEsp = {}, {}
local gunInfo = "нет на карте"
-- Когда упавший пистолет в последний раз был на карте: по этому отличаем подбор от выдачи пистолета в начале раунда.
local lastDropSeen = -math.huge
local function isGunDrop(inst)
    return inst.Name == CONFIG.gunDropName and (inst:IsA("BasePart") or inst:IsA("Model") or inst:IsA("Tool"))
end
local function partOf(inst)
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Tool") then return inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true) end
    if inst:IsA("Model") then return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true) end
end
connect(Workspace.DescendantAdded, function(d) if isGunDrop(d) then gunDrops[d] = true end end)
connect(Workspace.DescendantRemoving, function(d) gunDrops[d] = nil end)
task.spawn(function()
    for i,d in ipairs(Workspace:GetDescendants()) do
        if isGunDrop(d) then gunDrops[d] = true end
        if i % 2000 == 0 then task.wait() end
    end
end)
local function updateGunEsp()
    local _,_,myRoot = character(player)
    local count, nearestDist = 0, nil
    for inst in pairs(gunDrops) do
        if inst:IsDescendantOf(Workspace) then
            local part = partOf(inst)
            if part then
                count = count + 1
                local d = myRoot and (part.Position - myRoot.Position).Magnitude
                if d and (not nearestDist or d < nearestDist) then nearestDist = d end
                if state.espGun then
                    local e = gunEsp[inst]
                    if e and (e.part ~= part or not e.highlight.Parent) then destroyEsp(e); gunEsp[inst] = nil; e = nil end
                    if not e then
                        e = {part = part, highlight = newHighlight(inst, GUN_COLOR)}
                        gunEsp[inst] = e
                    end
                end
            end
        else
            gunDrops[inst] = nil
        end
    end
    for inst,e in pairs(gunEsp) do
        if not state.espGun or not gunDrops[inst] then destroyEsp(e); gunEsp[inst] = nil end
    end
    if count > 0 then lastDropSeen = os.clock() end
    gunInfo = count > 0 and ("на карте" .. (nearestDist and (", " .. math.floor(nearestDist + 0.5) .. " м") or "")) or "нет на карте"
end
task.spawn(function()
    while running do
        task.wait(CONFIG.espInterval)
        local ok, err = pcall(function() updatePlayersEsp(); updateGunEsp() end)
        espError = (not ok) and tostring(err) or nil
    end
end)

-- Ближний телепорт к упавшему пистолету с возвратом на прежнее место.
-- Позиция своего персонажа уходит на сервер, поэтому другие игроки могут увидеть прыжок.
local grabbing = false
local grabInfo = "не использовался"
-- Выстрел сразу после подбора пистолета; функция задаётся ниже, после perform.
local shootAfterPickup
-- Касание засчитывает часть с TouchInterest; у модели это не обязательно PrimaryPart.
local function touchPartOf(inst)
    local touch = inst:FindFirstChildWhichIsA("TouchTransmitter", true)
    if touch and touch.Parent:IsA("BasePart") then return touch.Parent end
    return partOf(inst)
end
-- Если под CONFIG.gunDropName ничего нет, печатаем в F9 похожие объекты, чтобы узнать настоящее имя.
local function printGunCandidates()
    local count = 0
    for _,d in ipairs(Workspace:GetDescendants()) do
        if d.Name:lower():find("gun") and not d:FindFirstAncestorWhichIsA("Tool") then
            print("[SystemMM2Lite] похоже на пистолет: " .. d.ClassName .. " " .. d:GetFullName())
            count = count + 1
            if count >= 20 then break end
        end
    end
    return count
end
local function nearestGunDrop(origin)
    local best, bestPart, bestDist
    for inst in pairs(gunDrops) do
        if inst:IsDescendantOf(Workspace) then
            local part = touchPartOf(inst)
            if part then
                local d = (part.Position - origin).Magnitude
                if not bestDist or d < bestDist then best, bestPart, bestDist = inst, part, d end
            end
        end
    end
    return best, bestPart, bestDist
end
-- Второе значение: true, если пистолет оказался у игрока (нужно для выстрела после подбора).
local function grabGun()
    local c,h,myRoot = character(player)
    if not c then return "Нет живого персонажа" end
    if toolIn(player, "Gun") then return "Пистолет уже у вас" end
    local role = roleOf(player)
    if role == "Murderer" then return "Убийца не может поднять пистолет" end
    if role == "Dead" then return "Вы не в раунде" end
    local drop, part, dist = nearestGunDrop(myRoot.Position)
    if not drop then
        -- Объект мог получить имя уже после появления: прямой поиск на случай пропуска.
        local found = Workspace:FindFirstChild(CONFIG.gunDropName, true)
        if found and isGunDrop(found) then
            gunDrops[found] = true
            drop, part, dist = nearestGunDrop(myRoot.Position)
        end
    end
    if not drop then
        return printGunCandidates() > 0 and "GunDrop не найден, похожие объекты в F9" or "Пистолета на карте нет"
    end
    if dist > CONFIG.gunTpMaxDistance then
        return "Далеко: " .. math.floor(dist + 0.5) .. " м, предел " .. CONFIG.gunTpMaxDistance
    end
    local home = myRoot.CFrame
    -- Высота центра HumanoidRootPart над полом: для R15 по HipHeight, для R6 постоянная.
    local lift = h.RigType == Enum.HumanoidRigType.R15 and (h.HipHeight + myRoot.Size.Y / 2) or 3
    local ok, err = pcall(function()
        local got, ping = pcall(function() return player:GetNetworkPing() end)
        local deadline = os.clock() + CONFIG.gunTpWait + (got and math.clamp(ping, 0, 0.3) or 0)
        -- Высоты по очереди: центр персонажа на пистолете, ноги на пистолете, посередине.
        local heights, frame = {0, lift, lift / 2}, 0
        while running and os.clock() < deadline and player.Character == c and h.Health > 0
            and part.Parent and drop:IsDescendantOf(Workspace) and not toolIn(player, "Gun") do
            local height = heights[math.floor(frame / 8) % #heights + 1]
            frame = frame + 1
            myRoot.CFrame = home.Rotation + (part.Position + Vector3.new(0, height, 0))
            myRoot.AssemblyLinearVelocity = Vector3.zero
            RunService.Heartbeat:Wait()
            -- Прямой вызов касания, если экзекутор это умеет.
            if firetouchinterest and part.Parent then
                pcall(function() firetouchinterest(myRoot, part, 0); firetouchinterest(myRoot, part, 1) end)
            end
        end
    end)
    -- Возврат выполняется при любом исходе, но только для того же живого персонажа.
    if player.Character == c and myRoot.Parent and h.Health > 0 then
        myRoot.CFrame = home
        myRoot.AssemblyLinearVelocity = Vector3.zero
    end
    if not ok then return "Ошибка ТП: " .. tostring(err) end
    -- Tool может прийти с сервера чуть позже, чем исчезнет GunDrop.
    local deadline = os.clock() + CONFIG.gunTpConfirm
    while running and not toolIn(player, "Gun") and os.clock() < deadline do RunService.Heartbeat:Wait() end
    local took = toolIn(player, "Gun") and true or false
    return took and "Пистолет взят, вы на месте" or "Не подобрался, вы на месте", took
end
local function pressGrab()
    if grabbing then return end
    if weaponBusy then grabInfo = "подождите, идёт атака"; return end
    grabbing = true
    grabInfo = "выполняется"
    task.spawn(function()
        local ran, msg, took = pcall(grabGun)
        grabbing = false
        grabInfo = ran and msg or ("Ошибка: " .. tostring(msg))
        if ran and took and shootAfterPickup then shootAfterPickup() end
    end)
end

-- Скрываем только игровой UI; панель предметов, своё меню и мобильное управление остаются доступными.
local hidden, hiddenConnections, oldCore = {}, {}, {}
local function hideObject(g)
    if not state.hideUI or not g:IsA("ScreenGui") or g == gui or hidden[g] ~= nil then return end
    if g.Name == "TouchGui" or g.Name == "ControlGui" or CONFIG.keepGuiNames[g.Name] then return end
    hidden[g] = g.Enabled
    -- Имя в консоли (F9) нужно, чтобы внести свою панель игры в CONFIG.keepGuiNames.
    print("[SystemMM2Lite] скрыт ScreenGui: " .. g.Name)
    if g.Enabled then g.Enabled = false end
    table.insert(hiddenConnections, g:GetPropertyChangedSignal("Enabled"):Connect(function()
        if state.hideUI and g.Parent and g.Enabled then g.Enabled = false end
    end))
end
local function hideUI(on)
    state.hideUI = on
    if on then
        local pg = player:WaitForChild("PlayerGui")
        for _,g in ipairs(pg:GetChildren()) do hideObject(g) end
        table.insert(hiddenConnections, pg.ChildAdded:Connect(hideObject))
        for _,typ in ipairs(Enum.CoreGuiType:GetEnumItems()) do
            -- Backpack — стандартная панель предметов Roblox, её оставляем.
            if typ ~= Enum.CoreGuiType.All and typ ~= Enum.CoreGuiType.Backpack then
                local ok, value = pcall(function() return StarterGui:GetCoreGuiEnabled(typ) end)
                if ok then oldCore[typ] = value; pcall(StarterGui.SetCoreGuiEnabled, StarterGui, typ, false) end
            end
        end
    else
        for _,c in ipairs(hiddenConnections) do c:Disconnect() end
        hiddenConnections = {}
        for g,value in pairs(hidden) do if g.Parent then g.Enabled = value end end
        hidden = {}
        for typ,value in pairs(oldCore) do pcall(StarterGui.SetCoreGuiEnabled, StarterGui, typ, value) end
        oldCore = {}
    end
end

-- Стекло здесь стилизовано прозрачностью и бликами: настоящее размытие фона UI не используется.
local root = create("Frame", {Name = "Menu", AnchorPoint = Vector2.new(.5,.5), Position = UDim2.fromScale(.5,.5),
    Size = UDim2.fromScale(.94,.86), BackgroundColor3 = Color3.fromRGB(13,14,16), BackgroundTransparency = .04, Visible = true, ClipsDescendants = true}, gui)
create("UISizeConstraint", {MaxSize = Vector2.new(1120, 760)}, root)
corner(root, 20); border(root, .45)
-- Компактная навигация и сетка карточек адаптируются к ширине экрана.
local menu = {group = "Combat", records = {}, buttons = {}, chosen = "Combat"}
menu.sidebar = create("Frame", {Position = UDim2.fromOffset(10,10), Size = UDim2.new(0,175,1,-20), BackgroundColor3 = Color3.fromRGB(10,11,12), BackgroundTransparency = .08}, root)
corner(menu.sidebar, 14); border(menu.sidebar, .86)
menu.brand = text(menu.sidebar, "✧  System", 16, white, {Position = UDim2.fromOffset(13,12), Size = UDim2.new(1,-20,0,24), Font = Enum.Font.GothamBold, TextWrapped = false})
menu.caption = text(menu.sidebar, "Client Categories", 10, muted, {Position = UDim2.fromOffset(14,43), Size = UDim2.new(1,-24,0,18), TextWrapped = false})
menu.nav = create("Frame", {Position = UDim2.fromOffset(7,67), Size = UDim2.new(1,-14,0,300), BackgroundTransparency = 1}, menu.sidebar)
create("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, menu.nav)
menu.user = text(menu.sidebar, "◉  SystemPlayer\n     MM2  /  LITE", 11, muted, {Position = UDim2.new(0,12,1,-50), Size = UDim2.new(1,-20,0,40), Font = Enum.Font.GothamMedium, TextWrapped = false})
menu.top = create("Frame", {Position = UDim2.fromOffset(194,10), Size = UDim2.new(1,-204,0,48), BackgroundColor3 = Color3.fromRGB(14,15,17), BackgroundTransparency = .08}, root)
corner(menu.top, 12); border(menu.top, .86)
menu.title = text(menu.top, "◈  Combat", 14, white, {Position = UDim2.fromOffset(14,0), Size = UDim2.new(.43,-14,1,0), Font = Enum.Font.GothamBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd})
menu.search = create("TextBox", {Text = "", PlaceholderText = "⌕  Поиск", ClearTextOnFocus = false, TextSize = 12, Font = Enum.Font.Gotham,
    TextColor3 = white, PlaceholderColor3 = muted, BackgroundColor3 = Color3.fromRGB(23,24,26), BackgroundTransparency = .1,
    Position = UDim2.new(.43,0,0,7), Size = UDim2.new(.57,-52,0,34)}, menu.top)
corner(menu.search, 9); border(menu.search, .9)
local close = create("TextButton", {Text = "×", TextSize = 23, Font = Enum.Font.Gotham, TextColor3 = white,
    BackgroundColor3 = card, BackgroundTransparency = .12, Position = UDim2.new(1,-40,0,7), Size = UDim2.fromOffset(33,34), AutoButtonColor = false}, menu.top)
corner(close, 10); border(close, .82)
local content = create("ScrollingFrame", {Position = UDim2.fromOffset(194,68), Size = UDim2.new(1,-204,1,-78),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y}, root)
menu.grid = create("UIGridLayout", {CellPadding = UDim2.fromOffset(8,8), CellSize = UDim2.new(1,0,0,72), SortOrder = Enum.SortOrder.LayoutOrder}, content)
create("UIPadding", {PaddingRight = UDim.new(0,4), PaddingBottom = UDim.new(0,8)}, content)
local launcher = create("TextButton", {Name = "Open", Text = "SYSTEM", TextSize = 11, Font = Enum.Font.GothamBold,
    TextColor3 = white, BackgroundColor3 = glass, BackgroundTransparency = .12, Position = UDim2.new(0,12,.5,-20),
    Size = UDim2.fromOffset(76,40), AutoButtonColor = false, ZIndex = 30}, gui)
corner(launcher, 14)
local launcherStroke = border(launcher, .5)
-- При скрытом интерфейсе кнопка SYSTEM почти не видна, но остаётся нажимаемой.
local function styleLauncher()
    launcher.BackgroundTransparency = state.hideUI and 1 or .12
    launcher.TextTransparency = state.hideUI and .8 or 0
    launcherStroke.Transparency = state.hideUI and 1 or .5
end
connect(launcher.MouseButton1Click, function() root.Visible = not root.Visible end)
connect(close.MouseButton1Click, function() root.Visible = false end)
connect(UIS.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightShift then root.Visible = not root.Visible end
end)

-- Скрытый интерфейс прячет и игровые подсказки роли, и игровую панель предметов. Чтобы они не пропадали,
-- есть свои элементы: плашка при выдаче роли, постоянная метка роли и кнопки предметов (нож, пистолет и др.).
-- Они рисуются поверх только при скрытом интерфейсе. Имена игровых панелей на этом билде неизвестны.
do
    local TOOL_TITLES = {Knife = "Нож", Gun = "Пистолет"}
    local roleChip = create("TextLabel", {Name = "RoleChip", AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 8),
        Size = UDim2.fromOffset(150, 28), BackgroundColor3 = glass, BackgroundTransparency = .25, Font = Enum.Font.GothamBold,
        TextSize = 13, TextColor3 = white, Text = "", Visible = false, ZIndex = 40}, gui)
    corner(roleChip, 12)
    local chipStroke = border(roleChip, .4)
    local roleBanner = create("TextLabel", {Name = "RoleBanner", AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 52),
        Size = UDim2.fromOffset(270, 56), BackgroundColor3 = glass, BackgroundTransparency = .15, Font = Enum.Font.GothamBold,
        TextSize = 22, TextColor3 = white, Text = "", Visible = false, ZIndex = 41}, gui)
    corner(roleBanner, 16)
    local bannerStroke = border(roleBanner, .2)
    local invBar = create("Frame", {Name = "Inventory", AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -10),
        Size = UDim2.new(1, -24, 0, 50), BackgroundTransparency = 1, Visible = false, ZIndex = 20}, gui)
    create("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, invBar)
    local invButtons, invSignature, bannerToken, lastOwnRole = {}, "", 0, nil

    -- Своя роль: данные сервера, а если их нет, по оружию в руках.
    local function ownRoleName()
        local r = serverRole(player)
        if r then return r end
        if toolIn(player, "Knife") then return "Murderer" end
        if toolIn(player, "Gun") then return "Sheriff" end
    end
    local function clearButtons()
        for _,b in ipairs(invButtons) do b:Destroy() end
        invButtons, invSignature = {}, ""
    end
    -- Вызывается при каждом событии PlayerDataChanged: плашка показывается, когда серверная роль игрока изменилась.
    hud.noteRole = function()
        local role = serverRole(player)
        if role == lastOwnRole then return end
        lastOwnRole = role
        if not role or not state.hideUI or not state.roleBanner then return end
        local style = ROLE_STYLE[role]
        roleBanner.Text = "Ваша роль: " .. (style and style.text or tostring(role))
        roleBanner.TextColor3 = style and style.color or white
        bannerStroke.Color = style and style.color or strokeGray
        roleBanner.Visible = true
        bannerToken = bannerToken + 1
        local token = bannerToken
        task.delay(CONFIG.roleBannerTime, function()
            if token == bannerToken then roleBanner.Visible = false end
        end)
    end
    hud.update = function()
        local showRole = state.hideUI and state.roleBanner
        local role = showRole and ownRoleName() or nil
        if role then
            local style = ROLE_STYLE[role]
            roleChip.Text = style and style.text or tostring(role)
            roleChip.TextColor3 = style and style.color or white
            chipStroke.Color = style and style.color or strokeGray
        end
        roleChip.Visible = role ~= nil
        if not showRole then roleBanner.Visible = false end
        if not (state.hideUI and state.ownBar) then
            invBar.Visible = false
            if #invButtons > 0 then clearButtons() end
            return
        end
        local ch = player.Character
        local backpack = player:FindFirstChildOfClass("Backpack")
        local tools = {}
        if backpack then
            for _,t in ipairs(backpack:GetChildren()) do
                if t:IsA("Tool") then table.insert(tools, t) end
            end
        end
        if ch then
            for _,t in ipairs(ch:GetChildren()) do
                if t:IsA("Tool") then table.insert(tools, t) end
            end
        end
        table.sort(tools, function(a, b) return a.Name < b.Name end)
        local names = {}
        for i,t in ipairs(tools) do names[i] = t.Name .. (t.Parent == ch and ":1" or ":0") end
        local signature = table.concat(names, "|")
        if signature ~= invSignature then
            clearButtons()
            invSignature = signature
            for i,tool in ipairs(tools) do
                local equipped = tool.Parent == ch
                local b = create("TextButton", {Text = TOOL_TITLES[tool.Name] or tool.Name, TextSize = 12, Font = Enum.Font.GothamBold,
                    TextColor3 = white, BackgroundColor3 = equipped and active or glass, BackgroundTransparency = .12,
                    Size = UDim2.fromOffset(88, 46), AutoButtonColor = false, TextTruncate = Enum.TextTruncate.AtEnd,
                    LayoutOrder = i, ZIndex = 20}, invBar)
                corner(b, 12)
                border(b, equipped and .25 or .6)
                -- Кнопки пересоздаются при каждом изменении набора, поэтому подключение не в общем списке links.
                b.MouseButton1Click:Connect(function()
                    local c,h = character(player)
                    if not c or not tool.Parent then return end
                    if tool.Parent == c then pcall(function() h:UnequipTools() end)
                    else pcall(function() h:EquipTool(tool) end) end
                    pcall(hud.update)
                end)
                invButtons[i] = b
            end
        end
        invBar.Visible = #tools > 0
    end
    -- Если инвентарь меняется или персонаж возрождается, плашки не остаются старыми.
    local function updateInventory()
        if running and hud.update then task.defer(function() if running then pcall(hud.update) end end) end
    end
    local function watchInventory(container)
        if not container then return end
        connect(container.ChildAdded, updateInventory)
        connect(container.ChildRemoved, updateInventory)
    end
    watchInventory(player:FindFirstChildOfClass("Backpack"))
    watchInventory(player.Character)
    connect(player.ChildAdded, function(child) if child:IsA("Backpack") then watchInventory(child); updateInventory() end end)
    connect(player.CharacterAdded, function(c) watchInventory(c); updateInventory() end)
    connect(player.CharacterRemoving, updateInventory)
end

local actions, plaques = {}, {}
-- Подготовка и повторы занимают weaponBusy, пока атака не закончится.
local lastSend = {gun = 0, knife = 0}
local function perform(kind, target, auto)
    if weaponBusy or grabbing then
        if not auto then setInfo(kind, "Дождитесь окончания действия", true) end
        return
    end
    local now = os.clock()
    if not auto and now - lastSend[kind] < CONFIG.manualDebounce then return end
    lastSend[kind] = now
    weaponBusy = true
    task.spawn(function()
        local ran, ok, msg = pcall(attack, kind, target, auto)
        weaponBusy = false
        setInfo(kind, ran and msg or ("Ошибка: " .. tostring(ok)), true)
    end)
end

-- Выстрел сразу после подбора пистолета: после "ТП к пистолету" и при обычном подборе упавшего пистолета.
-- Подбор распознаётся по появлению Gun у игрока вскоре после того, как упавший пистолет (CONFIG.gunDropName) исчез с карты;
-- пистолет, выданный в начале раунда, подбором не считается. Если имя GunDrop на этом билде другое, срабатывает только после "ТП к пистолету".
do
    local lastPickupShot = -math.huge
    shootAfterPickup = function()
        if not state.pickupShot then return end
        local now = os.clock()
        if now - lastPickupShot < CONFIG.pickupWindow + 1 then return end
        lastPickupShot = now
        task.spawn(function()
            local deadline = os.clock() + 1
            while running and (weaponBusy or grabbing) and os.clock() < deadline do RunService.Heartbeat:Wait() end
            if not running or not toolIn(player, "Gun") then return end
            local m = murderer()
            if not m then setInfo("gun", "Пистолет подобран, убийца не определён", true); return end
            perform("gun", m, false)
        end)
    end
    local function onChild(child)
        if grabbing or not (child.Name == "Gun" and child:IsA("Tool")) then return end
        if os.clock() - lastDropSeen <= CONFIG.pickupWindow then shootAfterPickup() end
    end
    local function watchBackpack(b) if b:IsA("Backpack") then connect(b.ChildAdded, onChild) end end
    local function watchCharacter(c) connect(c.ChildAdded, onChild) end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then watchBackpack(backpack) end
    connect(player.ChildAdded, watchBackpack)
    if player.Character then watchCharacter(player.Character) end
    connect(player.CharacterAdded, watchCharacter)
end

local order = 0
local function heading(label)
    local groups = {['ПОПАДАНИЕ'] = 'Combat', ['ПИСТОЛЕТ'] = 'Combat', ['НОЖ'] = 'Combat',
        ['ЗАЩИТА'] = 'Movement', ['ESP'] = 'Visual', ['ВИЗУАЛ'] = 'Visual',
        ['КАЛИБРОВКА'] = 'Settings', ['ИНТЕРФЕЙС'] = 'Client'}
    menu.group = groups[label] or 'Combat'
end
local function actionRow(id, titleText, desc, kind, fn)
    order = order + 1
    local row = create("Frame", {Size = UDim2.new(1,0,0,65), LayoutOrder = order, BackgroundColor3 = card, BackgroundTransparency = .28}, content)
    corner(row, 11); border(row, .8)
    table.insert(menu.records, {frame = row, group = menu.group, name = titleText .. " " .. desc})
    text(row, titleText, 14, white, {Position = UDim2.fromOffset(12,7), Size = UDim2.new(1,-140,0,20), Font = Enum.Font.GothamBold, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd})
    text(row, desc, 11, muted, {Position = UDim2.fromOffset(12,30), Size = UDim2.new(1,-140,0,26), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top})
    local pin = create("TextButton", {Text = "☆", TextSize = 21, Font = Enum.Font.Gotham, TextColor3 = muted,
        BackgroundTransparency = 1, Position = UDim2.new(1,-122,0,12), Size = UDim2.fromOffset(34,40), AutoButtonColor = false}, row)
    local run = create("TextButton", {Text = kind == "toggle" and "ВЫКЛ" or "ПУСК", TextSize = 11, Font = Enum.Font.GothamBold,
        TextColor3 = white, BackgroundColor3 = Color3.fromRGB(52,57,68), BackgroundTransparency = .12,
        Position = UDim2.new(1,-81,0,13), Size = UDim2.fromOffset(68,38), AutoButtonColor = false}, row)
    corner(run, 11); border(run, .8)
    actions[id] = {title = titleText, kind = kind, fn = fn, button = run, star = pin}
    return actions[id]
end
heading("ПОПАДАНИЕ")
actionRow("sure", "Бить наверняка", "Вплотную, стены не важны, до " .. CONFIG.sureAttempts .. " попыток", "toggle", function() state.sure = not state.sure end)
actionRow("finish", "Добивать", "Повторять, пока цель не умрёт", "toggle", function() state.finish = not state.finish end)
actionRow("wallbang", "Сквозь стены", "Подмена выстрела, затем ТП", "toggle", function() state.wallbang = not state.wallbang end)
actionRow("closeMode", "Вплотную (ТП)", "Выстрел и нож: к цели и назад", "toggle", function() state.closeMode = not state.closeMode end)
heading("ПИСТОЛЕТ")
actionRow("autoShot", "Авто-выстрел", "По убийце", "toggle", function() state.autoShot = not state.autoShot end)
actionRow("shot", "Выстрел", "В определённого убийцу", "button", function()
    perform("gun", murderer())
end)
actionRow("pickupShot", "Выстрел после подбора", "Сразу стрелять в убийцу, как подняли пистолет", "toggle", function() state.pickupShot = not state.pickupShot end)
actionRow("grabGun", "ТП к пистолету", "Только рядом, с возвратом назад", "button", pressGrab)
heading("НОЖ")
actionRow("autoKnife", "Авто-бросок", "В ближайшего игрока", "toggle", function() state.autoKnife = not state.autoKnife end)
actionRow("knife", "Бросить нож", "С упреждением движения", "button", function()
    perform("knife", (nearest(true)) or (nearest(false)))
end)
heading("ЗАЩИТА")
actionRow("escape", "Отход от ножа", "Уходит пешком от игрока с ножом, лагов и рывков", "toggle", function() state.escape = not state.escape end)
actionRow("dodge", "Уклон: нож и пули", "Шаг пешком в сторону от летящего ножа и луча", "toggle", function() state.dodge = not state.dodge end)
actionRow("dodgeArmedOnly", "Уклон: нож в руках", "Шагать, только когда нож уже достали", "toggle", function() state.dodgeArmedOnly = not state.dodgeArmedOnly end)
heading("ESP")
actionRow("espPlayers", "ESP игроков", "Только подсветка, без плашек", "toggle", function() state.espPlayers = not state.espPlayers end)
actionRow("espMurderer", "ESP убийцы", "Показывать убийцу", "toggle", function() state.espMurderer = not state.espMurderer end)
actionRow("espSheriff", "ESP шерифа", "Показывать шерифа и героя", "toggle", function() state.espSheriff = not state.espSheriff end)
actionRow("espInnocent", "Мирные в ESP", "Показывать и мирных игроков", "toggle", function() state.espInnocent = not state.espInnocent end)
actionRow("espGun", "ESP пистолета", "Упавший пистолет на карте", "toggle", function() state.espGun = not state.espGun end)
local function tuneRow(titleText, key, step, kind, pattern)
    order = order + 1
    local row = create("Frame", {Size = UDim2.new(1,0,0,50), LayoutOrder = order, BackgroundColor3 = card, BackgroundTransparency = .28}, content)
    corner(row, 11); border(row, .8)
    table.insert(menu.records, {frame = row, group = menu.group, name = titleText})
    local label = text(row, "", 13, white, {Position = UDim2.fromOffset(12,0), Size = UDim2.new(1,-116,1,0)})
    local function show() label.Text = titleText .. ": " .. string.format(pattern, tune[key]) end
    local function button(sign, face, offset)
        local b = create("TextButton", {Text = face, TextSize = 20, Font = Enum.Font.GothamBold, TextColor3 = white,
            BackgroundColor3 = Color3.fromRGB(52,57,68), BackgroundTransparency = .12,
            Position = UDim2.new(1,offset,0,7), Size = UDim2.fromOffset(42,36), AutoButtonColor = false}, row)
        corner(b, 11); border(b, .8)
        connect(b.MouseButton1Click, function()
            local range = TUNE_LIMITS[key]
            tune[key] = math.clamp(math.floor((tune[key] + sign * step) * 100 + 0.5) / 100, range[1], range[2])
            -- Новое значение: счётчик начинается заново, чтобы сравнивать честно.
            if kind then stats[kind] = {shots = 0, hits = 0} end
            show(); save()
        end)
    end
    button(-1, "−", -98); button(1, "+", -50)
    show()
end
heading("КАЛИБРОВКА")
tuneRow("Упреждение выстрела, с", "gunLead", 0.02, "gun", "%.2f")
tuneRow("Упреждение ножа, с", "knifeLead", 0.02, "knife", "%.2f")
tuneRow("Авто-бросок до, studs", "knifeMaxDistance", 10, "knife", "%.0f")
tuneRow("Радиус отхода, studs", "escapeRadius", 2, nil, "%.0f")
tuneRow("Радиус ножа для уклона, studs", "dodgeRadius", 0.5, nil, "%.1f")
heading("ВИЗУАЛ")
actionRow("targetHud", "HUD цели", "Цель атаки или убийца, когда вы шериф", "toggle", function() state.targetHud = not state.targetHud end)
actionRow("bulletTracer", "Трассер пуль", "Наблюдаемые лучи и ваши выстрелы из меню", "toggle", function() state.bulletTracer = not state.bulletTracer end)
heading("ИНТЕРФЕЙС")
actionRow("hideUI", "Скрыть интерфейс", "Остаются предметы, роль и управление", "toggle", function()
    hideUI(not state.hideUI)
    styleLauncher()
    hud.update()
end)
actionRow("roleBanner", "Роль на экране", "При скрытом интерфейсе: плашка при выдаче и метка", "toggle", function()
    state.roleBanner = not state.roleBanner
    hud.update()
end)
actionRow("ownBar", "Кнопки предметов", "При скрытом интерфейсе: нож, пистолет и другое", "toggle", function()
    state.ownBar = not state.ownBar
    hud.update()
end)
order = order + 1
text(content, "Плашки: ☆ выносит кнопку на экран. Пока открыт замок 🔓 — тащите плашку пальцем; нажмите на замок, чтобы зафиксировать 🔒.",
    11, muted, {Size = UDim2.new(1,-8,0,30), LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.Y, TextYAlignment = Enum.TextYAlignment.Top, Visible = false})
order = order + 1
local info = text(content, "", 11, muted, {Size = UDim2.new(1,-8,0,40), LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.Y, TextYAlignment = Enum.TextYAlignment.Top})
table.insert(menu.records, {frame = info, group = 'Client', name = 'статус защита роли'})

-- Русский поиск без зависимости от системной локали Lua.
menu.lower = function(value)
    value = string.lower(value)
    local upper = {"А","Б","В","Г","Д","Е","Ё","Ж","З","И","Й","К","Л","М","Н","О","П","Р","С","Т","У","Ф","Х","Ц","Ч","Ш","Щ","Ъ","Ы","Ь","Э","Ю","Я"}
    local lower = {"а","б","в","г","д","е","ё","ж","з","и","й","к","л","м","н","о","п","р","с","т","у","ф","х","ц","ч","ш","щ","ъ","ы","ь","э","ю","я"}
    for i, letter in ipairs(upper) do value = string.gsub(value, letter, lower[i]) end
    return value
end
menu.apply = function()
    local q = menu.lower(menu.search.Text)
    for _, item in ipairs(menu.records) do
        local categoryMatch = menu.chosen == "All" or item.group == menu.chosen
        item.frame.Visible = categoryMatch and (q == "" or string.find(menu.lower(item.name), q, 1, true) ~= nil)
    end
    for key, button in pairs(menu.buttons) do button.BackgroundTransparency = key == menu.chosen and .08 or 1 end
    menu.title.Text = "◈  " .. menu.chosen
    content.CanvasPosition = Vector2.new(0,0)
end
for index, item in ipairs({{"All","▦"}, {"Combat","⚔"}, {"Movement","↗"}, {"Visual","◇"}, {"Client","◉"}, {"Settings","⚙"}}) do
    local key, glyph = item[1], item[2]
    local b = create("TextButton", {Name = key, Text = glyph .. "  " .. key, TextSize = 13, Font = Enum.Font.GothamMedium,
        TextColor3 = white, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = Color3.fromRGB(35,36,38),
        BackgroundTransparency = 1, Size = UDim2.new(1,0,0,35), LayoutOrder = index, AutoButtonColor = false}, menu.nav)
    corner(b, 8); create("UIPadding", {PaddingLeft = UDim.new(0,9)}, b)
    menu.buttons[key] = b
    connect(b.MouseButton1Click, function() menu.chosen = key; menu.apply() end)
end
connect(menu.search:GetPropertyChangedSignal("Text"), menu.apply)
menu.resize = function()
    local compact = root.AbsoluteSize.X < 620
    local side = compact and 48 or 175
    local x = side + 20
    menu.sidebar.Size = UDim2.new(0,side,1,-20)
    menu.brand.Text = compact and "✧" or "✧  System"
    menu.caption.Visible = not compact
    menu.user.Visible = not compact
    menu.nav.Position = UDim2.fromOffset(7,compact and 50 or 67)
    local glyphs = {All="▦", Combat="⚔", Movement="↗", Visual="◇", Client="◉", Settings="⚙"}
    for key,b in pairs(menu.buttons) do b.Text = glyphs[key] .. (compact and "" or ("  " .. key)) end
    menu.top.Position = UDim2.fromOffset(x,10); menu.top.Size = UDim2.new(1,-x-10,0,48)
    content.Position = UDim2.fromOffset(x,68); content.Size = UDim2.new(1,-x-10,1,-78)
    local width = root.AbsoluteSize.X - x - 18
    local cols = width >= 750 and 3 or (width >= 470 and 2 or 1)
    menu.grid.CellSize = UDim2.new(1/cols,-8*(cols-1)/cols,0,72)
end
connect(root:GetPropertyChangedSignal("AbsoluteSize"), menu.resize)
menu.resize(); menu.apply()

local function refresh(id)
    local a = actions[id]
    if not a then return end
    local p = saved.pins[id]
    local on = a.kind == "toggle" and state[id] == true
    if a.kind == "toggle" then
        a.button.Text = on and "ВКЛ" or "ВЫКЛ"
        a.button.BackgroundColor3 = on and Color3.fromRGB(219,219,222) or Color3.fromRGB(45,46,48)
        a.button.TextColor3 = on and Color3.fromRGB(18,18,20) or white
    end
    a.star.Text = p and "★" or "☆"
    a.star.TextColor3 = p and white or muted
    local pl = plaques[id]
    if pl and pl.holder.Parent and p then
        pl.main.Text = (a.kind == "toggle" and (on and "●  " or "○  ") or "") .. a.title
        pl.main.BackgroundColor3 = on and active or glass
        pl.lock.Text = p.locked and "🔒" or "🔓"
        pl.lock.BackgroundColor3 = p.locked and active or glass
        pl.stroke.Color = p.locked and strokeGray or strokeFree
        pl.stroke.Transparency = p.locked and 0.52 or 0.05
    end
end
local function activate(id)
    local a = actions[id]
    if a then a.fn(); refresh(id) end
end
-- Плашка: тап запускает действие; пока замок открыт, перетаскивание двигает плашку и сохраняет позицию.
local function bindDrag(pl, id)
    local dragging, moved, tracked, original, center = false, false, nil, nil, nil
    local own = {}
    local function bind(signal, fn) table.insert(own, signal:Connect(fn)) end
    bind(pl.main.InputBegan, function(i)
        if dragging or (i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
        dragging, moved, tracked, original = true, false, i, i.Position
        center = pl.holder.AbsolutePosition + pl.holder.AbsoluteSize / 2
    end)
    bind(UIS.InputChanged, function(i)
        if not dragging then return end
        local pin = saved.pins[id]
        if not pin then return end
        if tracked.UserInputType == Enum.UserInputType.Touch then
            if i ~= tracked then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local delta = i.Position - original
        if delta.Magnitude > 8 then moved = true end
        if moved and not pin.locked then
            local vp, half = gui.AbsoluteSize, pl.holder.AbsoluteSize / 2
            if vp.X <= 0 or vp.Y <= 0 then return end
            local hx, hy = math.min(half.X, vp.X/2), math.min(half.Y, vp.Y/2)
            local x = math.clamp(center.X + delta.X, hx, vp.X - hx)
            local y = math.clamp(center.Y + delta.Y, hy, vp.Y - hy)
            pl.holder.Position = UDim2.fromScale(x / vp.X, y / vp.Y)
        end
    end)
    bind(UIS.InputEnded, function(i)
        if not dragging then return end
        if tracked.UserInputType == Enum.UserInputType.Touch then
            if i ~= tracked then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        dragging = false
        local pin = saved.pins[id]
        if not pin then return end
        if not moved then
            activate(id)
        elseif not pin.locked then
            local vp, c = gui.AbsoluteSize, pl.holder.AbsolutePosition + pl.holder.AbsoluteSize / 2
            if vp.X > 0 and vp.Y > 0 then pin.x, pin.y = c.X / vp.X, c.Y / vp.Y; save() end
        end
    end)
    pl.cleanup = function()
        dragging = false
        for _,c in ipairs(own) do c:Disconnect() end
        own = {}
    end
end
local PLAQUE_W, PLAQUE_H, LOCK_W = 206, 42, 42
local function makePlaque(id)
    if plaques[id] or not actions[id] or type(saved.pins[id]) ~= "table" then return end
    local p = saved.pins[id]
    p.x = tonumber(p.x) or .5; p.y = tonumber(p.y) or .3
    if p.locked == nil then p.locked = true end
    local holder = create("Frame", {AnchorPoint = Vector2.new(.5,.5), Position = UDim2.fromScale(p.x, p.y),
        Size = UDim2.fromOffset(PLAQUE_W, PLAQUE_H), BackgroundTransparency = 1, ZIndex = 25}, gui)
    local main = create("TextButton", {Size = UDim2.new(1,-(LOCK_W + 4),1,0), Text = "", TextSize = 12, Font = Enum.Font.GothamBold,
        TextColor3 = white, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundColor3 = glass,
        BackgroundTransparency = .16, AutoButtonColor = false, ZIndex = 25}, holder)
    corner(main, 13)
    local stroke = border(main, .52)
    local lock = create("TextButton", {Position = UDim2.new(1,-LOCK_W,0,0), Size = UDim2.fromOffset(LOCK_W, PLAQUE_H), Text = "🔓",
        TextSize = 18, Font = Enum.Font.Gotham, TextColor3 = white, BackgroundColor3 = glass, BackgroundTransparency = .16,
        AutoButtonColor = false, ZIndex = 25}, holder)
    corner(lock, 13); border(lock, .52)
    local pl = {holder = holder, main = main, lock = lock, stroke = stroke, cleanup = function() end}
    plaques[id] = pl
    bindDrag(pl, id)
    lock.MouseButton1Click:Connect(function()
        local pin = saved.pins[id]
        if not pin then return end
        pin.locked = not pin.locked
        refresh(id); save()
    end)
    refresh(id)
end
local function destroyPlaque(id)
    local pl = plaques[id]
    if not pl then return end
    pl.cleanup()
    pl.holder:Destroy()
    plaques[id] = nil
end
-- Новая плашка создаётся с открытым замком, чтобы её сразу можно было перетащить на место.
local function togglePin(id)
    if saved.pins[id] then
        saved.pins[id] = nil
        destroyPlaque(id)
    else
        local count = 0
        for _ in pairs(saved.pins) do count = count + 1 end
        saved.pins[id] = {x = .5, y = .22 + .1 * (count % 5), locked = false}
        makePlaque(id)
    end
    refresh(id); save()
end
for id,a in pairs(actions) do
    local key = id
    connect(a.button.MouseButton1Click, function() activate(key) end)
    connect(a.star.MouseButton1Click, function() togglePin(key) end)
    if saved.pins[id] then makePlaque(id) end
    refresh(id)
end
local function clampPlaques()
    local vp = gui.AbsoluteSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    for id,pl in pairs(plaques) do
        local p = saved.pins[id]
        if p and pl.holder.Parent then
            local half = pl.holder.AbsoluteSize / 2
            local hx,hy = math.min(half.X,vp.X/2), math.min(half.Y,vp.Y/2)
            local x,y = math.clamp(p.x*vp.X,hx,vp.X-hx), math.clamp(p.y*vp.Y,hy,vp.Y-hy)
            p.x,p.y = x/vp.X,y/vp.Y; pl.holder.Position = UDim2.fromScale(p.x,p.y)
        end
    end
    save()
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), clampPlaques)
task.defer(clampPlaques)

-- Строка ролей для панели статуса (свою роль помечаем "вы").
local function rolesLine()
    local murderers, sheriffs = {}, {}
    for _,p in ipairs(Players:GetPlayers()) do
        local role = roleOf(p)
        local name = p == player and (p.Name .. " (вы)") or p.Name
        if role == "Murderer" then table.insert(murderers, name)
        elseif role == "Sheriff" or role == "Hero" then table.insert(sheriffs, name) end
    end
    return "Убийца: " .. (#murderers > 0 and table.concat(murderers, ", ") or "—")
        .. "\nШериф/герой: " .. (#sheriffs > 0 and table.concat(sheriffs, ", ") or "—")
end

-- Подготовка оружия заранее: пока включён авто-режим, оружие уже в руках и его обработчик найден,
-- поэтому в момент выстрела не остаётся ни экипировки, ни поиска remote.
local arming, lastArm = {gun = false, knife = false}, {gun = 0, knife = 0}
local function arm(kind)
    if arming[kind] or weaponBusy then return end
    local now = os.clock()
    if now - lastArm[kind] < 0.4 then return end
    lastArm[kind] = now
    arming[kind] = true
    task.spawn(function()
        pcall(function()
            local tool = equip(kind == "gun" and "Gun" or "Knife")
            if not tool then return end
            if kind == "gun" then
                if not resolveGunRemote(tool, CONFIG.remoteWait) then setInfo("gun", "Обработчик выстрела не найден", true) end
            elseif not resolveKnifeRemote(tool) then
                setInfo("knife", "Обработчик броска не найден", true)
            end
        end)
        arming[kind] = false
    end)
end

-- Решения авто-режимов принимаются по кадрам (не чаще CONFIG.autoPeriod): задержка от видимости цели до выстрела — доли секунды.
local loopError = nil
local seen = {}
-- Ждать ровного движения цели, но не дольше CONFIG.steadyMaxWait.
local function readyToFire(kind, target, now)
    local e = seen[kind]
    if not e or e.target ~= target then e = {target = target, since = now}; seen[kind] = e end
    return steady(target) or now - e.since >= CONFIG.steadyMaxWait
end
local lastGun, lastKnife, lastTick = 0, 0, 0
connect(RunService.Heartbeat, function()
    local now = os.clock()
    sampleMotion(now)
    if now - lastTick < CONFIG.autoPeriod then return end
    lastTick = now
    local ok, err = pcall(function()
        local c = character(player)
        if state.autoShot and not roundLocked then
            local gun = toolIn(player, "Gun")
            local m = gun and murderer()
            if not gun then setInfo("gun", "Нет пистолета")
            elseif not c then setInfo("gun", "Нет живого персонажа")
            elseif not m then setInfo("gun", "Убийца не определён")
            elseif gun.Parent ~= c or not remoteReady(gun) then arm("gun"); setInfo("gun", "Подготовка оружия")
            elseif weaponBusy then setInfo("gun", "Ожидание завершения действия")
            elseif not ignoresWalls() and not visible(m, "gun") then seen.gun = nil; setInfo("gun", "Убийца за препятствием")
            elseif now - math.max(lastGun, lastFired.gun) < CONFIG.shotCooldown then setInfo("gun", "Пауза между выстрелами")
            elseif not ignoresWalls() and not readyToFire("gun", m, now) then setInfo("gun", "Жду ровного движения цели")
            else
                lastGun = now
                seen.gun = nil
                perform("gun", m, true)
            end
        else setInfo("gun", "Выключен") end
        if state.autoKnife and not roundLocked then
            local knife = toolIn(player, "Knife")
            if not knife then setInfo("knife", "Нет ножа")
            elseif not c then setInfo("knife", "Нет живого персонажа")
            elseif knife.Parent ~= c or not remoteReady(knife) then
                if nearest(false) then arm("knife"); setInfo("knife", "Подготовка оружия")
                else setInfo("knife", "Цель не найдена") end
            else
                local target, distance
                if ignoresWalls() then
                    -- Стены не важны, но предел дальности авто-броска остаётся.
                    target, distance = nearest(false)
                    if target and distance > tune.knifeMaxDistance then target = nil end
                else
                    target = nearest(true)
                end
                if not target then seen.knife = nil; setInfo("knife", "Нет цели в зоне видимости")
                elseif weaponBusy then setInfo("knife", "Ожидание завершения действия")
                elseif now - math.max(lastKnife, lastFired.knife) < CONFIG.knifeCooldown then setInfo("knife", "Пауза между бросками")
                elseif not ignoresWalls() and not readyToFire("knife", target, now) then setInfo("knife", "Жду ровного движения цели")
                else
                    lastKnife = now
                    seen.knife = nil
                    perform("knife", target, true)
                end
            end
        else setInfo("knife", "Выключен") end
    end)
    loopError = (not ok) and tostring(err) or nil
end)

-- Защита своего персонажа. Смерть засчитывает сервер: клиент не может её запретить,
-- а может только держать дистанцию от игроков с ножом и уходить с линии летящего снаряда или луча.
-- Всё движение защиты пешком (Humanoid:Move), без телепорта: быстрее WalkSpeed персонаж не уйдёт,
-- поэтому от ножа, брошенного вплотную, и от мгновенного луча пешком не уйти.
local defenseInfo = "выключена"
local dodgeStats = {parts = 0, beams = 0}

-- Чистая математика уклонения (без обращений к игре, проверяется отдельно).
-- Расстояние, на котором снаряд (pos, velocity) пролетит мимо точки, и время до ближайшего сближения.
-- Если снаряд уже миновал точку или не движется: math.huge.
local function projectileMiss(pos, velocity, point)
    local speed2 = velocity:Dot(velocity)
    if speed2 < 1e-6 then return math.huge, 0 end
    local to = point - pos
    local eta = to:Dot(velocity) / speed2
    if eta <= 0 then return math.huge, eta end
    return (to - velocity * eta).Magnitude, eta
end
-- Расстояние от точки до отрезка a-b (линия луча).
local function segmentDistance(a, b, point)
    local ab = b - a
    local len2 = ab:Dot(ab)
    if len2 < 1e-6 then return (point - a).Magnitude end
    local t = math.clamp((point - a):Dot(ab) / len2, 0, 1)
    return (point - (a + ab * t)).Magnitude
end

do
    local incoming, beams = {}, {}
    local lastEscape, lastDodge = 0, 0
    local logged = 0
    local escaping = false
    local armedAt = -math.huge
    local function worldParams()
        local list = {}
        for _,p in ipairs(Players:GetPlayers()) do
            if p.Character then table.insert(list, p.Character) end
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = list
        pcall(function() params.RespectCanCollide = true end)
        return params
    end

    -- Ходьба: цель ставит walkTo, а walkStep каждый кадр направляет Humanoid:Move к ней, пока цель не достигнута или не вышло время.
    -- Привязка к шагу рендера идёт сразу после стандартного управления игрока (его приоритет Input), иначе оно перебило бы Move.
    -- Приоритет: уклонение (2) важнее отхода (1); отход не перебивает идущее уклонение.
    local walk = {goal = nil, untilAt = 0, priority = 0}
    local function walkStop() walk.goal, walk.priority = nil, 0 end
    local function walkStopIf(priority)
        if walk.goal and walk.priority == priority then walkStop() end
    end
    local function walkTo(goal, seconds, priority)
        local now = os.clock()
        if walk.goal and now < walk.untilAt and walk.priority > priority then return false end
        walk.goal, walk.untilAt, walk.priority = goal, now + seconds, priority
        return true
    end
    local function walkSpeedOf(h)
        return h.WalkSpeed > 0 and h.WalkSpeed or CONFIG.walkSpeedFallback
    end
    local function walkStep()
        if not walk.goal then return end
        local _,h,r = character(player)
        if not r or teleporting or grabbing or os.clock() >= walk.untilAt then walkStop(); return end
        local delta = walk.goal - r.Position
        local flat = Vector3.new(delta.X, 0, delta.Z)
        if flat.Magnitude <= CONFIG.walkArrive then walkStop(); return end
        h:Move(flat.Unit, false)
    end
    pcall(function() RunService:UnbindFromRenderStep(WALK_STEP_NAME) end)
    pcall(function() RunService:BindToRenderStep(WALK_STEP_NAME, Enum.RenderPriority.Input.Value + 1, walkStep) end)

    -- Отключивший сеть игрок замирает на экране, хотя его скорость ещё показывает движение.
    local function frozen(p, r)
        local m = motion[p]
        if not m or m.count < 3 or r.AssemblyLinearVelocity.Magnitude < 4 then return false end
        local newest = m.head
        for k = 1, m.count - 1 do
            local idx = (newest - k - 1) % SAMPLES + 1
            if (m.pos[idx] - m.pos[newest]).Magnitude > 0.05 then return false end
            if m.time[newest] - m.time[idx] >= CONFIG.lagFreeze then return true end
        end
        return false
    end
    -- Во сколько раз увеличить радиус отхода для этого игрока и почему: завис (лаг-свитч), недавний рывок, ускорение.
    local function suspicion(p, r, now)
        local scale, why = 1, nil
        if frozen(p, r) then scale, why = CONFIG.lagRadiusScale, "завис" end
        if (blinks[p] or 0) > now and CONFIG.blinkRadiusScale > scale then scale, why = CONFIG.blinkRadiusScale, "рывок" end
        local v = velocityOf(p, r)
        if Vector3.new(v.X, 0, v.Z).Magnitude >= CONFIG.fastSpeed and CONFIG.fastRadiusScale > scale then
            scale, why = CONFIG.fastRadiusScale, "ускорен"
        end
        return scale, why
    end
    -- Точка, куда идти при отходе: одно из 16 направлений на CONFIG.escapeStep (или вдвое короче, если мешает стена),
    -- откуда расстояние до самой близкой угрозы (в долях её радиуса) больше всего. Нужны путь без стены и пол под ногами.
    -- Если ни одна точка не удаляет от угрозы заметно сильнее, чем стоим сейчас: nil.
    local function walkAway(from, entries, params)
        local function worst(spot)
            local w = math.huge
            for _,e in ipairs(entries) do w = math.min(w, (spot - e.pos).Magnitude / e.radius) end
            return w
        end
        local function floorAt(point)
            return Workspace:Raycast(point, Vector3.new(0, -10, 0), params) ~= nil
        end
        local best, bestScore
        for _,scale in ipairs({1, 0.5}) do
            for k = 0, 15 do
                local dir = CFrame.Angles(0, k * math.pi / 8, 0):VectorToWorldSpace(Vector3.new(0, 0, 1))
                local spot = from + dir * (CONFIG.escapeStep * scale)
                if not Workspace:Raycast(from, spot - from, params) and floorAt(spot) and floorAt(from + (spot - from) * 0.5) then
                    local score = worst(spot)
                    if not bestScore or score > bestScore then best, bestScore = spot, score end
                end
            end
        end
        if best and bestScore > worst(from) + 0.02 then return best end
    end
    -- Отход пешком: начинается, когда любая угроза ближе своего радиуса, и идёт, пока все угрозы не дальше радиус * CONFIG.escapeSafeScale.
    -- Путь пересчитывается каждые CONFIG.escapeCooldown секунд по текущим позициям угроз.
    local function escape(now, myRoot, h)
        local list = threats()
        if #list == 0 then
            escaping = false
            walkStopIf(1)
            defenseInfo = "угроз с ножом нет"
            return
        end
        local entries, inside, clearAll = {}, false, true
        local closestDistance, closestWhy, hitWhy
        for _,p in ipairs(list) do
            local _,_,r = character(p)
            if r then
                local scale, why = suspicion(p, r, now)
                local radius = tune.escapeRadius * scale
                local d = (r.Position - myRoot.Position).Magnitude
                table.insert(entries, {pos = r.Position, radius = radius})
                if d <= radius then inside = true; hitWhy = why or hitWhy end
                if d < radius * CONFIG.escapeSafeScale then clearAll = false end
                if not closestDistance or d < closestDistance then closestDistance, closestWhy = d, why end
            end
        end
        if #entries == 0 then escaping = false; walkStopIf(1); return end
        if not escaping and not inside then
            -- Свежее сообщение об отходе или уклонении не затираем сразу.
            if closestDistance and now - math.max(lastEscape, lastDodge) > 2 then
                defenseInfo = "угроза в " .. math.floor(closestDistance + 0.5) .. " м" .. (closestWhy and (" (" .. closestWhy .. ")") or "")
            end
            return
        end
        if clearAll then
            escaping = false
            walkStopIf(1)
            lastEscape = now
            defenseInfo = "отошёл на безопасное расстояние"
            return
        end
        escaping = true
        if now - lastEscape < CONFIG.escapeCooldown then return end
        local spot = walkAway(myRoot.Position, entries, worldParams())
        if not spot then defenseInfo = "отходить некуда"; return end
        lastEscape = now
        walkTo(spot, CONFIG.escapeStep / walkSpeedOf(h) + 0.4, 1)
        defenseInfo = "отхожу от угрозы" .. (hitWhy and (" (" .. hitWhy .. ")") or "")
    end
    -- Самый короткий шаг: шаги растут от CONFIG.dodgeStepMin до CONFIG.dodgeStepMax (но не дальше maxStep, сколько успеть пройти пешком),
    -- на каждом шаге берутся 8 направлений.
    -- Возвращается первая точка, где score(точка) >= target, нет стены по пути и есть пол.
    -- Если цели не достичь, возвращается лучшая допустимая точка на максимальном шаге.
    local function chooseSpot(myPos, score, target, params, maxStep)
        if maxStep and maxStep < 0.2 then return nil end
        local function valid(spot)
            return not Workspace:Raycast(myPos, spot - myPos, params)
                and Workspace:Raycast(spot, Vector3.new(0, -10, 0), params) ~= nil
        end
        local dirs = {}
        for k = 0, 7 do
            dirs[k + 1] = CFrame.Angles(0, k * math.pi / 4, 0):VectorToWorldSpace(Vector3.new(0, 0, 1))
        end
        local limit = math.max(CONFIG.dodgeStepMin, math.min(CONFIG.dodgeStepMax, maxStep or CONFIG.dodgeStepMax))
        local options
        local step = CONFIG.dodgeStepMin
        while step <= limit + 1e-6 do
            options = {}
            for _,dir in ipairs(dirs) do
                local spot = myPos + dir * step
                table.insert(options, {spot, score(spot)})
            end
            table.sort(options, function(a, b) return a[2] > b[2] end)
            for _,o in ipairs(options) do
                if o[2] < target then break end
                if valid(o[1]) then return o[1], o[2] end
            end
            step = step + CONFIG.dodgeStepGrow
        end
        for _,o in ipairs(options or {}) do
            if valid(o[1]) then return o[1], o[2] end
        end
    end
    -- Есть ли у кого-то из других игроков в руках оружие, которым могут убить вас: нож, а если вы убийца, то пистолет.
    local function armedNearby(role)
        local name = role == "Murderer" and "Gun" or "Knife"
        for _,p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                local c = character(p)
                if c and c:FindFirstChild(name) then return true end
            end
        end
        return false
    end
    -- Первые CONFIG.dodgeLogLimit уклонений печатаются в F9: так видно, что именно считается снарядом на этом билде.
    local function logDodge(kind, inst, detail)
        if logged >= CONFIG.dodgeLogLimit then return end
        logged = logged + 1
        print("[SystemMM2Lite] уклонение (" .. kind .. "): " .. inst.ClassName .. " " .. inst:GetFullName() .. " " .. detail)
    end
    -- Имя летящего ножа и пули неизвестно: опасной считается любая новая быстрая деталь, летящая в персонажа.
    -- Скорость берётся из AssemblyLinearVelocity уже в первый кадр, если она есть, иначе по двум замерам позиции.
    -- Деталь отслеживается дальше и после шага: если она сменит курс, будет новый шаг (не больше CONFIG.dodgeMaxSteps).
    local function dodgeParts(now, myRoot, h)
        local myPos = myRoot.Position
        for part,f in pairs(incoming) do
            if not part.Parent or now - f.born > CONFIG.dodgeTrackTime or (f.steps or 0) >= CONFIG.dodgeMaxSteps then
                incoming[part] = nil
            else
                local pos = part.Position
                local velocity
                if not f.pos then
                    local v0 = part.AssemblyLinearVelocity
                    if v0.Magnitude >= CONFIG.dodgeMinSpeed then velocity = v0 end
                    f.pos, f.time = pos, now
                elseif (pos - f.pos).Magnitude > 0.05 and now > f.time then
                    velocity = (pos - f.pos) / (now - f.time)
                    f.pos, f.time = pos, now
                end
                if velocity and velocity.Magnitude >= CONFIG.dodgeMinSpeed and now - lastDodge >= CONFIG.dodgeCooldown
                    and not belongsToPlayer(part) then
                    local miss, eta = projectileMiss(pos, velocity, myPos)
                    if eta > 0 and eta <= CONFIG.dodgeWindow and miss <= tune.dodgeRadius then
                        -- Дальше, чем успеть пройти до сближения, шаг не берём.
                        local reach = walkSpeedOf(h) * eta
                        local spot, spotMiss = chooseSpot(myPos, function(s)
                            return (projectileMiss(pos, velocity, s))
                        end, tune.dodgeRadius + CONFIG.dodgeMargin, worldParams(), reach)
                        if spot and spotMiss > miss + 0.2 then
                            f.steps = (f.steps or 0) + 1
                            lastDodge = now
                            dodgeStats.parts = dodgeStats.parts + 1
                            logDodge("деталь", part, string.format("скорость %.0f, до сближения %.2f с, промах %.1f",
                                velocity.Magnitude, eta, miss))
                            walkTo(spot, eta + 0.4, 2)
                            defenseInfo = "ухожу от летящей детали"
                        elseif not spot then
                            defenseInfo = "уклониться некуда"
                        end
                    end
                end
            end
        end
    end
    -- Луч выстрела (Beam): отрезок между Attachment0 и Attachment1. Мгновенный луч сервер, скорее всего, уже обсчитал,
    -- поэтому шаг пешком помогает только если попадание решается с задержкой; что это так на этом билде, не проверено.
    local function dodgeBeams(now, myRoot, c)
        for beam,f in pairs(beams) do
            if not beam.Parent or now - f.born > CONFIG.dodgeBeamWait then
                beams[beam] = nil
            else
                local a0, a1 = beam.Attachment0, beam.Attachment1
                if a0 and a1 then
                    beams[beam] = nil
                    local a, b = a0.WorldPosition, a1.WorldPosition
                    -- Свои лучи (и всё, что появилось сразу после нашего выстрела) пропускаем.
                    local own = beam:IsDescendantOf(c) or a0:IsDescendantOf(c) or a1:IsDescendantOf(c)
                        or now - lastFired.gun < 0.6
                    if not own and (b - a).Magnitude >= CONFIG.dodgeBeamMinLength
                        and now - lastDodge >= CONFIG.dodgeCooldown then
                        local myPos = myRoot.Position
                        local d = segmentDistance(a, b, myPos)
                        if d <= CONFIG.dodgeBeamRadius then
                            local spot, spotD = chooseSpot(myPos, function(s) return segmentDistance(a, b, s) end,
                                CONFIG.dodgeBeamRadius + CONFIG.dodgeMargin, worldParams())
                            if spot and spotD > d + 0.2 then
                                lastDodge = now
                                dodgeStats.beams = dodgeStats.beams + 1
                                logDodge("луч", beam, string.format("длина %.0f, расстояние до луча %.1f", (b - a).Magnitude, d))
                                walkTo(spot, 0.6, 2)
                                defenseInfo = "ухожу от луча"
                            elseif not spot then
                                defenseInfo = "уклониться от луча некуда"
                            end
                        end
                    end
                end
            end
        end
    end

    -- Учёт новых объектов. Игровые лучи могут появляться уже после серверного попадания.
    connect(Workspace.DescendantAdded, function(obj)
        if not running then return end
        if obj:IsA("BasePart") and state.dodge and not obj:IsDescendantOf(hud.tracers) then
            incoming[obj] = {born = os.clock(), steps = 0}
        elseif obj:IsA("Beam") then
            if state.dodge and CONFIG.dodgeBeams then beams[obj] = {born = os.clock()} end
            if state.bulletTracer then
                task.spawn(function()
                    local deadline = os.clock() + CONFIG.dodgeBeamWait
                    while running and obj.Parent and os.clock() < deadline do
                        local a, b = obj.Attachment0, obj.Attachment1
                        if a and b then
                            local ok, p0, p1 = pcall(function() return a.WorldPosition, b.WorldPosition end)
                            if ok and (p1 - p0).Magnitude >= CONFIG.dodgeBeamMinLength and hud.trace then
                                pcall(hud.trace, p0, p1)
                            end
                            return
                        end
                        RunService.Heartbeat:Wait()
                    end
                end)
            end
        end
    end)
    connect(RunService.Heartbeat, function()
        local ok, err = pcall(function()
            local now = os.clock()
            local c, h, r = character(player)
            if not c or teleporting or grabbing then walkStop(); return end
            if state.escape then escape(now, r, h) else escaping = false; walkStopIf(1) end
            if state.dodge then
                local role = roleOf(player)
                if armedNearby(role) then armedAt = now end
                local allowed = not state.dodgeArmedOnly or now - armedAt <= CONFIG.dodgeArmedGrace
                if allowed then dodgeParts(now, r, h); dodgeBeams(now, r, c)
                else table.clear(incoming); table.clear(beams) end
            else
                walkStopIf(2)
                table.clear(incoming); table.clear(beams)
            end
        end)
        if not ok then defenseInfo = "ошибка защиты: " .. tostring(err) end
    end)
end

-- Target HUD показывает доступные локальному клиенту данные, а не подтверждение попадания.
do
    local lastTarget, lastTargetUntil = nil, 0
    local panel = create("Frame", {Name = "TargetHUD", AnchorPoint = Vector2.new(.5,1),
        Position = UDim2.new(.5,0,1,-100), Size = UDim2.fromOffset(280,76),
        BackgroundColor3 = Color3.fromRGB(15,15,16), BackgroundTransparency = .08, Visible = false, ZIndex = 60}, gui)
    corner(panel, 12); local outline = border(panel, .27); outline.Color = Color3.fromRGB(140,140,145)
    local accent = create("Frame", {Position = UDim2.fromOffset(0,13), Size = UDim2.new(0,3,1,-26),
        BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(228,228,230), ZIndex = 61}, panel)
    corner(accent, 2)
    local title = text(panel, "ЦЕЛЬ", 10, muted, {Position = UDim2.fromOffset(12,6), Size = UDim2.new(1,-24,0,15), ZIndex = 62})
    local name = text(panel, "", 15, white, {Position = UDim2.fromOffset(12,21), Size = UDim2.new(1,-24,0,22), Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, ZIndex = 62})
    local hpText = text(panel, "", 10, muted, {Position = UDim2.fromOffset(12,44), Size = UDim2.new(1,-24,0,13), ZIndex = 62})
    local bar = create("Frame", {Position = UDim2.new(0,12,1,-10), Size = UDim2.new(1,-24,0,4), BackgroundColor3 = Color3.fromRGB(57,59,74), BorderSizePixel = 0, ZIndex = 61}, panel)
    corner(bar, 2)
    local fill = create("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = Color3.fromRGB(228,228,230), BorderSizePixel = 0, ZIndex = 62}, bar); corner(fill, 2)
    hud.target = function(p) lastTarget, lastTargetUntil = p, os.clock() + 3 end
    local prev = 0
    connect(RunService.Heartbeat, function()
        if os.clock() - prev < .1 then return end
        prev = os.clock()
        local target, mode
        if os.clock() < lastTargetUntil and lastTarget then target, mode = lastTarget, "ЦЕЛЬ АТАКИ"
        elseif serverRole(player) == "Sheriff" or serverRole(player) == "Hero" or toolIn(player, "Gun") then
            target, mode = murderer(), "УБИЙЦА"
        end
        local _, hum, r = character(target)
        panel.Visible = state.targetHud and hum ~= nil
        if not panel.Visible then return end
        local _,_,me = character(player)
        title.Text = mode
        name.Text = target.DisplayName .. "  @" .. target.Name
        local distance = me and math.floor((me.Position - r.Position).Magnitude + .5) or 0
        hpText.Text = string.format("HP  %d / %d     •     %d studs", math.max(0, math.floor(hum.Health + .5)), math.floor(hum.MaxHealth + .5), distance)
        fill.Size = UDim2.fromScale(hum.MaxHealth > 0 and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0, 1)
    end)
end

-- Короткая локальная линия; она не меняет физику или результат попадания.
do
    local debris = game:GetService("Debris")
    hud.trace = function(a,b)
        if not state.bulletTracer or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
        local delta = b - a
        if delta.Magnitude < 1 or delta.Magnitude > 3000 then return end
        local part = create("Part", {Name = "SystemMM2Tracer", Anchored = true, CanCollide = false,
            CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon,
            Color = Color3.fromRGB(235, 235, 240), Transparency = .22, Size = Vector3.new(.055,.055,delta.Magnitude),
            CFrame = CFrame.lookAt((a+b)/2,b)}, hud.tracers)
        debris:AddItem(part, .18)
    end
end

-- Диагностика и полная очистка при повторном запуске.
task.spawn(function()
    while running do
        pcall(function()
            info.Text = rolesLine() .. "\nЗащита: " .. defenseInfo .. "  •  уклоны " .. dodgeStats.parts .. "/" .. dodgeStats.beams
                .. "\nВыстрел: " .. shootInfo .. "  •  нож: " .. knifeInfo
                .. (loopError and ("\nАвто: " .. loopError) or "") .. (espError and ("\nESP: " .. espError) or "")
        end)
        task.wait(.35)
    end
end)
env.SystemMM2Lite = {Unload = function()
    if not running then return end
    running = false
    pcall(function() RunService:UnbindFromRenderStep(WALK_STEP_NAME) end)
    pcall(function() if state.hideUI then hideUI(false) end end)
    for _, c in ipairs(links) do pcall(function() c:Disconnect() end) end
    for _, pl in pairs(plaques) do pcall(pl.cleanup) end
    pcall(function() gui:Destroy() end)
    pcall(function() espFolder:Destroy() end)
    pcall(function() hud.tracers:Destroy() end)
end}