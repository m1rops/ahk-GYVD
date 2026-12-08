#SingleInstance Force
#NoEnv
SetWorkingDir %A_ScriptDir%
SetBatchLines -1

Global ScriptVersion := "1.1", SelectedDepartment := "ГАИ", CurrentSearchSource := "", BtnMap := {}, LastHoveredHwnd := 0
Global ManualUpdateCheck := false, FirstUpdateRun := true, BindsList := [], SelectedBindIndex := 0
GH_Host := "https://raw." . "githubusercontent.com", GH_Path := "/m1rops/ahk-GYVD/refs/heads/main/"
Global ScriptUpdateURL := GH_Host . GH_Path . "script.ahk", UpdateURL := GH_Host . GH_Path . "config.ini"
Global ConfigFile := A_ScriptDir . "\config.ini", UserSettingsFile := A_ScriptDir . "\user_settings.ini"

if !FileExist(UserSettingsFile) {
    for k, v in {Rang: "Звание Фамилия", Doljnost: "Ваша должность", Familiya: "Фамилия"}
        IniWrite, %v%, %UserSettingsFile%, Profile, %k%
}
IniRead, Rang, %UserSettingsFile%, Profile, Rang, Звание Фамилия
IniRead, Doljnost, %UserSettingsFile%, Profile, Doljnost, Ваша должность
IniRead, Familiya, %UserSettingsFile%, Profile, Familiya, Фамилия

Global KoapText := "Информация КоАП не загружена", UkText := "Информация УК не загружена"
Global MainArticles_GAI := "Основные статьи КоАП/УК ГАИ не загружены", MainArticles_PPSM := "Основные статьи КоАП/УК ППСМ не загружены"
Global OsnovaniyaText := "Основания не загружены"
Global GunText := "Оффлайн информация:`nСотрудник органов внутренних дел имеет право на применение оружия, то есть на производство выстрела (выстрелов) из него, в отношении лица:`n1. Совершающего нападение на сотрудника органов внутренних дел и (или) иного гражданина, когда их жизнь или здоровье подвергаются опасности;`n2. Совершающего нападение в составе группы или нападение, сопряженное с применением оружия либо взрывов, поджогов и иных общеопасных способов, использованием транспортных средств, машин или механизмов, на жилые помещения или иные законные владения граждан, помещения, иные объекты организаций, войсковой или служебный наряд органов внутренних дел, на лиц или объекты, охраняемые органами внутренних дел;`n3. Совершающего действие, непосредственно направленное на насильственное завладение находящимися у сотрудника органов внутренних дел оружием, боеприпасами к нему, боевой и специальной техникой или специальными средствами;`n4. Совершающего захват или удержание лица в качестве заложника;`n5. Застигнутого при совершении действий, указанных в абзацах втором–пятом настоящей части, и пытающегося скрыться;`n6. Совершающего побег из-под стражи, конвоя;`n7. Не подчинившегося законному требованию сотрудника органов внутренних дел немедленно сдать (положить) оружие, взрывчатое вещество, взрывное устройство или другие предметы, применение которых может угрожать жизни или здоровью сотрудника органов внутренних дел или иных граждан."

InitDefaultBinds(), LoadAndRegisterBinds()
OnMessage(0x200, "OnMouseMove"), OnMessage(0x138, "OnCtlColorStatic")
GoSub, CheckFullUpdate
SetTimer, CheckFullUpdate, 300000
GoSub, ShowDepartmentSelection
Return

InitDarkGui(GuiName, Options := "+AlwaysOnTop", EditBg := "383838", FontSize := 9, FontWeight := "Bold") {
    Gui, %GuiName%:New, %Options%
    Gui, %GuiName%:Default
    Gui, %GuiName%:Color, 2A2A2A, %EditBg%
    Gui, %GuiName%:Font, s%FontSize% %FontWeight% cWhite, Segoe UI
}

OfficerAuthor() {
    Global Doljnost, Rang, SelectedDepartment
    Return Doljnost . (!InStr(Doljnost, SelectedDepartment) ? " " . SelectedDepartment : "") . " " . Rang
}

NextDocNum(Section) {
    Global UserSettingsFile
    IniRead, LastNum, %UserSettingsFile%, %Section%, LastNum, 0
    Return (LastNum is integer) ? LastNum + 1 : 1
}

SaveDocToTxt(FolderName, FilePrefix, SafeSeed, TextBody) {
    Dir := A_ScriptDir . "\" . FolderName
    if !FileExist(Dir)
        FileCreateDir, %Dir%
    FormatTime, Stamp, , yyyyMMdd_HHmmss
    Safe := RegExReplace(Trim(SafeSeed), "[/:*?""<>|]", "")
    Path := Dir . "\" . FilePrefix . "_" . (Safe != "" ? Safe : "Документ") . "_" . Stamp . ".txt"
    FileAppend, % StrReplace(TextBody, Chr(10), Chr(13) . Chr(10)), %Path%, UTF-8
    Return Path
}

ManualCheckUpdate:
    ManualUpdateCheck := true
    GoSub, CheckFullUpdate
    Return

