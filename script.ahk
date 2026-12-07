#SingleInstance Force
#NoEnv
SetWorkingDir %A_ScriptDir%
SetBatchLines -1

;
Global ScriptVersion := "1.0"
GH_Host := "https://raw." . "githubusercontent.com"
GH_Path := "/m1rops/ahk-GYVD/refs/heads/main/"
Global ScriptUpdateURL := GH_Host . GH_Path . "script.ahk"
Global UpdateURL := GH_Host . GH_Path . "config.ini"

Global ConfigFile := A_ScriptDir . "\config.ini"
Global UserSettingsFile := A_ScriptDir . "\user_settings.ini"

;
if !FileExist(UserSettingsFile) {
    IniWrite, Звание Фамилия, %UserSettingsFile%, Profile, Rang
    IniWrite, Ваша должность, %UserSettingsFile%, Profile, Doljnost
    IniWrite, Фамилия, %UserSettingsFile%, Profile, Familiya
}
IniRead, Rang, %UserSettingsFile%, Profile, Rang, Звание Фамилия
IniRead, Doljnost, %UserSettingsFile%, Profile, Doljnost, Ваша должность
IniRead, Familiya, %UserSettingsFile%, Profile, Familiya, Фамилия

Global SelectedDepartment := "ГАИ"
Global CurrentSearchSource := ""
Global BtnMap := {}
Global LastHoveredHwnd := 0
Global ManualUpdateCheck := false
Global FirstUpdateRun := true
Global BindsList := []
Global SelectedBindIndex := 0

;
Global KoapText := "Информация КоАП не загружена"
Global UkText := "Информация УК не загружена"
Global MainArticles_GAI := "Основные статьи КоАП/УК ГАИ не загружены"
Global MainArticles_PPSM := "Основные статьи КоАП/УК ППСМ не загружены"
Global OsnovaniyaText := "Основания не загружены"
Global GunText := "Оффлайн информация:`nСотрудник органов внутренних дел имеет право на применение оружия, то есть на производство выстрела (выстрелов) из него, в отношении лица:`n1. Совершающего нападение на сотрудника органов внутренних дел и (или) иного гражданина, когда их жизнь или здоровье подвергаются опасности;`n2. Совершающего нападение в составе группы или нападение, сопряженное с применением оружия либо взрывов, поджогов и иных общеопасных способов, использованием транспортных средств, машин или механизмов, на жилые помещения или иные законные владения граждан, помещения, иные объекты организаций, войсковой или служебный наряд органов внутренних дел, на лиц или объекты, охраняемые органами внутренних дел;`n3. Совершающего действие, непосредственно направленное на насильственное завладение находящимися у сотрудника органов внутренних дел оружием, боеприпасами к нему, боевой и специальной техникой или специальными средствами;`n4. Совершающего захват или удержание лица в качестве заложника;`n5. Застигнутого при совершении действий, указанных в абзацах втором–пятом настоящей части, и пытающегося скрыться;`n6. Совершающего побег из-под стражи, конвоя;`n7. Не подчинившегося законному требованию сотрудника органов внутренних дел немедленно сдать (положить) оружие, взрывчатое вещество, взрывное устройство или другие предметы, применение которых может угрожать жизни или здоровью сотрудника органов внутренних дел или иных граждан."

;
InitDefaultBinds()
LoadAndRegisterBinds()

;
OnMessage(0x200, "OnMouseMove")
OnMessage(0x138, "OnCtlColorStatic")

;
GoSub, CheckFullUpdate
SetTimer, CheckFullUpdate, 300000

GoSub, ShowDepartmentSelection
Return

;
ManualCheckUpdate:
{
    ManualUpdateCheck := true
    GoSub, CheckFullUpdate
    Return
}

