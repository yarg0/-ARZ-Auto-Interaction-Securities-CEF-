script_name("{e6953e}Auto-Interaction Securities {ffffff}by yargoff")
script_author('yargoff')

local tag = '{c99732}[Auto-Interaction Securities]{ffffff}'
local base_color = 0xFFe69f35

local ev = require('lib.samp.events')
local imgui = require 'mimgui'
local ffi = require('ffi')
local encoding = require 'encoding'
encoding.default = 'CP1251'
u8 = encoding.UTF8

function json(filePath)
    local filePath = getWorkingDirectory()..'\\config\\'..(filePath:find('(.+).json') and filePath or filePath..'.json')
    local class = {}
    if not doesDirectoryExist(getWorkingDirectory()..'\\config') then
        createDirectory(getWorkingDirectory()..'\\config')
    end
    
    function class:Save(tbl)
        if tbl then
            local F = io.open(filePath, 'w')
            F:write(encodeJson(tbl) or {})
            F:close()
            return true, 'ok'
        end
        return false, 'table = nil'
    end

    function class:Load(defaultTable)
        if not doesFileExist(filePath) then
            class:Save(defaultTable or {})
        end
        local F = io.open(filePath, 'r+')
        local TABLE = decodeJson(F:read() or {})
        F:close()
        for def_k, def_v in next, defaultTable do
            if TABLE[def_k] == nil then
                TABLE[def_k] = def_v
            end
        end
        return TABLE
    end

    return class
end

local name_file = 'Auto-Interaction Securities.json'
local settings = json(name_file):Load({
    AutoSpawnPet = false,
    autoEatPet1 = false,
    autoEatPet2 = false,
    SOTG = false,
    typeEat1 = '',
    slotEda1 = '',
    ItemQuantity1 = '',
    typeEat2 = '',
    slotEda2 = '',
    ItemQuantity2 = '',
    Security = {},
    SpPet1 = {
        name = '',
        id = '',
        slot = ''
    },
    SpPet2 = {
        name = '',
        id = '',
        slot = ''
    },
    TimeUsePet = 0,
    TimeUseEat = 0
})

settings.SpPet1 = settings.SpPet1 or {}
settings.SpPet2 = settings.SpPet2 or {}

local renderWindow = imgui.new.bool(false)

local AutoSpPet = imgui.new.bool(settings.AutoSpawnPet)
local AutoEatPet1 = imgui.new.bool(settings.autoEatPet1)
local AutoEatPet2 = imgui.new.bool(settings.autoEatPet2)
local SOTG = imgui.new.bool(settings.SOTG)
local TimeUsePet = imgui.new.int(settings.TimeUsePet)
local TimeUseEat = imgui.new.int(settings.TimeUseEat)

local ComboTest1 = imgui.new.int()
local ComboTest2 = imgui.new.int()
local item_list = {}
for i, v in ipairs(settings.Security or {}) do
    table.insert(item_list, u8(string.format('%s [ID:%d | Slot:%d]', v.name, v.id, v.slot)))
end
local ImItems = imgui.new['const char*'][#item_list](item_list)

local typeEat = {
    [512] = 'Чипсы',
    [783] = 'Мясо',
    [1513] = 'Монеты охотника'
}

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme()
end)