CheckFullUpdate:
    ScriptChecked := false, ConfigUpdated := false, OsnovaniyaChanged := false
    if (!A_IsCompiled) {
        TempScript := A_Temp . "\gyvd_update_temp.ahk"
        UrlDownloadToFile, %ScriptUpdateURL%, %TempScript%
        if (!ErrorLevel && FileExist(TempScript)) {
            FileEncoding, UTF-8
            FileRead, RemoteCode, %TempScript%
            if RegExMatch(RemoteCode, "i)Global\s+ScriptVersion\s*:=\s*""([^""]+)""", MatchVer) {
                ScriptChecked := true
                if (MatchVer1 != "" && MatchVer1 != ScriptVersion) {
                    FileDelete, %A_ScriptFullPath%
                    FileAppend, %RemoteCode%, %A_ScriptFullPath%, UTF-8
                    FileDelete, %TempScript%
                    MsgBox, 262208, Автообновление, Скрипт успешно обновлен до версии %MatchVer1%!`nСейчас произойдет перезапуск., 3
                    Reload
                    ExitApp
                }
            }
            FileDelete, %TempScript%
        }
    }
    UrlDownloadToFile, %UpdateURL%, %ConfigFile%
    if (!ErrorLevel && FileExist(ConfigFile)) {
        FileEncoding, UTF-8
        FileRead, IniContent, %ConfigFile%
        if (IniContent != "" && !InStr(IniContent, "404: Not Found")) {
            ConfigUpdated := true
            IniMap := {Koap: "KoapText", Uk: "UkText", MainArticlesGAI: "MainArticles_GAI", MainArticlesPPSM: "MainArticles_PPSM", Osnovaniya: "OsnovaniyaText", Gun: "GunText"}
            for iniKey, varName in IniMap {
                if RegExMatch(IniContent, "i)" . iniKey . "\s*=\s*([^\r\n]*)", m) && (m1 != "") {
                    val := StrReplace(m1, "\n", Chr(10))
                    if (iniKey = "Osnovaniya" && !FirstUpdateRun && val != %varName%)
                        OsnovaniyaChanged := true
                    %varName% := val
                }
            }
        }
    }
    FirstUpdateRun := false
    if (OsnovaniyaChanged)
        GoSub, ShowOsnovaniyaAlert
    if (ManualUpdateCheck) {
        ManualUpdateCheck := false
        if (ScriptChecked || ConfigUpdated) {
            StatusMsg := "У вас установлена актуальная версия скрипта (v" . ScriptVersion . ")." . (ConfigUpdated ? Chr(10) . "База статей и оснований успешно обновлена!" : "")
            MsgBox, 262208, Проверка обновлений, %StatusMsg%
        } else {
            MsgBox, 262192, Ошибка обновления, Не удалось подключиться к GitHub. Проверьте интернет-соединение.
        }
    }
    Return

ShowOsnovaniyaAlert:
    SoundBeep, 850, 150
    SoundBeep, 1100, 200
    InitDarkGui("OsnovaniyaAlert", "+AlwaysOnTop -Caption +ToolWindow +E0x08000000", "2A2A2A", 10, "Bold")
    Gui, Add, Text, x12 y10 w340 h22 cYellow, ВНИМАНИЕ! ОБНОВЛЕНЫ ОСНОВАНИЯ:
    Gui, Font, s9 Norm cWhite, Segoe UI
    Gui, Add, Text, x12 y35 w340 h65, %OsnovaniyaText%
    WinSet, Transparent, 230, OsnovaniyaAlert
    Gui, Show, x15 y15 w364 h110 NoActivate, Уведомление об основаниях
    SetTimer, HideOsnovaniyaAlert, -7000
    Return

HideOsnovaniyaAlert:
    Gui, OsnovaniyaAlert:Destroy
    Return

ShowDepartmentSelection:
    InitDarkGui("Dept", "+AlwaysOnTop +Owner +E0x08000000", "2A2A2A", 12, "Bold")
    Gui, Add, Text, x10 y10 w280 h30 center, ВЫБЕРИТЕ ПОДРАЗДЕЛЕНИЕ
    Gui, Add, Button, x10 y50 w130 h50 gSelectGAI, ГАИ
    Gui, Add, Button, x150 y50 w130 h50 gSelectPPSM, ППСМ
    Gui, Show, w290 h120 NoActivate, Выбор подразделения
    Return

SelectGAI:
SelectPPSM:
    SelectedDepartment := (A_ThisLabel = "SelectGAI") ? "ГАИ" : "ППСМ"
    Gui, Dept:Destroy
    GoSub, UpdateDepartmentDisplay
    Return

UpdateDepartmentDisplay:
    InitDarkGui("DeptInfo", "+AlwaysOnTop +Owner +E0x08000000", "2A2A2A", 10, "Bold")
    Gui, Add, Text, x10 y10 w250 h30 center cLime, ВЫБРАНО: %SelectedDepartment%
    Gui, Add, Text, x10 y40 w250 h20 center cYellow, Нажмите F9 для законки
    Gui, Show, xCenter yCenter w270 h80 NoActivate, Информация
    SetTimer, DestroyDeptInfo, -3000
    Return

DestroyDeptInfo:
    Gui, DeptInfo:Destroy
    Return

!q::
    Gui, 2:Destroy
    Gui, 2:+LastFound +AlwaysOnTop -Caption +ToolWindow +E0x20
    Gui, 2:Color, EEAA99
    Gui, 2:Font, s11 Bold, Segoe UI
    NL := Chr(10), OsdText := "БИНДЫ (v" . ScriptVersion . ")" . NL . "----------------------------------"
    for idx, bind in BindsList
        if (bind.key != "")
            OsdText .= NL . FormatHotkeyDisplay(bind.key) . " - " . bind.name
    OsdText .= NL . "F9 - Законка"
    Gui, 2:Add, Text, cYellow, %OsdText%
    WinSet, TransColor, EEAA99
    Gui, 2:Show, x10 y420 NoActivate
    SetTimer, HideOSD, -10000
    Return

HideOSD:
    Gui, 2:Destroy
    Return

F9::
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
    AddSolidButton(1, 10, 178, 300, 38, "Оформление протокола", "OpenDocumentSelectMenu", 0x2C455C, 0x3B5D7A, false)
    AddSolidButton(1, 10, 224, 145, 38, "Настройки профиля", "OpenProfileSettings", 0x4A3B2C, 0x634F3B, false)
    AddSolidButton(1, 165, 224, 145, 38, "Настройка отыгровок", "OpenBinderSettings", 0x3B3A54, 0x4F4E70, false)
    AddSolidButton(1, 10, 270, 300, 35, "Обновить базу/код", "ManualCheckUpdate", 0x2B4C3F, 0x396654, false)
    AddSolidButton(1, 10, 313, 300, 35, "СМЕНИТЬ ПОДРАЗДЕЛЕНИЕ", "ChangeDepartment", 0x554133, 0x695547, false)
    AddSolidButton(1, 10, 356, 300, 35, "ЗАКРЫТЬ", "CloseAllGUIs", 0x2A2A5A, 0x38387A, false)
    Gui, 1:Show, w320 h401 NoActivate, Законка - %SelectedDepartment% (v%ScriptVersion%)
    Return

OpenDocumentSelectMenu:
    InitDarkGui("DocSelectGui", "+AlwaysOnTop", "2A2A2A", 10, "Bold")
    Gui, Add, Text, x15 y12 w310 h22 Center cYellow, Выберите тип документа:
    Gui, Font, s9 Bold cWhite, Segoe UI
    Gui, Add, Button, x15 y44 w150 h42 gSelectDocProtocol, Протокол
    Gui, Add, Button, x175 y44 w150 h42 gSelectDocDTP, Извещение ДТП`n(Учет ДТП)
    Gui, Add, Button, x15 y92 w310 h36 gSelectDocArrest, Протокол задержания
    Gui, Add, Button, x15 y134 w310 h26 gDocSelectGuiGuiClose, Отмена
    Gui, Show, w340 h170, Выбор документа
    Return

SelectDocProtocol:
SelectDocDTP:
SelectDocArrest:
    Gui, DocSelectGui:Destroy
    target := (A_ThisLabel = "SelectDocProtocol") ? "OpenProtocolHelper" : (A_ThisLabel = "SelectDocDTP") ? "OpenDtpHelper" : "OpenArrestHelper"
    SetTimer, %target%, -10
    Return

DocSelectGuiGuiClose:
DocSelectGuiGuiEscape:
    Gui, DocSelectGui:Destroy
    Return

OpenArrestHelper:
    NextArrestNum := NextDocNum("Arrest")
    FormatTime, CurDateOnly, , dd.MM.yyyy
    FormatTime, CurTimeOnly, , HH:mm
    InitDarkGui("ArrestGui")
    Gui, Add, Text, x15 y10 w450 h20 cYellow, Оформление протокола задержания:
    Gui, Add, Text, x15 y34 w85 h18, № протокола:
    Gui, Add, Edit, x15 y52 w85 h24 vArrNum, %NextArrestNum%
    Gui, Add, Text, x110 y34 w165 h18, Место составления:
    Gui, Add, Edit, x110 y52 w165 h24 vArrPlace
    Gui, Add, Text, x285 y34 w95 h18, Дата:
    Gui, Add, Edit, x285 y52 w95 h24 vArrDate, %CurDateOnly%
    Gui, Add, Text, x390 y34 w75 h18, Время:
    Gui, Add, Edit, x390 y52 w75 h24 vArrTime, %CurTimeOnly%
    Gui, Add, Text, x15 y82 w450 h18, Должность, звание, ФИО сотрудника:
    Gui, Add, Edit, x15 y100 w450 h24 vArrOfficer, % OfficerAuthor()
    Gui, Add, Text, x15 y130 w450 h18 cYellow, Сведения о задержанном:
    Gui, Add, Text, x15 y150 w220 h18, ФИО:
    Gui, Add, Edit, x15 y168 w220 h24 vArrFIO
    Gui, Add, Text, x245 y150 w105 h18, Дата рождения:
    Gui, Add, Edit, x245 y168 w105 h24 vArrBirthDate
    Gui, Add, Text, x360 y150 w105 h18, Место рождения:
    Gui, Add, Edit, x360 y168 w105 h24 vArrBirthPlace
    Gui, Add, Text, x15 y198 w220 h18, Место работы и должность:
    Gui, Add, Edit, x15 y216 w220 h24 vArrWork
    Gui, Add, Text, x245 y198 w220 h18, Адрес места жительства (регистрации):
    Gui, Add, Edit, x245 y216 w220 h24 vArrAddress
    Gui, Add, Text, x15 y246 w450 h18, Документ, удостоверяющий личность:
    Gui, Add, Edit, x15 y264 w450 h24 vArrDoc
    Gui, Add, Text, x15 y294 w450 h18 cYellow, Существо нарушения:
    Gui, Add, Text, x15 y314 w150 h18, Статья (закон):
    Gui, Add, Edit, x15 y332 w150 h24 vArrArticle
    Gui, Add, Text, x175 y314 w290 h18, Нарушение:
    Gui, Add, Edit, x175 y332 w290 h24 vArrViolation
    Gui, Add, Text, x15 y362 w220 h18, Фабула (что, где, когда совершил):
    Gui, Add, Text, x245 y362 w220 h18, Объяснение задержанного (если желает):
    Gui, Font, s9 Norm cWhite, Segoe UI
    Gui, Add, Edit, x15 y380 w220 h48 +VScroll WantReturn vArrFabula
    Gui, Add, Edit, x245 y380 w220 h48 +VScroll WantReturn vArrExplain
    Gui, Font, s9 Bold cWhite, Segoe UI
    Gui, Add, Text, x15 y434 w220 h18, Доказательства / изъятое:
    Gui, Add, Edit, x15 y452 w220 h24 vArrEvidence
    Gui, Add, Text, x245 y434 w220 h18, Свидетели (если нет — прочерк):
    Gui, Add, Edit, x245 y452 w220 h24 vArrWitnesses, —
    Gui, Add, Text, x15 y482 w150 h18, Discord задержанного:
    Gui, Add, Edit, x15 y500 w150 h24 vArrDiscord
    Gui, Add, Text, x175 y482 w120 h18, Срок задержания:
    Gui, Add, Edit, x175 y500 w120 h24 vArrTerm
    Gui, Add, Text, x305 y482 w160 h18, Отметка об отказе от подписи:
    Gui, Add, Edit, x305 y500 w160 h24 vArrRefusal
    Gui, Add, Button, x15 y532 w220 h32 gCopyArrestText, КОПИРОВАТЬ ПРОТОКОЛ
    Gui, Add, Button, x245 y532 w220 h32 gSaveArrestFile, Сохранить в файл
    Gui, Add, Button, x15 y570 w450 h26 gArrestGuiGuiClose, Закрыть
    Gui, Show, w480 h606, Протокол задержания
    Return

BuildArrestReportSub:
    Gui, ArrestGui:Submit, NoHide
    if (Trim(ArrNum) != "")
        IniWrite, %ArrNum%, %UserSettingsFile%, Arrest, LastNum
    NL := Chr(10), Sep := "------------------------------------------------"
    ArrestReportText := Sep . NL . "            ПРОТОКОЛ ЗАДЕРЖАНИЯ №" . ArrNum . NL . NL
        . "Место составления: " . ArrPlace . NL . "Дата составления: " . ArrDate . NL . "Время: " . ArrTime . NL
        . "Должность, звание, ФИО сотрудника: " . ArrOfficer . NL . NL . Sep . NL . "СВЕДЕНИЯ О ЗАДЕРЖАННОМ" . NL
        . "ФИО: " . ArrFIO . NL . "Дата рождения: " . ArrBirthDate . NL . "Место рождения: " . ArrBirthPlace . NL
        . "Место работы и должность: " . ArrWork . NL . "Адрес места жительства (регистрации): " . ArrAddress . NL
        . "Документ, удостоверяющий личность: " . ArrDoc . NL . NL . Sep . NL . "ПРАВА И ОБЯЗАННОСТИ" . NL
        . "Задержанному разъяснены права, предусмотренные " . NL . "ст. 4.3 ПИКоАП РБ, а также ст. 27 Конституции РБ." . NL . Sep . NL
        . "СУЩЕСТВО НАРУШЕНИЯ" . NL . "Статья (закон): " . ArrArticle . NL . "Нарушение: " . ArrViolation . NL
        . "Фабула (что, где, когда совершил): " . ArrFabula . NL . NL
        . "ОБЪЯСНЕНИЕ ЗАДЕРЖАННОГО (если задержанный желает, если нет -): " . ArrExplain . NL . Sep . NL
        . "ДОКАЗАТЕЛЬСТВА / ИЗЪЯТОЕ: " . ArrEvidence . NL . Sep . NL
        . "СВИДЕТЕЛИ (при наличии, если нет - прочерк): " . ArrWitnesses . NL . Sep . NL
        . "ДОПОЛНИТЕЛЬНАЯ ИНФОРМАЦИЯ" . NL . "Discord задержанного: " . ArrDiscord . NL . "Срок задержания: " . ArrTerm . NL . Sep . NL
        . "Подпись сотрудника: " . Familiya . NL . "Подпись задержанного: " . NL . "Отметка об отказе от подписи (если есть): " . ArrRefusal . NL . Sep
    Return

CopyArrestText:
    GoSub, BuildArrestReportSub
    Clipboard := ArrestReportText
    MsgBox, 262208, Скопировано, Протокол задержания №%ArrNum% скопирован в буфер обмена!, 2
    Return

SaveArrestFile:
    GoSub, BuildArrestReportSub
    FilePath := SaveDocToTxt("Протоколы_задержания", "Протокол_задержания_" . ArrNum, ArrFIO, ArrestReportText)
    MsgBox, 262208, Сохранено, Протокол задержания №%ArrNum% сохранен в папку «Протоколы_задержания»!`n%FilePath%, 3
    Return

ArrestGuiGuiClose:
ArrestGuiGuiEscape:
    Gui, ArrestGui:Destroy
    Return

OpenDtpHelper:
    NextDtpNum := NextDocNum("DTP")
    FormatTime, CurDateTime, , dd.MM.yyyy HH:mm
    FormatTime, CurDateOnly, , dd.MM.yyyy
    InitDarkGui("DtpGui")
    Gui, Add, Text, x15 y12 w450 h20 cYellow, Оформление карточки учёта ДТП (Извещение ДТП):
    Gui, Add, Text, x15 y38 w110 h18, Номер ДТП:
    Gui, Add, Edit, x15 y56 w110 h24 vDtpNum, %NextDtpNum%
    Gui, Add, Text, x135 y38 w140 h18, Дата и время ДТП:
    Gui, Add, Edit, x135 y56 w140 h24 vDtpDateTime, %CurDateTime%
    Gui, Add, Text, x285 y38 w180 h18, Адрес совершения ДТП:
    Gui, Add, Edit, x285 y56 w180 h24 vDtpAddress
    Gui, Add, Text, x15 y88 w450 h18 cYellow, Водитель 1:
    Gui, Add, Text, x15 y108 w180 h18, ФИО:
    Gui, Add, Edit, x15 y126 w180 h24 vDtpDrv1FIO
    Gui, Add, Text, x205 y108 w145 h18, ТС (марка/модель):
    Gui, Add, Edit, x205 y126 w145 h24 vDtpDrv1TS
    Gui, Add, Text, x360 y108 w105 h18, ГРЗ (номер):
    Gui, Add, Edit, x360 y126 w105 h24 vDtpDrv1GRZ
    Gui, Add, Text, x15 y158 w450 h18 cYellow, Водитель 2 (оставьте пустым, если 1 участник):
    Gui, Add, Text, x15 y178 w180 h18, ФИО:
    Gui, Add, Edit, x15 y196 w180 h24 vDtpDrv2FIO
    Gui, Add, Text, x205 y178 w145 h18, ТС (марка/модель):
    Gui, Add, Edit, x205 y196 w145 h24 vDtpDrv2TS
    Gui, Add, Text, x360 y178 w105 h18, ГРЗ (номер):
    Gui, Add, Edit, x360 y196 w105 h24 vDtpDrv2GRZ
    Gui, Add, Text, x15 y228 w450 h18 cYellow, Пострадавшие (если есть):
    Gui, Add, Text, x15 y248 w265 h18, ФИО пострадавшего(их):
    Gui, Add, Edit, x15 y266 w265 h24 vDtpInjuredFIO
    Gui, Add, Text, x290 y248 w175 h18, Степень тяжести:
    Gui, Add, DropDownList, x290 y266 w175 vDtpInjuryDegree Choose1, отсутствуют|лёгкая|средняя|тяжёлая|смертельный исход
    Gui, Add, Text, x15 y298 w450 h18, Обстоятельства ДТП (подробно):
    Gui, Font, s9 Norm cWhite, Segoe UI
    Gui, Add, Edit, x15 y316 w450 h64 +VScroll WantReturn vDtpCircumstances
    Gui, Font, s9 Bold cWhite, Segoe UI
    Gui, Add, Text, x15 y388 w265 h18, Виновник (ФИО):
    Gui, Add, Edit, x15 y406 w265 h24 vDtpCulpritFIO
    Gui, Add, Text, x290 y388 w175 h18, Статья КоАП/УК:
    Gui, Add, Edit, x290 y406 w175 h24 vDtpArticle
    Gui, Add, Text, x15 y438 w220 h18, Оформил (Сотрудник ГАИ):
    Gui, Add, Edit, x15 y456 w220 h24 vDtpOfficer, % OfficerAuthor()
    Gui, Add, Text, x245 y438 w90 h18, Дата:
    Gui, Add, Edit, x245 y456 w90 h24 vDtpSignDate, %CurDateOnly%
    Gui, Add, Text, x345 y438 w120 h18, Статус:
    Gui, Add, DropDownList, x345 y456 w120 vDtpStatus Choose1, Оформлено на месте|Передано в ГАИ
    Gui, Add, Button, x15 y494 w220 h34 gCopyDtpText, КОПИРОВАТЬ КАРТОЧКУ
    Gui, Add, Button, x245 y494 w220 h34 gSaveDtpFile, Сохранить в файл
    Gui, Add, Button, x15 y536 w450 h28 gDtpGuiGuiClose, Закрыть
    Gui, Show, w480 h576, Карточка учёта ДТП
    Return

BuildDtpReportSub:
    Gui, DtpGui:Submit, NoHide
    if (Trim(DtpNum) != "")
        IniWrite, %DtpNum%, %UserSettingsFile%, DTP, LastNum
    NL := Chr(10)
    Drv1FIO := (Trim(DtpDrv1FIO) != "") ? DtpDrv1FIO : "—", Drv1TS := (Trim(DtpDrv1TS) != "") ? DtpDrv1TS : "—", Drv1GRZ := (Trim(DtpDrv1GRZ) != "") ? DtpDrv1GRZ : "—"
    Drv2FIO := (Trim(DtpDrv2FIO) != "") ? DtpDrv2FIO : "отсутствует", Drv2TS := (Trim(DtpDrv2TS) != "") ? DtpDrv2TS : "—", Drv2GRZ := (Trim(DtpDrv2GRZ) != "") ? DtpDrv2GRZ : "—"
    InjFIO := (Trim(DtpInjuredFIO) != "") ? DtpInjuredFIO : "отсутствуют", InjDeg := (DtpInjuryDegree = "отсутствуют") ? "—" : DtpInjuryDegree
    CulpritStr := (Trim(DtpCulpritFIO) != "") ? DtpCulpritFIO : "устанавливается", ArtStr := (Trim(DtpArticle) != "") ? DtpArticle : "—"
    c1 := (DtpStatus = "Оформлено на месте") ? "☑" : "☐", c2 := (DtpStatus = "Передано в ГАИ") ? "☑" : "☐"
    DtpReportText := "Протокол ДТП №" . DtpNum . NL . NL . "═══════════════════════════" . NL . "       КАРТОЧКА УЧЁТА ДТП" . NL . "═══════════════════════════" . NL . NL
        . "Номер ДТП: " . DtpNum . NL . "Дата и время: " . DtpDateTime . NL . "Адрес: " . DtpAddress . NL . NL
        . "УЧАСТНИКИ:" . NL . "Водитель 1:" . NL . "- ФИО: " . Drv1FIO . " ТС: " . Drv1TS . " ГРЗ: " . Drv1GRZ . NL
        . "Водитель 2:" . NL . "- ФИО: " . Drv2FIO . " ТС: " . Drv2TS . " ГРЗ: " . Drv2GRZ . NL . NL
        . "ПОСТРАДАВШИЕ (если есть):" . NL . "- ФИО: " . InjFIO . " Степень: " . InjDeg . NL . NL
        . "ОБСТОЯТЕЛЬСТВА:" . NL . DtpCircumstances . NL . NL
        . "ВИНОВНИК:" . NL . "- ФИО: " . CulpritStr . " Статья КоАП/УК: " . ArtStr . NL . NL
        . "ОФОРМИЛ:" . NL . "Сотрудник ГАИ: " . DtpOfficer . " Дата: " . DtpSignDate . NL . NL
        . "СТАТУС:" . NL . c1 . " Оформлено на месте" . NL . c2 . " Передано в ГАИ"
    Return

CopyDtpText:
    GoSub, BuildDtpReportSub
    Clipboard := DtpReportText
    MsgBox, 262208, Скопировано, Карточка учёта ДТП №%DtpNum% скопирована в буфер обмена!, 2
    Return

SaveDtpFile:
    GoSub, BuildDtpReportSub
    FilePath := SaveDocToTxt("Учет_ДТП", "Протокол_ДТП_" . DtpNum, DtpCulpritFIO, DtpReportText)
    MsgBox, 262208, Сохранено, Карточка учёта ДТП №%DtpNum% сохранена в папку «Учет_ДТП»!`n%FilePath%, 3
    Return

DtpGuiGuiClose:
DtpGuiGuiEscape:
    Gui, DtpGui:Destroy
    Return

OpenProtocolHelper:
    NextProtoNum := NextDocNum("Protocol")
    FormatTime, CurDateTime, , dd.MM.yyyy HH:mm
    Months := ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
    CurMonthWord := Months[A_MM + 0], CurDay := A_DD, CurYear := A_YYYY
    InitDarkGui("ProtoGui")
    Gui, Add, Text, x15 y12 w410 h20 cYellow, Оформление протокола об административном правонарушении:
    Gui, Add, Text, x15 y38 w90 h18, № протокола:
    Gui, Add, Edit, x15 y56 w90 h24 vProtoNum, %NextProtoNum%
    Gui, Add, Text, x115 y38 w60 h18, Число:
    Gui, Add, Edit, x115 y56 w60 h24 vProtoDay, %CurDay%
    Gui, Add, Text, x185 y38 w130 h18, Месяц:
    Gui, Add, Edit, x185 y56 w130 h24 vProtoMonth, %CurMonthWord%
    Gui, Add, Text, x325 y38 w100 h18, Год:
    Gui, Add, Edit, x325 y56 w100 h24 vProtoYear, %CurYear%
    Gui, Add, Text, x15 y88 w410 h18, Фамилия Имя Отчество нарушителя:
    Gui, Add, Edit, x15 y106 w410 h24 vProtoFIO
    Gui, Add, Text, x15 y138 w230 h18, Дата и место рождения:
    Gui, Add, Edit, x15 y156 w230 h24 vProtoBirth
    Gui, Add, Text, x255 y138 w170 h18, Русским языком:
    Gui, Add, DropDownList, x255 y156 w170 vProtoLang Choose1, владеет|не владеет
    Gui, Add, Text, x15 y188 w250 h18, Место жительства:
    Gui, Add, Edit, x15 y206 w250 h24 vProtoAddress
    Gui, Add, Text, x275 y188 w150 h18, Гражданство:
    Gui, Add, Edit, x275 y206 w150 h24 vProtoCitizen, Республика Беларусь
    Gui, Add, Text, x15 y238 w410 h18, Документ, удостоверяющий личность (серия, номер, кем выдан):
    Gui, Add, Edit, x15 y256 w410 h24 vProtoDoc
    Gui, Add, Text, x15 y288 w410 h18, Место работы или учебы:
    Gui, Add, Edit, x15 y306 w410 h24 vProtoWork
    Gui, Add, Text, x15 y338 w160 h18, Дата и время нарушения:
    Gui, Add, Edit, x15 y356 w160 h24 vProtoDateTime, %CurDateTime%
    Gui, Add, Text, x185 y338 w240 h18, Место совершения нарушения:
    Gui, Add, Edit, x185 y356 w240 h24 vProtoPlace
    Gui, Add, Text, x15 y388 w410 h18, Фабула административного правонарушения (подробно):
    Gui, Font, s9 Norm cWhite, Segoe UI
    Gui, Add, Edit, x15 y406 w410 h54 +VScroll WantReturn vProtoFabula
    Gui, Font, s9 Bold cWhite, Segoe UI
    Gui, Add, Text, x15 y468 w90 h18, Часть КоАП:
    Gui, Add, Edit, x15 y486 w90 h24 vProtoPart
    Gui, Add, Text, x115 y468 w110 h18, Статья КоАП:
    Gui, Add, Edit, x115 y486 w110 h24 vProtoArticle
    Gui, Add, Text, x235 y468 w190 h18, Свидетели (при наличии):
    Gui, Add, Edit, x235 y486 w190 h24 vProtoWitnesses, отсутствуют
    Gui, Add, Text, x15 y518 w200 h18, (( Никнейм в Roblox )):
    Gui, Add, Edit, x15 y536 w200 h24 vProtoRoblox
    Gui, Add, Text, x225 y518 w200 h18, (( Никнейм в Discord )):
    Gui, Add, Edit, x225 y536 w200 h24 vProtoDiscord
    Gui, Add, Button, x15 y572 w200 h34 gCopyProtocolText, КОПИРОВАТЬ РАПОРТ
    Gui, Add, Button, x225 y572 w200 h34 gSaveProtocolFile, Сохранить в файл
    Gui, Add, Button, x15 y614 w410 h28 gProtoGuiGuiClose, Закрыть
    Gui, Show, w440 h654, Помощник оформления протокола
    Return

BuildProtocolReportSub:
    Gui, ProtoGui:Submit, NoHide
    if (Trim(ProtoNum) != "")
        IniWrite, %ProtoNum%, %UserSettingsFile%, Protocol, LastNum
    NL := Chr(10), PartStr := (Trim(ProtoPart) != "") ? ProtoPart : "—", ArtStr := (Trim(ProtoArticle) != "") ? ProtoArticle : "—"
    ReportText := "ПРОТОКОЛ №" . ProtoNum . NL . "об административном правонарушении " . NL . NL
        . "«" . ProtoDay . "» " . ProtoMonth . " " . ProtoYear . " г. " . NL . NL
        . "Я, " . OfficerAuthor() . " в   соответствии   со   статьей   11.24  Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях  составил  настоящий  протокол о том, что" . NL
        . "гражданин(ка)" . NL . NL . NL
        . "Фамилия Имя Отчество: " . ProtoFIO . NL . "Дата и место рождения: " . ProtoBirth . NL . "Русским языком " . ProtoLang . NL
        . "Место жительства: " . ProtoAddress . NL . "Гражданство: " . ProtoCitizen . NL
        . "Документ, удостоверяющий личность(серия, номер, кем выдан): " . ProtoDoc . NL . "Место работы или учебы: " . ProtoWork . NL . NL
        . "Дата и время совершения " . NL . "административного правонарушения: " . ProtoDateTime . NL . NL
        . "Место совершения" . NL . "административного правонарушения: " . ProtoPlace . NL . NL
        . ProtoFabula . ", совершив тем самым административное правонарушение, предусмотренное частью " . PartStr . " статьи " . ArtStr . " Кодекса Республики Беларусь об административных правонарушениях." . NL . NL
        . "Свидетели (при наличии): " . ProtoWitnesses . NL . NL
        . "Гражданину были разъяснены его права, предусмотренные статьями 4.1, 11.24, 12.1 Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях, статьей 27 Конституции Республики Беларусь." . NL . NL
        . "Подпись правонарушителя: " . NL . "Подпись сотрудника, составившего протокол: " . Familiya . NL . NL
        . "((никнейм нарушителя в Roblox: " . ProtoRoblox . "))" . NL . "((никнейм нарушителя в Discord: " . ProtoDiscord . "))"
    Return

CopyProtocolText:
    GoSub, BuildProtocolReportSub
    Clipboard := ReportText
    MsgBox, 262208, Скопировано, Заполненный протокол №%ProtoNum% скопирован в буфер обмена!, 2
    Return

SaveProtocolFile:
    GoSub, BuildProtocolReportSub
    FilePath := SaveDocToTxt("Протоколы", "Протокол_" . ProtoNum, ProtoFIO, ReportText)
    MsgBox, 262208, Сохранено, Протокол №%ProtoNum% сохранен в папку «Протоколы»!`n%FilePath%, 3
    Return

ProtoGuiGuiClose:
ProtoGuiGuiEscape:
    Gui, ProtoGui:Destroy
    Return

OpenProfileSettings:
    InitDarkGui("ProfileGui")
    Gui, Add, Text, x15 y15 w270 h20 cYellow, Личные данные для отыгровок:
    Gui, Add, Text, x15 y45 w270 h20, Звание и фамилия (пр. Капитан Михайлов):
    Gui, Add, Edit, x15 y65 w270 h24 vInputRang, %Rang%
    Gui, Add, Text, x15 y100 w270 h20, Должность (пр. Начальник УГАИ):
    Gui, Add, Edit, x15 y120 w270 h24 vInputDoljnost, %Doljnost%
    Gui, Add, Text, x15 y155 w270 h20, Фамилия для /do (пр. Михайлов):
    Gui, Add, Edit, x15 y175 w270 h24 vInputFamiliya, %Familiya%
    Gui, Add, Button, x15 y215 w130 h32 gSaveProfileSettings, СОХРАНИТЬ
    Gui, Add, Button, x155 y215 w130 h32 gProfileGuiGuiClose, ОТМЕНА
    Gui, Show, w300 h260 NoActivate, Настройки профиля
    Return

SaveProfileSettings:
    Gui, ProfileGui:Submit
    if (Trim(InputRang) != "")
        Rang := Trim(InputRang)
    if (Trim(InputDoljnost) != "")
        Doljnost := Trim(InputDoljnost)
    if (Trim(InputFamiliya) != "")
        Familiya := Trim(InputFamiliya)
    for k, v in {Rang: Rang, Doljnost: Doljnost, Familiya: Familiya}
        IniWrite, %v%, %UserSettingsFile%, Profile, %k%
    Gui, ProfileGui:Destroy
    NL := Chr(10)
    MsgBox, 262208, Профиль сохранен, % "Данные обновлены!" . NL . NL . "Звание: " . Rang . NL . "Должность: " . Doljnost . NL . "Фамилия: " . Familiya, 3
    Return

ProfileGuiGuiClose:
ProfileGuiGuiEscape:
    Gui, ProfileGui:Destroy
    Return

OpenBinderSettings:
    SelectedBindIndex := 0
    InitDarkGui("BinderGui")
    Gui, Add, Text, x15 y12 w210 h20 cYellow, Список ваших отыгровок:
    Gui, Add, ListBox, x15 y35 w210 h285 vBinderListBox gOnSelectBind AltSubmit
    Gui, Add, Button, x15 y328 w100 h30 gAddNewBindBtn, + Добавить
    Gui, Add, Button, x125 y328 w100 h30 gDeleteBindBtn, Удалить
    Gui, Add, Button, x15 y366 w210 h28 gResetDefaultBindsBtn, Сбросить на стандартные
    Gui, Add, Text, x240 y12 w340 h20 cYellow, Редактирование выбранной отыгровки:
    Gui, Add, Text, x240 y38 w340 h18, Название (для подсказки Alt+Q):
    Gui, Add, Edit, x240 y58 w340 h24 vBindNameEdit
    Gui, Add, Text, x240 y92 w340 h18, Клавиша активации (нажмите нужную клавишу):
    Gui, Add, Hotkey, x240 y112 w180 h24 vBindHotkeyCtrl
    Gui, Add, Button, x430 y112 w150 h24 gClearBindHotkeyBtn, Очистить клавишу
    Gui, Add, Text, x240 y146 w340 h18, Текст отыгровки (каждая строчка отправится в чат):
    Gui, Font, s9 Norm cWhite, Segoe UI
    Gui, Add, Edit, x240 y166 w340 h154 +VScroll WantReturn vBindTextEdit
    Gui, Font, s8 Norm cSilver, Segoe UI
    Gui, Add, Text, x240 y324 w340 h30, % "Переменные: {Rang}, {Doljnost}, {Familiya}" . Chr(10) . "Пауза перед Enter: напишите в начале строки (по ум. 200 мс)"
    Gui, Font, s9 Bold cWhite, Segoe UI
    Gui, Add, Button, x240 y360 w165 h34 gSaveCurrentBindBtn, СОХРАНИТЬ ИЗМЕНЕНИЯ
    Gui, Add, Button, x415 y360 w165 h34 gBinderGuiGuiClose, ЗАКРЫТЬ
    RefreshBinderListBox()
    if (BindsList.Length() > 0) {
        GuiControl, BinderGui:Choose, BinderListBox, 1
        GoSub, OnSelectBind
    }
    Gui, Show, w595 h408 NoActivate, Конструктор отыгровок
    Return

RefreshBinderListBox() {
    Global BindsList
    ListStr := ""
    for idx, bind in BindsList
        ListStr .= (idx > 1 ? "|" : "") . (bind.key != "" ? "[" . FormatHotkeyDisplay(bind.key) . "] " : "[Нет] ") . bind.name
    GuiControl, BinderGui:, BinderListBox, |%ListStr%
}

OnSelectBind:
    Gui, BinderGui:Submit, NoHide
    if (BinderListBox = "" || BinderListBox < 1 || BinderListBox > BindsList.Length())
        Return
    SelectedBindIndex := BinderListBox
    bind := BindsList[SelectedBindIndex]
    for ctrl, val in {BindNameEdit: bind.name, BindHotkeyCtrl: bind.key, BindTextEdit: bind.text}
        GuiControl, BinderGui:, %ctrl%, %val%
    Return

AddNewBindBtn:
    BindsList.Push({name: "Новая отыгровка", key: "", text: "me достал удостоверение из кармана" . Chr(10) . "do Удостоверение в руке."})
    SaveAllBindsToIni(), RefreshBinderListBox()
    NewIdx := BindsList.Length()
    GuiControl, BinderGui:Choose, BinderListBox, %NewIdx%
    GoSub, OnSelectBind
    Return

DeleteBindBtn:
    if (SelectedBindIndex < 1 || SelectedBindIndex > BindsList.Length())
        Return
    DelName := BindsList[SelectedBindIndex].name
    MsgBox, 262180, Удаление, Удалить отыгровку «%DelName%»?
    IfMsgBox, No
        Return
    UnregisterAllBinds()
    BindsList.RemoveAt(SelectedBindIndex)
    SaveAllBindsToIni(), LoadAndRegisterBinds(), RefreshBinderListBox()
    if (BindsList.Length() > 0) {
        GuiControl, BinderGui:Choose, BinderListBox, 1
        GoSub, OnSelectBind
    } else {
        SelectedBindIndex := 0
        for _, ctrl in ["BindNameEdit", "BindHotkeyCtrl", "BindTextEdit"]
            GuiControl, BinderGui:, %ctrl%,
    }
    Return

ClearBindHotkeyBtn:
    GuiControl, BinderGui:, BindHotkeyCtrl,
    Return

SaveCurrentBindBtn:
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
    BindsList[SelectedBindIndex] := {name: BindNameEdit, key: BindHotkeyCtrl, text: BindTextEdit}
    SaveAllBindsToIni(), LoadAndRegisterBinds()
    SavedIdx := SelectedBindIndex
    RefreshBinderListBox()
    GuiControl, BinderGui:Choose, BinderListBox, %SavedIdx%
    MsgBox, 262208, Сохранено, Отыгровка успешно сохранена и активирована!, 2
    Return

ResetDefaultBindsBtn:
    MsgBox, 262180, Сброс отыгровок, Вы уверены? Все ваши пользовательские отыгровки будут заменены на стандартные (F1-F6).
    IfMsgBox, No
        Return
    UnregisterAllBinds()
    IniDelete, %UserSettingsFile%, Binds
    InitDefaultBinds(true), LoadAndRegisterBinds(), RefreshBinderListBox()
    if (BindsList.Length() > 0) {
        GuiControl, BinderGui:Choose, BinderListBox, 1
        GoSub, OnSelectBind
    }
    MsgBox, 262208, Готово, Стандартные отыгровки восстановлены!, 2
    Return

BinderGuiGuiClose:
BinderGuiGuiEscape:
    Gui, BinderGui:Destroy
    Return

WriteBindsIni(BindsArray) {
    Global UserSettingsFile
    IniDelete, %UserSettingsFile%, Binds
    IniWrite, 2, %UserSettingsFile%, Binds, Version
    IniWrite, % BindsArray.Length(), %UserSettingsFile%, Binds, Count
    for idx, b in BindsArray {
        CleanText := StrReplace(StrReplace(b.text, Chr(13) . Chr(10), Chr(10)), Chr(13), Chr(10))
        IniWrite, % b.name, %UserSettingsFile%, Binds, Name_%idx%
        IniWrite, % b.key, %UserSettingsFile%, Binds, Key_%idx%
        IniWrite, % StrReplace(CleanText, Chr(10), "||"), %UserSettingsFile%, Binds, Text_%idx%
    }
}

InitDefaultBinds(Force := false) {
    Global UserSettingsFile
    IniRead, BindsVer, %UserSettingsFile%, Binds, Version, 0
    if (BindsVer = "2" && !Force)
        Return
    NL := Chr(10)
    Defaults := [{name: "Представиться", key: "F1", text: "Здравия желаю" . NL . "{Doljnost} ГУВД по г. Минску" . NL . "{Rang}."}
        , {name: "Требование остановки", key: "F2", text: "[М]Спереди движущееся авто, остановитесь справа и прижмитесь к обочине."}
        , {name: "Разбить стекло", key: "F3", text: "me приложив силу, разбил..." . NL . "...стекло авто и, открыв дверь, вытащил гражданина"}
        , {name: "Подножка", key: "F4", text: "me догнав гражданина, дал тому подножку"}
        , {name: "Повалить", key: "F5", text: "me разбежавшись накинулся на человека..." . NL . "..., после чего заломал тому руки"}
        , {name: "Обыск", key: "F6", text: "me достав с пояса перчатки, надел те на руки" . NL . "me прохлопал гражданина напротив, осмотрел его карманы" . NL . "do Что нашел {Familiya} при обыске?"}]
    WriteBindsIni(Defaults)
}

SaveAllBindsToIni() {
    Global BindsList
    WriteBindsIni(BindsList)
}

UnregisterAllBinds() {
    Global BindsList
    for idx, b in BindsList
        if (b.key != "")
            Hotkey, % b.key, Off, UseErrorLevel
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
        BindsList.Push({name: bName, key: bKey, text: StrReplace(bTextRaw, "||", Chr(10))})
        if (bKey != "")
            Hotkey, %bKey%, ExecuteCustomBind, On UseErrorLevel
    }
}

ExecuteCustomBind:
    PressedKey := A_ThisHotkey, TargetText := ""
    for idx, b in BindsList {
        if (b.key = PressedKey) {
            TargetText := b.text
            break
        }
    }
    if (TargetText = "")
        Return
    for k, v in {"{Rang}": Rang, "{Doljnost}": Doljnost, "{Familiya}": Familiya}
        TargetText := StrReplace(TargetText, k, v)
    Loop, Parse, TargetText, % Chr(10), % Chr(13)
    {
        Line := A_LoopField
        if (Line = "")
            continue
        Delay := 200
        if RegExMatch(Line, "^(\d+)(.*)$", MatchDelay)
            Delay := MatchDelay1, Line := MatchDelay2
        Send, .
        Sleep, 200
        SendRaw, %Line%
        Sleep, %Delay%
        Send, {Enter}
        Sleep, 200
    }
    Return

FormatHotkeyDisplay(hk) {
    for sym, label in {"^": "Ctrl+", "!": "Alt+", "+": "Shift+", "#": "Win+"}
        hk := StrReplace(hk, sym, label)
    Return hk
}

AddSolidButton(GuiName, X, Y, W, H, Text, Label, BgBGR, HoverBGR, IsMultiLine := false) {
    Global BtnMap
    bgBrush := DllCall("CreateSolidBrush", "UInt", BgBGR, "Ptr"), hoverBrush := DllCall("CreateSolidBrush", "UInt", HoverBGR, "Ptr")
    if (IsMultiLine) {
        Gui, %GuiName%:Add, Text, x%X% y%Y% w%W% h9 g%Label% hwndPadHwnd
        TextY := Y + 9, TextH := H - 9
        Gui, %GuiName%:Add, Text, x%X% y%TextY% w%W% h%TextH% Center cWhite g%Label% hwndBtnHwnd, %Text%
        BtnMap[BtnHwnd] := {bg: BgBGR, hover: HoverBGR, bgBrush: bgBrush, hoverBrush: hoverBrush, hovered: false, pair: PadHwnd}
        BtnMap[PadHwnd] := {bg: BgBGR, hover: HoverBGR, bgBrush: bgBrush, hoverBrush: hoverBrush, hovered: false, pair: BtnHwnd}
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
    if (LastHoveredHwnd && BtnMap.HasKey(LastHoveredHwnd) && BtnMap[LastHoveredHwnd].pair != hwnd)
        SetButtonHover(LastHoveredHwnd, false)
    if (BtnMap.HasKey(hwnd)) {
        SetButtonHover(hwnd, true), LastHoveredHwnd := hwnd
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
        if (LastHoveredHwnd && BtnMap.HasKey(LastHoveredHwnd))
            SetButtonHover(LastHoveredHwnd, false)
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

ShowKoap:
    OpenSearchWindow("КоАП РБ", KoapText)
    Return

ShowUk:
    OpenSearchWindow("УК РБ", UkText)
    Return

ShowMainArticles:
    OpenSearchWindow("Основные статьи КоАП/УК " . SelectedDepartment, SelectedDepartment = "ГАИ" ? MainArticles_GAI : MainArticles_PPSM)
    Return

ShowOsnovaniya:
    OpenSearchWindow("Основания", OsnovaniyaText)
    Return

OpenSearchWindow(Title, SourceText) {
    Global CurrentSearchSource, SearchQuery, SearchOutput
    CurrentSearchSource := SourceText
    InitDarkGui("SearchGui", "+AlwaysOnTop +Resize", "383838", 10, "Norm")
    Gui, Add, Text, x10 y14, Поиск:
    Gui, Add, Edit, x65 y10 w525 h25 vSearchQuery gFilterSearchText
    Gui, Add, Edit, x10 y45 w580 h445 vSearchOutput ReadOnly +VScroll -WantReturn, %SourceText%
    Gui, Show, w600 h500 NoActivate, %Title%
}

FilterSearchText:
    Gui, SearchGui:Submit, NoHide
    if (SearchQuery = "") {
        GuiControl, SearchGui:, SearchOutput, %CurrentSearchSource%
        Return
    }
    FilteredResult := "", SearchQueryLower := Format("{:L}", SearchQuery), NL := Chr(10), CR := Chr(13)
    Loop, Parse, CurrentSearchSource, %NL%, %CR%
        if InStr(Format("{:L}", A_LoopField), SearchQueryLower)
            FilteredResult .= A_LoopField . CR . NL
    GuiControl, SearchGui:, SearchOutput, % (FilteredResult != "" ? FilteredResult : "По запросу «" . SearchQuery . "» ничего не найдено.")
    Return

SearchGuiGuiClose:
SearchGuiGuiEscape:
    Gui, SearchGui:Destroy
    Return

ShowGun:
    MsgBox, 262208, Мануал использования оружия, %GunText%
    Return

ChangeDepartment:
    Gui, 1:Destroy
    GoSub, ShowDepartmentSelection
    Return

CloseAllGUIs:
    Loop, 99
        Gui, %A_Index%:Destroy
    for _, g in ["SearchGui", "ProfileGui", "BinderGui", "ProtoGui", "DocSelectGui", "DtpGui", "ArrestGui", "OsnovaniyaAlert"]
        Gui, %g%:Destroy
    CleanUpBrushes()
    Return

GuiEscape:
GuiClose:
    Gui, 1:Destroy
    CleanUpBrushes()
    Return