CheckFullUpdate:
{
    ScriptChecked := false
    ConfigUpdated := false
    OsnovaniyaChanged := false

    ;
    if (!A_IsCompiled) {
        TempScript := A_Temp . "\gyvd_update_temp.ahk"
        UrlDownloadToFile, %ScriptUpdateURL%, %TempScript%

        if (!ErrorLevel && FileExist(TempScript)) {
            FileEncoding, UTF-8
            FileRead, RemoteCode, %TempScript%

            if RegExMatch(RemoteCode, "i)Global\s+ScriptVersion\s*:=\s*""([^""]+)""", MatchVer) {
                ScriptChecked := true
                RemoteVersion := MatchVer1
                if (RemoteVersion != "" && RemoteVersion != ScriptVersion) {
                    FileDelete, %A_ScriptFullPath%
                    FileAppend, %RemoteCode%, %A_ScriptFullPath%, UTF-8
                    FileDelete, %TempScript%

                    MsgBox, 262208, Автообновление, Скрипт успешно обновлен до версии %RemoteVersion%!`nСейчас произойдет перезапуск., 3
                    Reload
                    ExitApp
                }
            }
            FileDelete, %TempScript%
        }
    }

    ;
    UrlDownloadToFile, %UpdateURL%, %ConfigFile%

    if (!ErrorLevel && FileExist(ConfigFile)) {
        FileEncoding, UTF-8
        FileRead, IniContent, %ConfigFile%

        if (IniContent != "" && !InStr(IniContent, "404: Not Found")) {
            ConfigUpdated := true
            RegExMatch(IniContent, "i)Koap\s*=\s*([^\r\n]*)", MatchKoap)
            RegExMatch(IniContent, "i)Uk\s*=\s*([^\r\n]*)", MatchUk)
            RegExMatch(IniContent, "i)MainArticlesGAI\s*=\s*([^\r\n]*)", MatchMainGAI)
            RegExMatch(IniContent, "i)MainArticlesPPSM\s*=\s*([^\r\n]*)", MatchMainPPSM)
            RegExMatch(IniContent, "i)Osnovaniya\s*=\s*([^\r\n]*)", MatchOsnovaniya)
            RegExMatch(IniContent, "i)Gun\s*=\s*([^\r\n]*)", MatchGun)

            if (MatchKoap1 != "")
                KoapText := StrReplace(MatchKoap1, "\n", Chr(10))
            if (MatchUk1 != "")
                UkText := StrReplace(MatchUk1, "\n", Chr(10))
            if (MatchMainGAI1 != "")
                MainArticles_GAI := StrReplace(MatchMainGAI1, "\n", Chr(10))
            if (MatchMainPPSM1 != "")
                MainArticles_PPSM := StrReplace(MatchMainPPSM1, "\n", Chr(10))
            if (MatchOsnovaniya1 != "") {
                NewOsnovaniyaText := StrReplace(MatchOsnovaniya1, "\n", Chr(10))
                if (!FirstUpdateRun && NewOsnovaniyaText != OsnovaniyaText) {
                    OsnovaniyaChanged := true
                }
                OsnovaniyaText := NewOsnovaniyaText
            }
            if (MatchGun1 != "")
                GunText := StrReplace(MatchGun1, "\n", Chr(10))
        }
    }

    FirstUpdateRun := false

    if (OsnovaniyaChanged) {
        GoSub, ShowOsnovaniyaAlert
    }

    if (ManualUpdateCheck) {
        ManualUpdateCheck := false
        if (ScriptChecked || ConfigUpdated) {
            StatusMsg := "У вас установлена актуальная версия скрипта (v" . ScriptVersion . ")."
            if (ConfigUpdated)
                StatusMsg .= Chr(10) . "База статей и оснований успешно обновлена!"
            MsgBox, 262208, Проверка обновлений, %StatusMsg%
        } else {
            MsgBox, 262192, Ошибка обновления, Не удалось подключиться к GitHub. Проверьте интернет-соединение.
        }
    }
    Return
}

;
ShowOsnovaniyaAlert:
{
    SoundBeep, 850, 150
    SoundBeep, 1100, 200

    Gui, OsnovaniyaAlert:Destroy
    Gui, OsnovaniyaAlert:+AlwaysOnTop -Caption +ToolWindow +E0x08000000
    Gui, OsnovaniyaAlert:Color, 2A2A2A
    Gui, OsnovaniyaAlert:Font, s10 Bold cYellow, Segoe UI
    Gui, OsnovaniyaAlert:Add, Text, x12 y10 w340 h22, ВНИМАНИЕ! ОБНОВЛЕНЫ ОСНОВАНИЯ:
    Gui, OsnovaniyaAlert:Font, s9 Norm cWhite, Segoe UI
    Gui, OsnovaniyaAlert:Add, Text, x12 y35 w340 h65, %OsnovaniyaText%

    WinSet, Transparent, 230, OsnovaniyaAlert
    Gui, OsnovaniyaAlert:Show, x15 y15 w364 h110 NoActivate, Уведомление об основаниях

    SetTimer, HideOsnovaniyaAlert, -7000
    Return
}

HideOsnovaniyaAlert:
{
    Gui, OsnovaniyaAlert:Destroy
    Return
}

;
ShowDepartmentSelection:
{
    Gui, Dept:New
    Gui, Dept:+AlwaysOnTop +Owner +E0x08000000
    Gui, Dept:Color, 2A2A2A
    Gui, Dept:Font, s12 Bold cWhite, Segoe UI

    Gui, Dept:Add, Text, x10 y10 w280 h30 center, ВЫБЕРИТЕ ПОДРАЗДЕЛЕНИЕ

    Gui, Dept:Add, Button, x10 y50 w130 h50 gSelectGAI, ГАИ
    Gui, Dept:Add, Button, x150 y50 w130 h50 gSelectPPSM, ППСМ

    Gui, Dept:Show, w290 h120 NoActivate, Выбор подразделения
    Return
}

SelectGAI:
{
    SelectedDepartment := "ГАИ"
    Gui, Dept:Destroy
    Gosub, UpdateDepartmentDisplay
    Return
}

SelectPPSM:
{
    SelectedDepartment := "ППСМ"
    Gui, Dept:Destroy
    Gosub, UpdateDepartmentDisplay
    Return
}

UpdateDepartmentDisplay:
{
    Gui, DeptInfo:New
    Gui, DeptInfo:+AlwaysOnTop +Owner +E0x08000000
    Gui, DeptInfo:Color, 2A2A2A
    Gui, DeptInfo:Font, s10 Bold cLime, Segoe UI
    Gui, DeptInfo:Add, Text, x10 y10 w250 h30 center, ВЫБРАНО: %SelectedDepartment%
    Gui, DeptInfo:Add, Text, x10 y40 w250 h20 center cYellow, Нажмите F9 для законки
    Gui, DeptInfo:Show, xCenter yCenter w270 h80 NoActivate, Информация
    SetTimer, DestroyDeptInfo, -3000
    Return
}

DestroyDeptInfo:
{
    Gui, DeptInfo:Destroy
    Return
}

;
!q::
{
    Gui, 2:Destroy
    Gui, 2:+LastFound +AlwaysOnTop -Caption +ToolWindow +E0x20
    Gui, 2:Color, EEAA99
    Gui, 2:Font, s11 Bold, Segoe UI

    NL := Chr(10)
    OsdText := "БИНДЫ (v" . ScriptVersion . ")" . NL . "----------------------------------"
    for idx, bind in BindsList {
        if (bind.key != "") {
            PrettyKey := FormatHotkeyDisplay(bind.key)
            OsdText .= NL . PrettyKey . " - " . bind.name
        }
    }
    OsdText .= NL . "F9 - Законка"

    Gui, 2:Add, Text, cYellow, %OsdText%

    WinSet, TransColor, EEAA99
    Gui, 2:Show, x10 y420 NoActivate

    SetTimer, HideOSD, -10000
    Return
}

HideOSD:
{
    Gui, 2:Destroy
    Return
}

;
F9::
{
    Gui, 1:Destroy
    CleanUpBrushes()
    LastHoveredHwnd := 0

    Gui, 1:+AlwaysOnTop +E0x08000000
    Gui, 1:Color, 2A2A2A
    Gui, 1:Font, s9 Bold cWhite, Segoe UI

    MainButtonText := "Основные статьи" . Chr(10) . "КоАП/УК " . SelectedDepartment

    AddSolidButton(1, 10, 10, 145, 50, "КоАП РБ", "ShowKoap", 0x383838, 0x4D4D4D, false)
    AddSolidButton(1, 165, 10, 145, 50, "УК РБ", "ShowUk", 0x383838, 0x4D4D4D, false)
    AddSolidButton(1, 10, 70, 145, 50, MainButtonText, "ShowMainArticles", 0x383838, 0x4D4D4D, true)
    AddSolidButton(1, 165, 70, 145, 50, "Основания", "ShowOsnovaniya", 0x383838, 0x4D4D4D, false)
    AddSolidButton(1, 10, 130, 300, 40, "Мануал использования оружия", "ShowGun", 0x383838, 0x4D4D4D, false)
    AddSolidButton(1, 10, 178, 300, 38, "Оформление протокола", "OpenProtocolHelper", 0x2C455C, 0x3B5D7A, false)
    AddSolidButton(1, 10, 224, 145, 38, "Настройки профиля", "OpenProfileSettings", 0x4A3B2C, 0x634F3B, false)
    AddSolidButton(1, 165, 224, 145, 38, "Настройка отыгровок", "OpenBinderSettings", 0x3B3A54, 0x4F4E70, false)
    AddSolidButton(1, 10, 270, 300, 35, "Обновить базу/код", "ManualCheckUpdate", 0x2B4C3F, 0x396654, false)
    AddSolidButton(1, 10, 313, 300, 35, "СМЕНИТЬ ПОДРАЗДЕЛЕНИЕ", "ChangeDepartment", 0x554133, 0x695547, false)
    AddSolidButton(1, 10, 356, 300, 35, "ЗАКРЫТЬ", "CloseAllGUIs", 0x2A2A5A, 0x38387A, false)

    Gui, 1:Show, w320 h401 NoActivate, Законка - %SelectedDepartment% (v%ScriptVersion%)
    Return
}

;
OpenProtocolHelper:
{
    IniRead, LastProtoNum, %UserSettingsFile%, Protocol, LastNum, 0
    if LastProtoNum is integer
        NextProtoNum := LastProtoNum + 1
    else
        NextProtoNum := 1

    FormatTime, CurDateTime, , dd.MM.yyyy HH:mm
    Months := ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
    CurMonthWord := Months[A_MM + 0]
    CurDay := A_DD
    CurYear := A_YYYY

    Gui, ProtoGui:New, +AlwaysOnTop
    Gui, ProtoGui:Color, 2A2A2A, 383838
    Gui, ProtoGui:Font, s9 Bold cWhite, Segoe UI

    Gui, ProtoGui:Add, Text, x15 y12 w410 h20 cYellow, Оформление протокола об административном правонарушении:
    Gui, ProtoGui:Add, Text, x15 y38 w90 h18 cWhite, № протокола:
    Gui, ProtoGui:Add, Edit, x15 y56 w90 h24 cWhite vProtoNum, %NextProtoNum%
    Gui, ProtoGui:Add, Text, x115 y38 w60 h18 cWhite, Число:
    Gui, ProtoGui:Add, Edit, x115 y56 w60 h24 cWhite vProtoDay, %CurDay%
    Gui, ProtoGui:Add, Text, x185 y38 w130 h18 cWhite, Месяц:
    Gui, ProtoGui:Add, Edit, x185 y56 w130 h24 cWhite vProtoMonth, %CurMonthWord%
    Gui, ProtoGui:Add, Text, x325 y38 w100 h18 cWhite, Год:
    Gui, ProtoGui:Add, Edit, x325 y56 w100 h24 cWhite vProtoYear, %CurYear%

    Gui, ProtoGui:Add, Text, x15 y88 w410 h18 cWhite, Фамилия Имя Отчество нарушителя:
    Gui, ProtoGui:Add, Edit, x15 y106 w410 h24 cWhite vProtoFIO

    Gui, ProtoGui:Add, Text, x15 y138 w230 h18 cWhite, Дата и место рождения:
    Gui, ProtoGui:Add, Edit, x15 y156 w230 h24 cWhite vProtoBirth
    Gui, ProtoGui:Add, Text, x255 y138 w170 h18 cWhite, Русским языком:
    Gui, ProtoGui:Add, DropDownList, x255 y156 w170 vProtoLang Choose1, владеет|не владеет

    Gui, ProtoGui:Add, Text, x15 y188 w250 h18 cWhite, Место жительства:
    Gui, ProtoGui:Add, Edit, x15 y206 w250 h24 cWhite vProtoAddress
    Gui, ProtoGui:Add, Text, x275 y188 w150 h18 cWhite, Гражданство:
    Gui, ProtoGui:Add, Edit, x275 y206 w150 h24 cWhite vProtoCitizen, Республика Беларусь

    Gui, ProtoGui:Add, Text, x15 y238 w410 h18 cWhite, Документ, удостоверяющий личность (серия, номер, кем выдан):
    Gui, ProtoGui:Add, Edit, x15 y256 w410 h24 cWhite vProtoDoc

    Gui, ProtoGui:Add, Text, x15 y288 w410 h18 cWhite, Место работы или учебы:
    Gui, ProtoGui:Add, Edit, x15 y306 w410 h24 cWhite vProtoWork

    Gui, ProtoGui:Add, Text, x15 y338 w160 h18 cWhite, Дата и время нарушения:
    Gui, ProtoGui:Add, Edit, x15 y356 w160 h24 cWhite vProtoDateTime, %CurDateTime%
    Gui, ProtoGui:Add, Text, x185 y338 w240 h18 cWhite, Место совершения нарушения:
    Gui, ProtoGui:Add, Edit, x185 y356 w240 h24 cWhite vProtoPlace

    Gui, ProtoGui:Add, Text, x15 y388 w410 h18 cWhite, Фабула административного правонарушения (подробно):
    Gui, ProtoGui:Font, s9 Norm cWhite, Segoe UI
    Gui, ProtoGui:Add, Edit, x15 y406 w410 h54 cWhite +VScroll WantReturn vProtoFabula
    Gui, ProtoGui:Font, s9 Bold cWhite, Segoe UI

    Gui, ProtoGui:Add, Text, x15 y468 w90 h18 cWhite, Часть КоАП:
    Gui, ProtoGui:Add, Edit, x15 y486 w90 h24 cWhite vProtoPart
    Gui, ProtoGui:Add, Text, x115 y468 w110 h18 cWhite, Статья КоАП:
    Gui, ProtoGui:Add, Edit, x115 y486 w110 h24 cWhite vProtoArticle
    Gui, ProtoGui:Add, Text, x235 y468 w190 h18 cWhite, Свидетели (при наличии):
    Gui, ProtoGui:Add, Edit, x235 y486 w190 h24 cWhite vProtoWitnesses, отсутствуют

    Gui, ProtoGui:Add, Text, x15 y518 w200 h18 cWhite, (( Никнейм в Roblox )):
    Gui, ProtoGui:Add, Edit, x15 y536 w200 h24 cWhite vProtoRoblox
    Gui, ProtoGui:Add, Text, x225 y518 w200 h18 cWhite, (( Никнейм в Discord )):
    Gui, ProtoGui:Add, Edit, x225 y536 w200 h24 cWhite vProtoDiscord

    Gui, ProtoGui:Add, Button, x15 y572 w200 h34 gCopyProtocolText, КОПИРОВАТЬ РАПОРТ
    Gui, ProtoGui:Add, Button, x225 y572 w200 h34 gSaveProtocolFile, Сохранить в файл
    Gui, ProtoGui:Add, Button, x15 y614 w410 h28 gProtoGuiGuiClose, Закрыть

    Gui, ProtoGui:Show, w440 h654 NoActivate, Помощник оформления протокола
    Return
}

BuildProtocolReportSub:
{
    Gui, ProtoGui:Submit, NoHide
    if (Trim(ProtoNum) != "")
        IniWrite, %ProtoNum%, %UserSettingsFile%, Protocol, LastNum

    NL := Chr(10)
    PartStr := (Trim(ProtoPart) != "") ? ProtoPart : "—"
    ArtStr := (Trim(ProtoArticle) != "") ? ProtoArticle : "—"

    AuthorInfo := Doljnost
    if (!InStr(Doljnost, SelectedDepartment))
        AuthorInfo .= " " . SelectedDepartment
    AuthorInfo .= " " . Rang

    ReportText := "ПРОТОКОЛ №" . ProtoNum . NL
        . "об административном правонарушении " . NL . NL
        . "«" . ProtoDay . "» " . ProtoMonth . " " . ProtoYear . " г. " . NL . NL
        . "Я, " . AuthorInfo . " в   соответствии   со   статьей   11.24  Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях  составил  настоящий  протокол о том, что" . NL
        . "гражданин(ка)" . NL . NL . NL
        . "Фамилия Имя Отчество: " . ProtoFIO . NL
        . "Дата и место рождения: " . ProtoBirth . NL
        . "Русским языком " . ProtoLang . NL
        . "Место жительства: " . ProtoAddress . NL
        . "Гражданство: " . ProtoCitizen . NL
        . "Документ, удостоверяющий личность(серия, номер, кем выдан): " . ProtoDoc . NL
        . "Место работы или учебы: " . ProtoWork . NL . NL
        . "Дата и время совершения " . NL
        . "административного правонарушения: " . ProtoDateTime . NL . NL
        . "Место совершения" . NL
        . "административного правонарушения: " . ProtoPlace . NL . NL
        . ProtoFabula . ", совершив тем самым административное правонарушение, предусмотренное частью " . PartStr . " статьи " . ArtStr . " Кодекса Республики Беларусь об административных правонарушениях." . NL . NL
        . "Свидетели (при наличии): " . ProtoWitnesses . NL . NL
        . "Гражданину были разъяснены его права, предусмотренные статьями 4.1, 11.24, 12.1 Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях, статьей 27 Конституции Республики Беларусь." . NL . NL
        . "Подпись правонарушителя: " . NL
        . "Подпись сотрудника, составившего протокол: " . Familiya . NL . NL
        . "((никнейм нарушителя в Roblox: " . ProtoRoblox . "))" . NL
        . "((никнейм нарушителя в Discord: " . ProtoDiscord . "))"
    Return
}

CopyProtocolText:
{
    GoSub, BuildProtocolReportSub
    Clipboard := ReportText
    MsgBox, 262208, Скопировано, Заполненный протокол №%ProtoNum% скопирован в буфер обмена!, 2
    Return
}

SaveProtocolFile:
{
    GoSub, BuildProtocolReportSub
    ProtoDir := A_ScriptDir . "\Протоколы"
    if !FileExist(ProtoDir)
        FileCreateDir, %ProtoDir%

    FormatTime, FileStamp, , yyyyMMdd_HHmmss
    SafeName := RegExReplace(Trim(ProtoFIO), "[/:*?""<>|]", "")
    if (SafeName = "")
        SafeName := "Нарушитель"

    FilePath := ProtoDir . "\Протокол_" . ProtoNum . "_" . SafeName . "_" . FileStamp . ".txt"
    CRLF := Chr(13) . Chr(10)
    FileContent := StrReplace(ReportText, Chr(10), CRLF)
    FileAppend, %FileContent%, %FilePath%, UTF-8
    MsgBox, 262208, Сохранено, Протокол №%ProtoNum% сохранен в папку «Протоколы»!`n%FilePath%, 3
    Return
}

ProtoGuiGuiClose:
ProtoGuiGuiEscape:
{
    Gui, ProtoGui:Destroy
    Return
}

;
OpenProfileSettings:
{
    Gui, ProfileGui:New, +AlwaysOnTop
    Gui, ProfileGui:Color, 2A2A2A, 383838
    Gui, ProfileGui:Font, s9 Bold cWhite, Segoe UI

    Gui, ProfileGui:Add, Text, x15 y15 w270 h20 cYellow, Личные данные для отыгровок:
    Gui, ProfileGui:Add, Text, x15 y45 w270 h20 cWhite, Звание и фамилия (пр. Капитан Михайлов):
    Gui, ProfileGui:Add, Edit, x15 y65 w270 h24 cWhite vInputRang, %Rang%
    Gui, ProfileGui:Add, Text, x15 y100 w270 h20 cWhite, Должность (пр. Начальник УГАИ):
    Gui, ProfileGui:Add, Edit, x15 y120 w270 h24 cWhite vInputDoljnost, %Doljnost%
    Gui, ProfileGui:Add, Text, x15 y155 w270 h20 cWhite, Фамилия для /do (пр. Михайлов):
    Gui, ProfileGui:Add, Edit, x15 y175 w270 h24 cWhite vInputFamiliya, %Familiya%

    Gui, ProfileGui:Add, Button, x15 y215 w130 h32 gSaveProfileSettings, СОХРАНИТЬ
    Gui, ProfileGui:Add, Button, x155 y215 w130 h32 gProfileGuiGuiClose, ОТМЕНА

    Gui, ProfileGui:Show, w300 h260 NoActivate, Настройки профиля
    Return
}

SaveProfileSettings:
{
    Gui, ProfileGui:Submit
    if (Trim(InputRang) != "")
        Rang := Trim(InputRang)
    if (Trim(InputDoljnost) != "")
        Doljnost := Trim(InputDoljnost)
    if (Trim(InputFamiliya) != "")
        Familiya := Trim(InputFamiliya)

    IniWrite, %Rang%, %UserSettingsFile%, Profile, Rang
    IniWrite, %Doljnost%, %UserSettingsFile%, Profile, Doljnost
    IniWrite, %Familiya%, %UserSettingsFile%, Profile, Familiya
    Gui, ProfileGui:Destroy

    NL := Chr(10)
    MsgText := "Данные обновлены!" . NL . NL . "Звание: " . Rang . NL . "Должность: " . Doljnost . NL . "Фамилия: " . Familiya
    MsgBox, 262208, Профиль сохранен, %MsgText%, 3
    Return
}

ProfileGuiGuiClose:
ProfileGuiGuiEscape:
{
    Gui, ProfileGui:Destroy
    Return
}

;
OpenBinderSettings:
{
    SelectedBindIndex := 0
    Gui, BinderGui:New, +AlwaysOnTop
    Gui, BinderGui:Color, 2A2A2A, 383838
    Gui, BinderGui:Font, s9 Bold cWhite, Segoe UI

    ;
    Gui, BinderGui:Add, Text, x15 y12 w210 h20 cYellow, Список ваших отыгровок:
    Gui, BinderGui:Add, ListBox, x15 y35 w210 h285 cWhite vBinderListBox gOnSelectBind AltSubmit
    Gui, BinderGui:Add, Button, x15 y328 w100 h30 gAddNewBindBtn, + Добавить
    Gui, BinderGui:Add, Button, x125 y328 w100 h30 gDeleteBindBtn, Удалить
    Gui, BinderGui:Add, Button, x15 y366 w210 h28 gResetDefaultBindsBtn, Сбросить на стандартные

    ;
    Gui, BinderGui:Add, Text, x240 y12 w340 h20 cYellow, Редактирование выбранной отыгровки:
    Gui, BinderGui:Add, Text, x240 y38 w340 h18 cWhite, Название (для подсказки Alt+Q):
    Gui, BinderGui:Add, Edit, x240 y58 w340 h24 cWhite vBindNameEdit
    Gui, BinderGui:Add, Text, x240 y92 w340 h18 cWhite, Клавиша активации (нажмите нужную клавишу):
    Gui, BinderGui:Add, Hotkey, x240 y112 w180 h24 vBindHotkeyCtrl
    Gui, BinderGui:Add, Button, x430 y112 w150 h24 gClearBindHotkeyBtn, Очистить клавишу
    Gui, BinderGui:Add, Text, x240 y146 w340 h18 cWhite, Текст отыгровки (каждая строчка отправится в чат):

    Gui, BinderGui:Font, s9 Norm cWhite, Segoe UI
    Gui, BinderGui:Add, Edit, x240 y166 w340 h154 cWhite +VScroll WantReturn vBindTextEdit

    Gui, BinderGui:Font, s8 Norm cSilver, Segoe UI
    HintStr := "Переменные: {Rang}, {Doljnost}, {Familiya}" . Chr(10) . "Пауза перед Enter: напишите в начале строки (по ум. 200 мс)"
    Gui, BinderGui:Add, Text, x240 y324 w340 h30, %HintStr%

    Gui, BinderGui:Font, s9 Bold cWhite, Segoe UI
    Gui, BinderGui:Add, Button, x240 y360 w165 h34 gSaveCurrentBindBtn, СОХРАНИТЬ ИЗМЕНЕНИЯ
    Gui, BinderGui:Add, Button, x415 y360 w165 h34 gBinderGuiGuiClose, ЗАКРЫТЬ

    RefreshBinderListBox()
    if (BindsList.Length() > 0) {
        GuiControl, BinderGui:Choose, BinderListBox, 1
        Gosub, OnSelectBind
    }

    Gui, BinderGui:Show, w595 h408 NoActivate, Конструктор отыгровок
    Return
}

RefreshBinderListBox() {
    Global BindsList
    ListStr := ""
    for idx, bind in BindsList {
        KeyLabel := (bind.key != "") ? "[" . FormatHotkeyDisplay(bind.key) . "] " : "[Нет] "
        ListStr .= (idx > 1 ? "|" : "") . KeyLabel . bind.name
    }
    GuiControl, BinderGui:, BinderListBox, |%ListStr%
}

OnSelectBind:
{
    Gui, BinderGui:Submit, NoHide
    if (BinderListBox = "" || BinderListBox < 1 || BinderListBox > BindsList.Length())
        Return
    SelectedBindIndex := BinderListBox
    bind := BindsList[SelectedBindIndex]
    GuiControl, BinderGui:, BindNameEdit, % bind.name
    GuiControl, BinderGui:, BindHotkeyCtrl, % bind.key
    GuiControl, BinderGui:, BindTextEdit, % bind.text
    Return
}

AddNewBindBtn:
{
    NewText := "me достал удостоверение из кармана" . Chr(10) . "do Удостоверение в руке."
    NewBind := {name: "Новая отыгровка", key: "", text: NewText}
    BindsList.Push(NewBind)
    SaveAllBindsToIni()
    RefreshBinderListBox()
    NewIdx := BindsList.Length()
    GuiControl, BinderGui:Choose, BinderListBox, %NewIdx%
    Gosub, OnSelectBind
    Return
}

DeleteBindBtn:
{
    if (SelectedBindIndex < 1 || SelectedBindIndex > BindsList.Length())
        Return
    DelName := BindsList[SelectedBindIndex].name
    MsgBox, 262180, Удаление, Удалить отыгровку «%DelName%»?
    IfMsgBox, No
        Return

    UnregisterAllBinds()
    BindsList.RemoveAt(SelectedBindIndex)
    SaveAllBindsToIni()
    LoadAndRegisterBinds()
    RefreshBinderListBox()

    if (BindsList.Length() > 0) {
        GuiControl, BinderGui:Choose, BinderListBox, 1
        Gosub, OnSelectBind
    } else {
        SelectedBindIndex := 0
        GuiControl, BinderGui:, BindNameEdit,
        GuiControl, BinderGui:, BindHotkeyCtrl,
        GuiControl, BinderGui:, BindTextEdit,
    }
    Return
}

ClearBindHotkeyBtn:
{
    GuiControl, BinderGui:, BindHotkeyCtrl,
    Return
}

SaveCurrentBindBtn:
{
    if (SelectedBindIndex < 1 || SelectedBindIndex > BindsList.Length()) {
        MsgBox, 262192, Внимание, Сначала выберите отыгровку из списка слева или создайте новую!
        Return
    }
    Gui, BinderGui:Submit, NoHide
    if (Trim(BindNameEdit) = "")
        BindNameEdit := "Отыгровка #" . SelectedBindIndex

    if (BindHotkeyCtrl = "F9" || BindHotkeyCtrl = "!q") {
        MsgBox, 262192, Занятая клавиша, Клавиши F9 и Alt+Q зарезервированы системой меню! Выберите другую клавишу.
        Return
    }

    if (BindHotkeyCtrl != "") {
        for idx, b in BindsList {
            if (idx != SelectedBindIndex && b.key = BindHotkeyCtrl) {
                ConflictName := b.name
                MsgBox, 262192, Конфликт клавиш, Эта клавиша уже назначена на отыгровку «%ConflictName%»! Сначала очистите её там.
                Return
            }
        }
    }

    UnregisterAllBinds()
    BindsList[SelectedBindIndex].name := BindNameEdit
    BindsList[SelectedBindIndex].key := BindHotkeyCtrl
    BindsList[SelectedBindIndex].text := BindTextEdit
    SaveAllBindsToIni()
    LoadAndRegisterBinds()
    SavedIdx := SelectedBindIndex
    RefreshBinderListBox()
    GuiControl, BinderGui:Choose, BinderListBox, %SavedIdx%
    MsgBox, 262208, Сохранено, Отыгровка успешно сохранена и активирована!, 2
    Return
}

ResetDefaultBindsBtn:
{
    MsgBox, 262180, Сброс отыгровок, Вы уверены? Все ваши пользовательские отыгровки будут заменены на стандартные (F1-F6).
    IfMsgBox, No
        Return

    UnregisterAllBinds()
    IniDelete, %UserSettingsFile%, Binds
    InitDefaultBinds(true)
    LoadAndRegisterBinds()
    RefreshBinderListBox()
    if (BindsList.Length() > 0) {
        GuiControl, BinderGui:Choose, BinderListBox, 1
        Gosub, OnSelectBind
    }
    MsgBox, 262208, Готово, Стандартные отыгровки восстановлены!, 2
    Return
}

BinderGuiGuiClose:
BinderGuiGuiEscape:
{
    Gui, BinderGui:Destroy
    Return
}

;
InitDefaultBinds(Force := false) {
    Global UserSettingsFile
    IniRead, BindsVer, %UserSettingsFile%, Binds, Version, 0
    if (BindsVer = "2" && !Force)
        Return

    IniDelete, %UserSettingsFile%, Binds
    NL := Chr(10)
    Defaults := []
    Defaults.Push({name: "Представиться", key: "F1", text: "Здравия желаю" . NL . "{Doljnost} ГУВД по г. Минску" . NL . "{Rang}."})
    Defaults.Push({name: "Требование остановки", key: "F2", text: "[М]Спереди движущееся авто, остановитесь справа и прижмитесь к обочине."})
    Defaults.Push({name: "Разбить стекло", key: "F3", text: "me приложив силу, разбил..." . NL . "...стекло авто и, открыв дверь, вытащил гражданина"})
    Defaults.Push({name: "Подножка", key: "F4", text: "me догнав гражданина, дал тому подножку"})
    Defaults.Push({name: "Повалить", key: "F5", text: "me разбежавшись накинулся на человека..." . NL . "..., после чего заломал тому руки"})
    Defaults.Push({name: "Обыск", key: "F6", text: "me достав с пояса перчатки, надел те на руки" . NL . "me прохлопал гражданина напротив, осмотрел его карманы" . NL . "do Что нашел {Familiya} при обыске?"})

    IniWrite, 2, %UserSettingsFile%, Binds, Version
    IniWrite, % Defaults.Length(), %UserSettingsFile%, Binds, Count
    for idx, b in Defaults {
        EncodedText := StrReplace(b.text, Chr(10), "||")
        IniWrite, % b.name, %UserSettingsFile%, Binds, Name_%idx%
        IniWrite, % b.key, %UserSettingsFile%, Binds, Key_%idx%
        IniWrite, %EncodedText%, %UserSettingsFile%, Binds, Text_%idx%
    }
}

SaveAllBindsToIni() {
    Global BindsList, UserSettingsFile
    IniDelete, %UserSettingsFile%, Binds
    IniWrite, 2, %UserSettingsFile%, Binds, Version
    IniWrite, % BindsList.Length(), %UserSettingsFile%, Binds, Count
    for idx, b in BindsList {
        CleanText := StrReplace(b.text, Chr(13) . Chr(10), Chr(10))
        CleanText := StrReplace(CleanText, Chr(13), Chr(10))
        EncodedText := StrReplace(CleanText, Chr(10), "||")
        IniWrite, % b.name, %UserSettingsFile%, Binds, Name_%idx%
        IniWrite, % b.key, %UserSettingsFile%, Binds, Key_%idx%
        IniWrite, %EncodedText%, %UserSettingsFile%, Binds, Text_%idx%
    }
}

UnregisterAllBinds() {
    Global BindsList
    for idx, b in BindsList {
        if (b.key != "") {
            Hotkey, % b.key, Off, UseErrorLevel
        }
    }
}

LoadAndRegisterBinds() {
    Global BindsList, UserSettingsFile
    BindsList := []
    IniRead, BindsCount, %UserSettingsFile%, Binds, Count, 0
    if (BindsCount = "ERROR" || BindsCount < 1)
        Return

    Loop, %BindsCount% {
        IniRead, bName, %UserSettingsFile%, Binds, Name_%A_Index%, Отыгровка %A_Index%
        IniRead, bKey, %UserSettingsFile%, Binds, Key_%A_Index%, %A_Space%
        IniRead, bTextRaw, %UserSettingsFile%, Binds, Text_%A_Index%, %A_Space%
        bText := StrReplace(bTextRaw, "||", Chr(10))
        BindsList.Push({name: bName, key: bKey, text: bText})
        if (bKey != "") {
            Hotkey, %bKey%, ExecuteCustomBind, On UseErrorLevel
        }
    }
}

ExecuteCustomBind:
{
    PressedKey := A_ThisHotkey
    TargetText := ""
    for idx, b in BindsList {
        if (b.key = PressedKey) {
            TargetText := b.text
            break
        }
    }
    if (TargetText = "")
        Return

    TargetText := StrReplace(TargetText, "{Rang}", Rang)
    TargetText := StrReplace(TargetText, "{Doljnost}", Doljnost)
    TargetText := StrReplace(TargetText, "{Familiya}", Familiya)

    NL := Chr(10)
    CR := Chr(13)
    Loop, Parse, TargetText, %NL%, %CR%
    {
        Line := A_LoopField
        if (Line = "")
            continue

        Delay := 200
        if RegExMatch(Line, "^(\d+)(.*)$", MatchDelay) {
            Delay := MatchDelay1
            Line := MatchDelay2
        }

        Send, .
        Sleep, 200
        SendRaw, %Line%
        Sleep, %Delay%
        Send, {Enter}
        Sleep, 200
    }
    Return
}

FormatHotkeyDisplay(hk) {
    res := hk
    res := StrReplace(res, "^", "Ctrl+")
    res := StrReplace(res, "!", "Alt+")
    res := StrReplace(res, "+", "Shift+")
    res := StrReplace(res, "#", "Win+")
    Return res
}

; --- ФУНКЦИИ ОТРИСОВКИ КНОПОК ---
AddSolidButton(GuiName, X, Y, W, H, Text, Label, BgBGR, HoverBGR, IsMultiLine := false) {
    Global BtnMap
    bgBrush := DllCall("CreateSolidBrush", "UInt", BgBGR, "Ptr")
    hoverBrush := DllCall("CreateSolidBrush", "UInt", HoverBGR, "Ptr")

    if (IsMultiLine) {
        Gui, %GuiName%:Add, Text, x%X% y%Y% w%W% h9 g%Label% hwndPadHwnd
        TextY := Y + 9
        TextH := H - 9
        Gui, %GuiName%:Add, Text, x%X% y%TextY% w%W% h%TextH% Center cWhite g%Label% hwndBtnHwnd, %Text%
        btnObj := {bg: BgBGR, hover: HoverBGR, bgBrush: bgBrush, hoverBrush: hoverBrush, hovered: false, pair: PadHwnd}
        padObj := {bg: BgBGR, hover: HoverBGR, bgBrush: bgBrush, hoverBrush: hoverBrush, hovered: false, pair: BtnHwnd}
        BtnMap[BtnHwnd] := btnObj
        BtnMap[PadHwnd] := padObj
    } else {
        Gui, %GuiName%:Add, Text, x%X% y%Y% w%W% h%H% +0x200 Center cWhite g%Label% hwndBtnHwnd, %Text%
        BtnMap[BtnHwnd] := {bg: BgBGR, hover: HoverBGR, bgBrush: bgBrush, hoverBrush: hoverBrush, hovered: false, pair: 0}
    }
}

OnCtlColorStatic(wParam, lParam) {
    Global BtnMap
    if (BtnMap.HasKey(lParam)) {
        btn := BtnMap[lParam]
        DllCall("SetTextColor", "Ptr", wParam, "UInt", 0xFFFFFF)
        DllCall("SetBkMode", "Ptr", wParam, "Int", 1)
        Return btn.hovered ? btn.hoverBrush : btn.bgBrush
    }
}

OnMouseMove(wParam, lParam, msg, hwnd) {
    Global BtnMap, LastHoveredHwnd
    if (hwnd = LastHoveredHwnd)
        Return

    if (LastHoveredHwnd && BtnMap.HasKey(LastHoveredHwnd)) {
        prev := BtnMap[LastHoveredHwnd]
        if (prev.pair != hwnd) {
            SetButtonHover(LastHoveredHwnd, false)
        }
    }

    if (BtnMap.HasKey(hwnd)) {
        SetButtonHover(hwnd, true)
        LastHoveredHwnd := hwnd
        SetTimer, CheckMouseLeave, 50
    } else {
        LastHoveredHwnd := 0
    }
}

SetButtonHover(hwnd, state) {
    Global BtnMap
    btn := BtnMap[hwnd]
    if (btn.hovered = state)
        Return
    btn.hovered := state
    DllCall("InvalidateRect", "Ptr", hwnd, "Ptr", 0, "Int", 1)
    if (btn.pair) {
        BtnMap[btn.pair].hovered := state
        DllCall("InvalidateRect", "Ptr", btn.pair, "Ptr", 0, "Int", 1)
    }
}

CheckMouseLeave() {
    Global BtnMap, LastHoveredHwnd
    MouseGetPos,,, winHwnd, ctrlHwnd, 2
    if (!BtnMap.HasKey(ctrlHwnd)) {
        if (LastHoveredHwnd && BtnMap.HasKey(LastHoveredHwnd)) {
            SetButtonHover(LastHoveredHwnd, false)
        }
        LastHoveredHwnd := 0
        SetTimer, CheckMouseLeave, Off
    }
}

CleanUpBrushes() {
    Global BtnMap
    for hwnd, btn in BtnMap {
        if (btn.bgBrush)
            DllCall("DeleteObject", "Ptr", btn.bgBrush)
        if (btn.hoverBrush)
            DllCall("DeleteObject", "Ptr", btn.hoverBrush)
    }
    BtnMap := {}
}

;
ShowKoap:
{
    OpenSearchWindow("КоАП РБ", KoapText)
    Return
}

ShowUk:
{
    OpenSearchWindow("УК РБ", UkText)
    Return
}

ShowMainArticles:
{
    if (SelectedDepartment = "ГАИ") {
        OpenSearchWindow("Основные статьи КоАП/УК ГАИ", MainArticles_GAI)
    } else if (SelectedDepartment = "ППСМ") {
        OpenSearchWindow("Основные статьи КоАП/УК ППСМ", MainArticles_PPSM)
    }
    Return
}

ShowOsnovaniya:
{
    OpenSearchWindow("Основания", OsnovaniyaText)
    Return
}

OpenSearchWindow(Title, SourceText) {
    Global CurrentSearchSource, SearchQuery, SearchOutput
    CurrentSearchSource := SourceText
    Gui, SearchGui:New, +AlwaysOnTop +Resize
    Gui, SearchGui:Color, 2A2A2A, 383838
    Gui, SearchGui:Font, s10 cWhite, Segoe UI

    Gui, SearchGui:Add, Text, x10 y14 cWhite, Поиск:
    Gui, SearchGui:Add, Edit, x65 y10 w525 h25 cWhite vSearchQuery gFilterSearchText
    Gui, SearchGui:Add, Edit, x10 y45 w580 h445 cWhite vSearchOutput ReadOnly +VScroll -WantReturn, %SourceText%

    Gui, SearchGui:Show, w600 h500 NoActivate, %Title%
}

FilterSearchText:
{
    Gui, SearchGui:Submit, NoHide
    if (SearchQuery = "") {
        GuiControl, SearchGui:, SearchOutput, %CurrentSearchSource%
        Return
    }

    FilteredResult := ""
    SearchQueryLower := Format("{:L}", SearchQuery)
    NL := Chr(10)
    CR := Chr(13)

    Loop, Parse, CurrentSearchSource, %NL%, %CR%
    {
        LineLower := Format("{:L}", A_LoopField)
        if InStr(LineLower, SearchQueryLower) {
            FilteredResult .= A_LoopField . CR . NL
        }
    }

    if (FilteredResult = "")
        FilteredResult := "По запросу «" . SearchQuery . "» ничего не найдено."

    GuiControl, SearchGui:, SearchOutput, %FilteredResult%
    Return
}

SearchGuiGuiClose:
SearchGuiGuiEscape:
{
    Gui, SearchGui:Destroy
    Return
}

;
ShowGun:
{
    MsgBox, 262208, Мануал использования оружия, %GunText%
    Return
}

ChangeDepartment:
{
    Gui, 1:Destroy
    Gosub, ShowDepartmentSelection
    Return
}

; --- ЗАКРЫТИЕ ---
CloseAllGUIs:
{
    Loop, 99
    {
        Gui, %A_Index%:Destroy
    }
    Gui, SearchGui:Destroy
    Gui, ProfileGui:Destroy
    Gui, BinderGui:Destroy
    Gui, ProtoGui:Destroy
    Gui, OsnovaniyaAlert:Destroy
    CleanUpBrushes()
    Return
}

GuiEscape:
GuiClose:
Gui, 1:Destroy
CleanUpBrushes()
Return