local newFrame = imgui.OnFrame(
    function() return renderWindow[0] end,
    function(player)
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 300, 360
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin('Auto-Interaction Securities', renderWindow, imgui.WindowFlags.AlwaysAutoResize + imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoScrollbar + imgui.WindowFlags.NoResize) then
            if imgui.Checkbox(u8'Автопризыв охранника', AutoSpPet) then
                settings.AutoSpawnPet = AutoSpPet[0]
                json(name_file):Save(settings)
            end
            if imgui.Checkbox(u8'Призыв 2-ух охр-ов', SOTG) then
                settings.SOTG = SOTG[0]
                json(name_file):Save(settings)
            end
            imgui.Text(u8('Спавн охранников через '..settings.TimeUsePet..' сек. \nпосле подключения к серверу'))
            if imgui.SliderInt(u8'##Через сколько сп охранников', TimeUsePet, 0, 20) then
                settings.TimeUsePet = TimeUsePet[0]
                json(name_file):Save(settings)
            end
            if imgui.Checkbox(u8'Автокормление основного охранника', AutoEatPet1) then
                settings.autoEatPet1 = AutoEatPet1[0]
                json(name_file):Save(settings)
            end
            if settings.SOTG then
                if imgui.Checkbox(u8'Автокормление второго охранника', AutoEatPet2) then
                    settings.autoEatPet2 = AutoEatPet2[0]
                    json(name_file):Save(settings)
                end
            end
            if imgui.Button(u8'Получить список охранников') then
                lua_thread.create(CheckAllPet)
            end
            if imgui.BeginChild('Основной охранник', imgui.ImVec2(140, 80), true) then
                imgui.Text(u8'Основной охранник:')
                imgui.Text(u8((settings.SpPet1.name) or ('Отсутствует')))
                imgui.PushItemWidth(125)
                if imgui.Combo(u8'##1', ComboTest1, ImItems, #item_list) then
                    local index = ComboTest1[0] + 1

                    local selected = settings.Security[index]
                    if selected then
                        settings.SpPet1 = {
                            name = selected.name,
                            id = selected.id,
                            slot = selected.slot
                        }

                        sampAddChatMessage(tag..' Выбран: '..selected.name, base_color)
                        json(name_file):Save(settings)
                    end
                end
                imgui.PopItemWidth()
                imgui.EndChild()
            end
            if settings.SOTG then
                imgui.SameLine()
                if imgui.BeginChild('Второй охранник', imgui.ImVec2(140, 80), true) then
                    imgui.Text(u8'Второй охранник:')
                    imgui.Text(u8((settings.SpPet2.name) or ('Отсутствует')))
                    imgui.PushItemWidth(125)
                    if imgui.Combo(u8'##2',ComboTest2,ImItems, #item_list) then
                        local index = ComboTest2[0] + 1

                        local selected = settings.Security[index]
                        if selected then
                            settings.SpPet2 = {
                                name = selected.name,
                                id = selected.id,
                                slot = selected.slot
                            }

                            sampAddChatMessage(tag..' Выбран: '..selected.name, base_color)
                            json(name_file):Save(settings)
                        end
                    end
                    imgui.PopItemWidth()
                    imgui.EndChild()
                end
            end
            imgui.Text(u8'Выбрать тип еды:')
            if imgui.BeginChild('Еда для первого', imgui.ImVec2(140, 135), true) then
                imgui.Text(u8('Для основного \nохранника: \n'))
                imgui.Text('')
                imgui.SameLine()
                for i, v in pairs(typeEat) do
                    local type = tonumber(settings.typeEat1)
                    if i == type then
                        imgui.Text(u8(v))
                    end
                end
                for ideat, type in pairs(typeEat) do
                    if imgui.Button(u8(type)) then
                        if type then
                            local IDeat = tostring(ideat)
                            settings.typeEat1 = IDeat
                            local status, code = json(name_file):Save(settings)
                            sampAddChatMessage(tag..' Для осноговного охранника вы выбрали тип еды - '..type, base_color)
                            sampAddChatMessage(tag..' Учтите, что не каждый охранник в игре может есть то, что выбрали!', base_color)
                        end
                    end
                end
                imgui.EndChild()
            end
            if settings.SOTG then
                imgui.SameLine()
                if imgui.BeginChild('Еда для второго', imgui.ImVec2(140, 135), true) then
                    imgui.Text(u8('Для второго \nохранника: \n'))
                    imgui.Text('')
                    imgui.SameLine()
                    for i, v in pairs(typeEat) do
                        local type = tonumber(settings.typeEat2)
                        if i == type then
                            imgui.Text(u8(v))
                        end
                    end
                    for ideat, type in pairs(typeEat) do
                        if imgui.Button(u8(type)) then
                            if type then
                                local IDeat = tostring(ideat)
                                settings.typeEat2 = IDeat
                                local status, code = json(name_file):Save(settings)
                                sampAddChatMessage(tag..' Для второго охранника вы выбрали тип еды - '..type, base_color)
                                sampAddChatMessage(tag..' Учтите, что не каждый охранник в игре может есть то, что выбрали!', base_color)
                            end
                        end
                    end
                    imgui.EndChild()
                end
            end
            imgui.Text(u8'В какую минуту будет автоеда:')
            if imgui.SliderInt(u8'##В какую минуту будет автоеда', TimeUseEat, 0, 59) then
                settings.TimeUseEat = TimeUseEat[0]
                json(name_file):Save(settings)
            end
            imgui.End()
        end
    end
)

local sppet1, sppet2 = false, false
local offpet1, offpet2 = false, false
local eatpet1, eatpet2 = false, false
local checkAllPet = false

local triggered = false
function main()
    while not isSampAvailable() do wait(0) end

    sampAddChatMessage(tag..' Скрипт загружен! Автор: {7ce653}yargoff', base_color)

    sampRegisterChatCommand('ais', function()
        renderWindow[0] = not renderWindow[0]
    end)
    
    sampRegisterChatCommand('sppet', SpawnPet)
    sampRegisterChatCommand('allsppet', function ()
        lua_thread.create(AutoSpawnPet)
    end)
    sampRegisterChatCommand('offpet', Offpets)
    sampRegisterChatCommand('fasteat', EatPet)

    sampRegisterChatCommand('allpet', function ()
       lua_thread.create(CheckAllPet) 
    end)

    sampRegisterChatCommand('rais', function ()
        thisScript():reload()
    end)
    while true do
        wait(0)

        if settings.autoEatPet1 then

            local timeMSK = getMSKTime()  -- Например: "14:01"
            local currentMinute = tonumber(string.sub(timeMSK, 4, 5))  -- Извлекаем минуты как число

            -- Проверяем, что сейчас N-я минута любого часа
            if currentMinute == settings.TimeUseEat and not triggered then
                triggered = true
                AutoEatpet()  -- Выполняем действие
                sampAddChatMessage(tag .. ' Запускаю автокормежку охранника по таймеру - ' .. timeMSK, base_color)
            end

            -- Сбрасываем флаг в начале следующей минуты
            if currentMinute ~= 1 then
                triggered = false
            end

            wait(30000)  -- Ждём 30 секунд перед следующей проверкой

        end

    end
end

function SpawnPet(arg)
    local n = tonumber(arg)
    if not n or n == 1 then
        sppet1 = true
    elseif n == 2 then
        sppet2 = true
    end

    emul_num({220, 0, 27, 64})
    sampSendChat('/invent')
end

function AutoSpawnPet()
    SpawnPet(1)
    if settings.SOTG then
        wait(3500)
        SpawnPet(2)
    end
end

function Offpets(arg)
    local n = tonumber(arg)
    if not n or n == 1 then
        offpet1 = true
    elseif n == 2 then
        offpet2 = true
    end
    emul_num({220, 0, 27, 64})
    sampSendChat('/invent')
end

function EatPet(arg)
    local n = tonumber(arg)
    if not n or n == 1 then
        eatpet1 = true
    elseif n == 2 then
        eatpet2 = true
    end
    emul_num({220, 0, 27, 64})
    sampSendChat('/invent')
end

function AutoEatpet()
    EatPet(1)
    if settings.autoEatPet2 then
        wait(3500)
        EatPet(2)
    end
end

function CheckAllPet()
    checkAllPet = true
    emul_num({220, 0, 27, 64})
    sampSendChat('/invent')

    wait(500)
    sampAddChatMessage(tag..' Перезагружаю скрипт для подгрузки нового списка!', base_color)
    thisScript():reload()
end

addEventHandler('onReceivePacket', function (id, bs)
    if id == 220 then
        raknetBitStreamIgnoreBits(bs, 8)
        if (raknetBitStreamReadInt8(bs) == 17) then
            raknetBitStreamIgnoreBits(bs, 32)
            local length = raknetBitStreamReadInt16(bs)
            local encoded = raknetBitStreamReadInt8(bs)
            local str = (encoded ~= 0) and raknetBitStreamDecodeString(bs, length + encoded) or raknetBitStreamReadString(bs, length)

            for i = 1,2 do
                local ftypeEat = 'typeEat' .. i
                local fslotEda = 'slotEda' .. i
                local fItemQuantity = 'ItemQuantity' .. i

                local slot, quantity = str:match('slot":(%d+),"available":1,"blackout":0,"item":'..tostring(settings[ftypeEat])..',"amount":(%d+)') -- Определение еды

                if quantity then
                    settings[fslotEda] = slot
                end
                if slot then
                    settings[fItemQuantity] = quantity
                end

                json(name_file):Save(settings)
            end

            if str:find('event.setActiveView') and str:find('Inventory') then -- Взаимодействие с инвентарем
            
                if not (checkAllPet or (sppet1 or sppet2) or (offpet1 or offpet2) or (eatpet1 or eatpet2)) then
                    return
                end

                sendCEF('requestShowingInventory|28')
                if checkAllPet then
                    sendCEF('inventoryClose')
                end

                if sppet1 then
                    sendCEF('clickOnMenu|{"id": '..settings.SpPet1.id..'}')
                    sendCEF('inventoryClose')
                elseif sppet2 then
                    sendCEF('clickOnMenu|{"id": '..settings.SpPet2.id..'}')
                    sendCEF('inventoryClose')
                end

                if offpet1 then
                    sendCEF('clickOnMenu|{"id": '..settings.SpPet1.id..'}')
                    sendCEF('inventoryClose')
                elseif offpet2 then
                    sendCEF('clickOnMenu|{"id": '..settings.SpPet2.id..'}')
                    sendCEF('inventoryClose')
                end

                if eatpet1 then
                    sendCEF('useItemOnSecurity|{"from":{"amount":'..settings.ItemQuantity1..',"slot":'..settings.slotEda1..',"type":1},"id":'..settings.SpPet1.id..'}')
                    eatpet1  = false
                    sendCEF('inventoryClose')
                elseif eatpet2 then
                    sendCEF('useItemOnSecurity|{"from":{"amount":'..settings.ItemQuantity2..',"slot":'..settings.slotEda2..',"type":1},"id":'..settings.SpPet2.id..'}')
                    eatpet2  = false
                    sendCEF('inventoryClose')
                end

                return false
            end

            if str:find('event.inventory.playerInventory') and str:find('securities') then -- Взаимодействие с пунктом охранника
                if checkAllPet then
                    sampAddChatMessage(tag..' Сканирую всех охранников...', base_color)

                    local securitiesArray = str:match('"securities"%s*:%s*%[(.-)%]')
                    if not securitiesArray then return end

                    settings.Security = {}

                    for obj in securitiesArray:gmatch('%b{}') do
                        local name = obj:match('%"name"%s*:%s*%"([^"]+)"')
                        local id = obj:match('%"id"%s*:%s*(%d+)')
                        local slot = obj:match('%"slot"%s*:%s*(%d+)')

                        -- пропускаем пустые слоты
                        if name and id and slot then
                            sampAddChatMessage(tag..
                                string.format(' Охранник: %s | ID: %s | Slot: %s', name, id, slot),
                                base_color
                            )

                            table.insert(settings.Security, {
                                name = name,
                                id = id,
                                slot = slot
                            })
                        end
                    end

                    json(name_file):Save(settings)
                    checkAllPet = false
                    sendCEF('inventoryClose')
                end
            end
        end
    end
end)

function ev.onShowDialog(id, st, tit, b1, b2, text)

    if tit:match('{BFBBBA}Призыв охранника') then
        sampSendDialogResponse(id, 1, nil, '')
        return false
    end
    
    if id == 25756 then
        if sppet1 or sppet2 then
            if text:match('%{C0C0C0%}%[1%] %{FFFFFF%}Заспавнить рядом с собой') then
                sampSendDialogResponse(id, 1, 0, '')
            elseif text:match('%{C0C0C0%}%[%d+%] %{FFFFFF%}Спрятать') then
                sampAddChatMessage(tag..' Ваш охранник уже заспавнен!', base_color)
            end
            sampCloseCurrentDialogWithButton(0)
            sppet1, sppet2 = false, false
            return false
        end

        if offpet1 or offpet2 then

            if text:match('%[%d+%] {.-}Отправить за доставкой') then
                sampSendDialogResponse(id, 1, 1, '')
            elseif text:match('%{C0C0C0%}%[%d+%] %{FFFFFF%}Спрятать') then
                sampSendDialogResponse(id, 1, 0, '')
            end

            offpet1, offpet2 = false, false
            return false
        end
    end
    
    if tit:match('{BFBBBA}Покормить охранника') then
        sampSendDialogResponse(id, 1, nil, '')
        return false
    end

end

function ev.onServerMessage(color, text)
    local _, id = sampGetPlayerIdByCharHandle(PLAYER_PED)
    local nameplayer = sampGetPlayerNickname(id)
   
    if text:find('{DFCFCF}%[Подсказка%] {DC4747}На сервере есть инвентарь, используйте клавишу Y для работы с ним.') then
        if settings.AutoSpawnPet then
            lua_thread.create(function ()
                wait(settings.TimeUsePet * 1000)
                AutoSpawnPet()
            end)
        end
	end

    if text:match(nameplayer..' накормил%(а%) своего охранника') then
        if settings.autoEatPet then
            eatpet1, eatpet2 = false, false
            sampAddChatMessage(tag.. ' Вы покормили своего друга! Ухожу в КД до следующего применения...', base_color)
        end
    end

    if text:match('Ваш личный охранник голоден, его необходимо покормить!') then
        AutoEatpet()
    end

    if text:match('Призыв личного охранника отменён!') and color == -1104335361 then
        sppet1, sppet2 = false, false
        sendCEF('inventoryClose')
        sampAddChatMessage(tag..' Вы отменили призыв...', base_color)
    end

    if text:match('%[Ошибка%] %{ffffff%}У вас нету охранников!') then
        sampAddChatMessage(tag..' У вас нет ни одного охранника! Выгружаю скрипт!', base_color)
        return
        thisScript():unload()
    end
end

sendCEF = function(str)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 220)
    raknetBitStreamWriteInt8(bs, 18)
    raknetBitStreamWriteInt16(bs, #str)
    raknetBitStreamWriteString(bs, str)
    raknetBitStreamWriteInt32(bs, 0)
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

function emul_num(array)
    local bs = raknetNewBitStream()
    for i, byte in ipairs(array) do
        raknetBitStreamWriteInt8(bs, byte)
    end
    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

function getMSKTime()
    local utc = os.time(os.date("!*t"))      -- UTC
    local msk = utc + 3 * 3600                -- UTC+3 (МСК)
    return os.date("%H:%M", msk)
end

function theme() -- Стиль mimgui
    imgui.SwitchContext()
    local style = imgui.GetStyle()
    local colors = style.Colors
    local clr = imgui.Col
    local ImVec4 = imgui.ImVec4
    local ImVec2 = imgui.ImVec2

    style.WindowPadding = imgui.ImVec2(8, 8)
    style.WindowRounding = 6
    style.ChildRounding = 5
    style.FramePadding = imgui.ImVec2(5, 3)
    style.FrameRounding = 3.0
    style.ItemSpacing = imgui.ImVec2(5, 4)
    style.ItemInnerSpacing = imgui.ImVec2(4, 4)
    style.IndentSpacing = 21
    style.ScrollbarSize = 10.0
    style.ScrollbarRounding = 13
    style.GrabMinSize = 8
    style.GrabRounding = 1
    style.WindowTitleAlign = imgui.ImVec2(0.5, 0.5)
    style.ButtonTextAlign = imgui.ImVec2(0.5, 0.5)

    colors[clr.Text]                   = ImVec4(0.95, 0.96, 0.98, 1.00);
    colors[clr.TextDisabled]           = ImVec4(0.29, 0.29, 0.29, 1.00);
    colors[clr.WindowBg]               = ImVec4(0.14, 0.14, 0.14, 1.00);
    colors[clr.ChildBg]                = ImVec4(0.12, 0.12, 0.12, 1.00);
    colors[clr.PopupBg]                = ImVec4(0.08, 0.08, 0.08, 0.94);
    colors[clr.Border]                 = ImVec4(0.14, 0.14, 0.14, 1.00);
    colors[clr.BorderShadow]           = ImVec4(1.00, 1.00, 1.00, 0.10);
    colors[clr.FrameBg]                = ImVec4(0.22, 0.22, 0.22, 1.00);
    colors[clr.FrameBgHovered]         = ImVec4(0.18, 0.18, 0.18, 1.00);
    colors[clr.FrameBgActive]          = ImVec4(0.09, 0.12, 0.14, 1.00);
    colors[clr.TitleBg]                = ImVec4(0.14, 0.14, 0.14, 0.81);
    colors[clr.TitleBgActive]          = ImVec4(0.14, 0.14, 0.14, 1.00);
    colors[clr.TitleBgCollapsed]       = ImVec4(0.00, 0.00, 0.00, 0.51);
    colors[clr.MenuBarBg]              = ImVec4(0.20, 0.20, 0.20, 1.00);
    colors[clr.ScrollbarBg]            = ImVec4(0.02, 0.02, 0.02, 0.39);
    colors[clr.ScrollbarGrab]          = ImVec4(0.36, 0.36, 0.36, 1.00);
    colors[clr.ScrollbarGrabHovered]   = ImVec4(0.18, 0.22, 0.25, 1.00);
    colors[clr.ScrollbarGrabActive]    = ImVec4(0.24, 0.24, 0.24, 1.00);
    colors[clr.CheckMark]              = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.SliderGrab]             = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.SliderGrabActive]       = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.Button]                 = ImVec4(0.76, 0.16, 0.16, 1.00);
    colors[clr.ButtonHovered]          = ImVec4(1.00, 0.39, 0.39, 1.00);
    colors[clr.ButtonActive]           = ImVec4(1.00, 0.21, 0.21, 1.00);
    colors[clr.Header]                 = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.HeaderHovered]          = ImVec4(1.00, 0.39, 0.39, 1.00);
    colors[clr.HeaderActive]           = ImVec4(1.00, 0.21, 0.21, 1.00);
    colors[clr.ResizeGrip]             = ImVec4(1.00, 0.28, 0.28, 1.00);
    colors[clr.ResizeGripHovered]      = ImVec4(1.00, 0.39, 0.39, 1.00);
    colors[clr.ResizeGripActive]       = ImVec4(1.00, 0.19, 0.19, 1.00);
    colors[clr.Tab]                    = ImVec4(0.09, 0.09, 0.09, 1.00);
    colors[clr.TabHovered]             = ImVec4(0.58, 0.23, 0.23, 1.00);
    colors[clr.TabActive]              = ImVec4(0.76, 0.16, 0.16, 1.00);
    colors[clr.Button]                 = ImVec4(0.40, 0.39, 0.38, 0.16);
    colors[clr.ButtonHovered]          = ImVec4(0.40, 0.39, 0.38, 0.39);
    colors[clr.ButtonActive]           = ImVec4(0.40, 0.39, 0.38, 1.00);
    colors[clr.PlotLines]              = ImVec4(0.61, 0.61, 0.61, 1.00);
    colors[clr.PlotLinesHovered]       = ImVec4(1.00, 0.43, 0.35, 1.00);
    colors[clr.PlotHistogram]          = ImVec4(1.00, 0.21, 0.21, 1.00);
    colors[clr.PlotHistogramHovered]   = ImVec4(1.00, 0.18, 0.18, 1.00);
    colors[clr.TextSelectedBg]         = ImVec4(1.00, 0.32, 0.32, 1.00);
    colors[clr.ModalWindowDimBg]   = ImVec4(0.26, 0.26, 0.26, 0.60);
end