#SingleInstance Force
#NoEnv
SetWorkingDir %A_ScriptDir%
SetBatchLines -1

Global ScriptVersion := "1.3", SelectedDepartment := "ГАИ", CurrentSearchSource := "", BtnMap := {}, LastHoveredHwnd := 0, ManualUpdateCheck := false, FirstUpdateRun := true, BindsList := [], SelectedBindIndex := 0, ProtoExtraArticles := [], PostExtraArticles := [], ArrestExtraArticles := []
GH_Base := "https://raw." . "githubusercontent.com/m1rops/ahk-GYVD/refs/heads/main/"
Global ScriptUpdateURL := GH_Base . "script.ahk", UpdateURL := GH_Base . "config.ini", ConfigFile := A_ScriptDir . "\config.ini", UserSettingsFile := A_ScriptDir . "\user_settings.ini"

if !FileExist(UserSettingsFile)
    for k, v in {Rang: "Звание Фамилия", Doljnost: "Ваша должность", Familiya: "Фамилия"}
        IniWrite, %v%, %UserSettingsFile%, Profile, %k%
IniRead, Rang, %UserSettingsFile%, Profile, Rang, Звание Фамилия
IniRead, Doljnost, %UserSettingsFile%, Profile, Doljnost, Ваша должность
IniRead, Familiya, %UserSettingsFile%, Profile, Familiya, Фамилия

Global KoapText := "Информация КоАП не загружена", UkText := "Информация УК не загружена", MainArticles_GAI := "Основные статьи КоАП/УК ГАИ не загружены", MainArticles_PPSM := "Основные статьи КоАП/УК ППСМ не загружены", OsnovaniyaText := "Основания не загружены"
Global GunText := "Оффлайн информация:`nСотрудник органов внутренних дел имеет право на применение оружия, то есть на производство выстрела (выстрелов) из него, в отношении лица:`n1. Совершающего нападение на сотрудника органов внутренних дел и (или) иного гражданина, когда их жизнь или здоровье подвергаются опасности;`n2. Совершающего нападение в составе группы или нападение, сопряженное с применением оружия либо взрывов, поджогов и иных общеопасных способов, использованием транспортных средств, машин или механизмов, на жилые помещения или иные законные владения граждан, помещения, иные объекты организаций, войсковой или служебный наряд органов внутренних дел, на лиц или объекты, охраняемые органами внутренних дел;`n3. Совершающего действие, непосредственно направленное на насильственное завладение находящимися у сотрудника органов внутренних дел оружием, боеприпасами к нему, боевой и специальной техникой или специальными средствами;`n4. Совершающего захват или удержание лица в качестве заложника;`n5. Застигнутого при совершении действий, указанных в абзацах втором–пятом настоящей части, и пытающегося скрыться;`n6. Совершающего побег из-под стражи, конвоя;`n7. Не подчинившегося законному требованию сотрудника органов внутренних дел немедленно сдать (положить) оружие, взрывчатое вещество, взрывное устройство или другие предметы, применение которых может угрожать жизни или здоровью сотрудника органов внутренних дел или иных граждан."

InitDefaultBinds(), LoadAndRegisterBinds()
OnMessage(0x200, "OnMouseMove"), OnMessage(0x138, "OnCtlColorStatic")
GoSub, CheckFullUpdate
SetTimer, CheckFullUpdate, 300000
GoSub, ShowDepartmentSelection
Return

InitDarkGui(GuiName, Items := "", Options := "+AlwaysOnTop", EditBg := "383838", FontSize := 9, FontWeight := "Bold") {
    Global
    Gui, %GuiName%:New, %Options%
    Gui, %GuiName%:Default
    Gui, %GuiName%:Color, 2A2A2A, %EditBg%
    Gui, %GuiName%:Font, s%FontSize% %FontWeight% cWhite, Segoe UI
    for _, it in Items {
        if (it[1] = "Font")
            Gui, %GuiName%:Font, % it[2], % it[3]
        else
            Gui, %GuiName%:Add, % it[1], % it[2], % it[3]
    }
}

OfficerAuthor() {
    Global Doljnost, Rang
    Return Doljnost . ", ГУВД Минского горисполкома, " . Rang
}

MakeInitials(FullFIO) {
    p := StrSplit(RegExReplace(Trim(FullFIO), "\s+", " "), " ")
    if (p.Length() < 2)
        Return Trim(FullFIO)
    ini := SubStr(p[2], 1, 1) . "." . (p.Length() >= 3 ? SubStr(p[3], 1, 1) . "." : "")
    Return p[1] . " " . ini
}

NextDocNum(Section) {
    Global UserSettingsFile
    IniRead, LastNum, %UserSettingsFile%, %Section%, LastNum, 0
    if LastNum is integer
        Return LastNum + 1
    Return 1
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

AddArticlePairRow(GuiName, ByRef StoreArr, Prefix, XPart, XArt, Y, WPart, WArt) {
    Global
    Local Idx, vP, vA
    Idx := StoreArr.Length() + 1, vP := Prefix . "ExtraPart_" . Idx, vA := Prefix . "ExtraArt_" . Idx
    Gui, %GuiName%:Add, Edit, x%XPart% y%Y% w%WPart% h24 cWhite v%vP%
    if (WArt > 0)
        Gui, %GuiName%:Add, Edit, x%XArt% y%Y% w%WArt% h24 cWhite v%vA%
    StoreArr.Push({p: vP, a: vA})
}

CollectPairs(GuiName, Main1, Main2, StoreArr) {
    Items := [], p0 := Trim(Main1), a0 := Trim(Main2)
    if (p0 != "" || a0 != "")
        Items.Push({p: (p0 != "" ? p0 : "—"), a: (a0 != "" ? a0 : "—")})
    for _, row in StoreArr {
        GuiControlGet, rvP, %GuiName%:, % row.p
        rvA := ""
        if (row.a != "")
            GuiControlGet, rvA, %GuiName%:, % row.a
        tp := Trim(rvP), ta := Trim(rvA)
        if (tp != "" || ta != "")
            Items.Push({p: (tp != "" ? tp : "—"), a: (ta != "" ? ta : "—")})
    }
    Return Items
}

FormatArticlesList(GuiName, MainPart, MainArt, StoreArr, Mode := "proto") {
    Items := CollectPairs(GuiName, MainPart, MainArt, StoreArr)
    if !Items.Length()
        Return (Mode = "proto") ? "частью —статьи — Кодекса Республики Беларусь об административных правонарушениях." : "ч. — ст. — Кодекса Республики Беларусь об административных правонарушениях."
    Out := ""
    for i, it in Items
        Out .= (i > 1 ? ", " : "") . (Mode = "proto" ? "частью " . it.p . " статьи " . it.a : "ч. " . it.p . " ст. " . it.a)
    Return Out . " Кодекса Республики Беларусь об административных правонарушениях."
}

ManualCheckUpdate:
    ManualUpdateCheck := true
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
            for iniKey, varName in {Koap: "KoapText", Uk: "UkText", MainArticlesGAI: "MainArticles_GAI", MainArticlesPPSM: "MainArticles_PPSM", Osnovaniya: "OsnovaniyaText", Gun: "GunText"} {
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
        if (ScriptChecked || ConfigUpdated)
            MsgBox, 262208, Проверка обновлений, % "У вас установлена актуальная версия скрипта (v" . ScriptVersion . ")." . (ConfigUpdated ? Chr(10) . "База статей и оснований успешно обновлена!" : "")
        else
            MsgBox, 262192, Ошибка обновления, Не удалось подключиться к GitHub. Проверьте интернет-соединение.
    }
    Return

ShowOsnovaniyaAlert:
    SoundBeep, 850, 150
    SoundBeep, 1100, 200
    InitDarkGui("OsnovaniyaAlert", [["Text","x12 y10 w340 h22 cYellow","ВНИМАНИЕ! ОБНОВЛЕНЫ ОСНОВАНИЯ:"],["Font","s9 Norm cWhite","Segoe UI"],["Text","x12 y35 w340 h65",OsnovaniyaText]], "+AlwaysOnTop -Caption +ToolWindow +E0x08000000", "2A2A2A", 10)
    WinSet, Transparent, 230, OsnovaniyaAlert
    Gui, Show, x15 y15 w364 h110 NoActivate, Уведомление об основаниях
    SetTimer, HideOsnovaniyaAlert, -7000
    Return

HideOsnovaniyaAlert:
    Gui, OsnovaniyaAlert:Destroy
    Return

ShowDepartmentSelection:
    InitDarkGui("Dept", [["Text","x10 y10 w280 h30 center","ВЫБЕРИТЕ ПОДРАЗДЕЛЕНИЕ"],["Button","x10 y50 w130 h50 gSelectGAI","ГАИ"],["Button","x150 y50 w130 h50 gSelectPPSM","ППСМ"]], "+AlwaysOnTop +Owner +E0x08000000", "2A2A2A", 12)
    Gui, Show, w290 h120 NoActivate, Выбор подразделения
    Return

SelectGAI:
SelectPPSM:
    SelectedDepartment := (A_ThisLabel = "SelectGAI") ? "ГАИ" : "ППСМ"
    Gui, Dept:Destroy
    InitDarkGui("DeptInfo", [["Text","x10 y10 w250 h30 center cLime","ВЫБРАНО: " . SelectedDepartment],["Text","x10 y40 w250 h20 center cYellow","Нажмите F9 для законки"]], "+AlwaysOnTop +Owner +E0x08000000", "2A2A2A", 10)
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
    for _, bind in BindsList
        if (bind.key != "")
            OsdText .= NL . FormatHotkeyDisplay(bind.key) . " - " . bind.name
    Gui, 2:Add, Text, cYellow, % OsdText . NL . "F9 - Законка"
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
    Btns := [[10,10,145,50,"КоАП РБ","ShowKoap",0x383838,0x4D4D4D,0],[165,10,145,50,"УК РБ","ShowUk",0x383838,0x4D4D4D,0],[10,70,145,50,"Основные статьи`nКоАП/УК " . SelectedDepartment,"ShowMainArticles",0x383838,0x4D4D4D,1],[165,70,145,50,"Основания","ShowOsnovaniya",0x383838,0x4D4D4D,0],[10,130,300,40,"Мануал использования оружия","ShowGun",0x383838,0x4D4D4D,0],[10,178,300,38,"Оформление протокола","OpenDocumentSelectMenu",0x2C455C,0x3B5D7A,0],[10,224,145,38,"Настройки профиля","OpenProfileSettings",0x4A3B2C,0x634F3B,0],[165,224,145,38,"Настройка отыгровок","OpenBinderSettings",0x3B3A54,0x4F4E70,0],[10,270,300,35,"Обновить базу/код","ManualCheckUpdate",0x2B4C3F,0x396654,0],[10,313,300,35,"СМЕНИТЬ ПОДРАЗДЕЛЕНИЕ","ChangeDepartment",0x554133,0x695547,0],[10,356,300,35,"ЗАКРЫТЬ","CloseAllGUIs",0x2A2A5A,0x38387A,0]]
    for _, b in Btns
        AddSolidButton(1, b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9])
    Gui, 1:Show, w320 h401 NoActivate, Законка - %SelectedDepartment% (v%ScriptVersion%)
    Return

OpenDocumentSelectMenu:
    InitDarkGui("DocSelectGui", [["Text","x15 y12 w310 h22 Center cYellow","Выберите тип документа:"],["Font","s9 Bold cWhite","Segoe UI"],["Button","x15 y44 w150 h40 gSelectDoc","Протокол"],["Button","x175 y44 w150 h40 gSelectDoc","Извещение ДТП`n(Учет ДТП)"],["Button","x15 y90 w150 h40 gSelectDoc","Протокол задержания"],["Button","x175 y90 w150 h40 gSelectDoc","Постановление`n(штраф)"],["Button","x15 y136 w310 h26 gCloseCurrentGui","Отмена"]], "+AlwaysOnTop", "2A2A2A", 10)
    Gui, Show, w340 h172, Выбор документа
    Return

SelectDoc:
    btn := A_GuiControl
    Gui, DocSelectGui:Destroy
    MapDoc := {"Протокол": "OpenProtocolHelper", "Извещение ДТП`n(Учет ДТП)": "OpenDtpHelper", "Протокол задержания": "OpenArrestHelper", "Постановление`n(штраф)": "OpenPostHelper"}
    target := MapDoc[btn]
    if (target != "")
        SetTimer, %target%, -10
    Return

OpenArrestHelper:
    ArrestExtraArticles := [], Months := ["января","февраля","марта","апреля","мая","июня","июля","августа","сентября","октября","ноября","декабря"]
    FormatTime, CurHour, , HH
    FormatTime, CurMin, , mm
    InitDarkGui("ArrestGui", [["Text","x15 y10 w450 h20 cYellow","Протокол административного задержания:"],["Text","x15 y34 w55 h18","Число:"],["Edit","x15 y52 w55 h24 vArrDay",A_DD],["Text","x80 y34 w110 h18","Месяц:"],["Edit","x80 y52 w110 h24 vArrMonth",Months[A_MM + 0]],["Text","x200 y34 w65 h18","Год:"],["Edit","x200 y52 w65 h24 vArrYear",A_YYYY],["Text","x275 y34 w190 h18","Место составления:"],["Edit","x275 y52 w190 h24 vArrCity","г. Минск"],["Text","x15 y82 w450 h18","Должность, ГУВД Минского горисполкома, звание, ФИО:"],["Edit","x15 y100 w450 h24 vArrOfficer",OfficerAuthor()],["Text","x15 y130 w170 h18","1. Фамилия:"],["Edit","x15 y148 w170 h24 vArrLastName"],["Text","x195 y130 w270 h18","2. Имя, отчество:"],["Edit","x195 y148 w270 h24 vArrFirstMid"],["Text","x15 y178 w140 h18","3. Дата рождения:"],["Edit","x15 y196 w140 h24 vArrBirthDate"],["Text","x165 y178 w300 h18","4. Место рождения (страна, населенный пункт):"],["Edit","x165 y196 w300 h24 vArrBirthPlace","страна Республика Беларусь, населенный пункт: г. Минск"],["Text","x15 y226 w320 h18","5. Место жительства (страна, город, улица, дом, кв.):"],["Edit","x15 y244 w320 h24 vArrAddress","страна Республика Беларусь, населенный пункт: г. Минск, ул. "],["Text","x345 y226 w120 h18","Телефон (+375...):"],["Edit","x345 y244 w120 h24 vArrPhone","+375"],["Text","x15 y274 w155 h18","6. Гражданство:"],["Edit","x15 y292 w155 h24 vArrCitizen","Республика Беларусь"],["Text","x180 y274 w285 h18","7. Место работы (учебы), телефон:"],["Edit","x180 y292 w285 h24 vArrWork"],["Text","x15 y322 w165 h18","8. Занимаемая должность:"],["Edit","x15 y340 w165 h24 vArrPosition"],["Text","x190 y322 w275 h18","9. Документ, удостоверяющий личность:"],["Edit","x190 y340 w275 h24 vArrDoc"],["Text","x15 y370 w450 h18","Задержанному(ой) в дат. падеже (напр. Иванову Ивану Ивановичу):"],["Edit","x15 y388 w450 h24 vArrFioDat"],["Text","x15 y418 w415 h18","Основание задержания (ст. КоАП / УК РБ):"],["Edit","x15 y436 w415 h24 vArrArticle","ст. 19.1 КоАП Республики Беларусь"],["Button","x435 y436 w30 h24 gAddExtraArticleRow","+"],["Text","x15 y466 w295 h18","Место фактического задержания:"],["Edit","x15 y484 w295 h24 vArrPlace","г. Минск, ул. "],["Text","x320 y466 w68 h18","Час:"],["Edit","x320 y484 w68 h24 vArrHour",CurHour],["Text","x397 y466 w68 h18","Мин:"],["Edit","x397 y484 w68 h24 vArrMin",CurMin],["Button","x15 y518 w220 h32 gCopyDocAction","КОПИРОВАТЬ ПРОТОКОЛ"],["Button","x245 y518 w220 h32 gSaveDocAction","Сохранить в файл"],["Button","x15 y556 w450 h26 gCloseCurrentGui","Закрыть"]])
    Gui, Show, w480 h592, Протокол административного задержания
    Return

OpenDtpHelper:
    FormatTime, CurDateTime, , dd.MM.yyyy HH:mm
    FormatTime, CurDateOnly, , dd.MM.yyyy
    InitDarkGui("DtpGui", [["Text","x15 y12 w450 h20 cYellow","Оформление карточки учёта ДТП (Извещение ДТП):"],["Text","x15 y38 w110 h18","Номер ДТП:"],["Edit","x15 y56 w110 h24 vDtpNum",NextDocNum("DTP")],["Text","x135 y38 w140 h18","Дата и время ДТП:"],["Edit","x135 y56 w140 h24 vDtpDateTime",CurDateTime],["Text","x285 y38 w180 h18","Адрес совершения ДТП:"],["Edit","x285 y56 w180 h24 vDtpAddress"],["Text","x15 y88 w450 h18 cYellow","Водитель 1:"],["Text","x15 y108 w180 h18","ФИО:"],["Edit","x15 y126 w180 h24 vDtpDrv1FIO"],["Text","x205 y108 w145 h18","ТС (марка/модель):"],["Edit","x205 y126 w145 h24 vDtpDrv1TS"],["Text","x360 y108 w105 h18","ГРЗ (номер):"],["Edit","x360 y126 w105 h24 vDtpDrv1GRZ"],["Text","x15 y158 w450 h18 cYellow","Водитель 2 (оставьте пустым, если 1 участник):"],["Text","x15 y178 w180 h18","ФИО:"],["Edit","x15 y196 w180 h24 vDtpDrv2FIO"],["Text","x205 y178 w145 h18","ТС (марка/модель):"],["Edit","x205 y196 w145 h24 vDtpDrv2TS"],["Text","x360 y178 w105 h18","ГРЗ (номер):"],["Edit","x360 y196 w105 h24 vDtpDrv2GRZ"],["Text","x15 y228 w450 h18 cYellow","Пострадавшие (если есть):"],["Text","x15 y248 w265 h18","ФИО пострадавшего(их):"],["Edit","x15 y266 w265 h24 vDtpInjuredFIO"],["Text","x290 y248 w175 h18","Степень тяжести:"],["DropDownList","x290 y266 w175 vDtpInjuryDegree Choose1","отсутствуют|лёгкая|средняя|тяжёлая|смертельный исход"],["Text","x15 y298 w450 h18","Обстоятельства ДТП (подробно):"],["Font","s9 Norm cWhite","Segoe UI"],["Edit","x15 y316 w450 h64 +VScroll WantReturn vDtpCircumstances"],["Font","s9 Bold cWhite","Segoe UI"],["Text","x15 y388 w265 h18","Виновник (ФИО):"],["Edit","x15 y406 w265 h24 vDtpCulpritFIO"],["Text","x290 y388 w175 h18","Статья КоАП/УК:"],["Edit","x290 y406 w175 h24 vDtpArticle"],["Text","x15 y438 w220 h18","Оформил (Сотрудник ГАИ):"],["Edit","x15 y456 w220 h24 vDtpOfficer",OfficerAuthor()],["Text","x245 y438 w90 h18","Дата:"],["Edit","x245 y456 w90 h24 vDtpSignDate",CurDateOnly],["Text","x345 y438 w120 h18","Статус:"],["DropDownList","x345 y456 w120 vDtpStatus Choose1","Оформлено на месте|Передано в ГАИ"],["Button","x15 y494 w220 h34 gCopyDocAction","КОПИРОВАТЬ КАРТОЧКУ"],["Button","x245 y494 w220 h34 gSaveDocAction","Сохранить в файл"],["Button","x15 y536 w450 h28 gCloseCurrentGui","Закрыть"]])
    Gui, Show, w480 h576, Карточка учёта ДТП
    Return

OpenProtocolHelper:
    ProtoExtraArticles := [], Months := ["января","февраля","марта","апреля","мая","июня","июля","августа","сентября","октября","ноября","декабря"]
    FormatTime, CurDateTime, , dd.MM.yyyy HH:mm
    InitDarkGui("ProtoGui", [["Text","x15 y10 w410 h20 cYellow","Оформление протокола об административном правонарушении:"],["Text","x15 y34 w85 h18","№ протокола:"],["Edit","x15 y52 w85 h24 vProtoNum",NextDocNum("Protocol")],["Text","x110 y34 w60 h18","Число:"],["Edit","x110 y52 w60 h24 vProtoDay",A_DD],["Text","x180 y34 w130 h18","Месяц:"],["Edit","x180 y52 w130 h24 vProtoMonth",Months[A_MM + 0]],["Text","x320 y34 w105 h18","Год:"],["Edit","x320 y52 w105 h24 vProtoYear",A_YYYY],["Text","x15 y82 w410 h18","Должность, подразделение, звание, ФИО сотрудника:"],["Edit","x15 y100 w410 h24 vProtoOfficer",OfficerAuthor()],["Text","x15 y130 w410 h18","Фамилия Имя Отчество нарушителя:"],["Edit","x15 y148 w410 h24 vProtoFIO"],["Text","x15 y178 w230 h18","Дата и место рождения:"],["Edit","x15 y196 w230 h24 vProtoBirth"],["Text","x255 y178 w170 h18","Русским языком:"],["DropDownList","x255 y196 w170 vProtoLang Choose1","владеет|не владеет"],["Text","x15 y226 w250 h18","Место жительства:"],["Edit","x15 y244 w250 h24 vProtoAddress"],["Text","x275 y226 w150 h18","Гражданство:"],["Edit","x275 y244 w150 h24 vProtoCitizen","Республика Беларусь"],["Text","x15 y274 w410 h18","Документ, удостоверяющий личность (серия, номер, кем выдан):"],["Edit","x15 y292 w410 h24 vProtoDoc"],["Text","x15 y322 w230 h18","Место работы или учебы:"],["Edit","x15 y340 w230 h24 vProtoWork"],["Text","x255 y322 w170 h18","Номер м. телефона:"],["Edit","x255 y340 w170 h24 vProtoPhone"],["Text","x15 y370 w160 h18","Дата и время нарушения:"],["Edit","x15 y388 w160 h24 vProtoDateTime",CurDateTime],["Text","x185 y370 w240 h18","Место совершения нарушения:"],["Edit","x185 y388 w240 h24 vProtoPlace"],["Text","x15 y418 w410 h18","Фабула административного правонарушения:"],["Font","s9 Norm cWhite","Segoe UI"],["Edit","x15 y436 w410 h46 +VScroll WantReturn vProtoFabula"],["Font","s9 Bold cWhite","Segoe UI"],["Text","x15 y488 w85 h18","Часть КоАП:"],["Edit","x15 y506 w85 h24 vProtoPart"],["Text","x110 y488 w105 h18","Статья КоАП:"],["Edit","x110 y506 w105 h24 vProtoArticle"],["Button","x222 y506 w30 h24 gAddExtraArticleRow","+"],["Text","x260 y488 w165 h18","Свидетели (при наличии):"],["Edit","x260 y506 w165 h24 vProtoWitnesses","отсутствуют"],["Text","x15 y536 w200 h18","(( Никнейм в Roblox )):"],["Edit","x15 y554 w200 h24 vProtoRoblox"],["Text","x225 y536 w200 h18","(( Никнейм в Discord )):"],["Edit","x225 y554 w200 h24 vProtoDiscord"],["Button","x15 y588 w200 h32 gCopyDocAction","КОПИРОВАТЬ ПРОТОКОЛ"],["Button","x225 y588 w200 h32 gSaveDocAction","Сохранить в файл"],["Button","x15 y626 w410 h26 gCloseCurrentGui","Закрыть"]])
    Gui, Show, w440 h662, Помощник оформления протокола
    Return

OpenPostHelper:
    PostExtraArticles := [], Months := ["января","февраля","марта","апреля","мая","июня","июля","августа","сентября","октября","ноября","декабря"]
    InitDarkGui("PostGui", [["Text","x15 y10 w450 h20 cYellow","Постановление о наложении административного взыскания:"],["Text","x15 y34 w100 h18","№ постан.:"],["Edit","x15 y52 w100 h24 vPostNum",NextDocNum("Postanovlenie")],["Text","x125 y34 w50 h18","Число:"],["Edit","x125 y52 w50 h24 vPostDay",A_DD],["Text","x185 y34 w95 h18","Месяц:"],["Edit","x185 y52 w95 h24 vPostMonth",Months[A_MM + 0]],["Text","x290 y34 w60 h18","Год:"],["Edit","x290 y52 w60 h24 vPostYear",A_YYYY],["Text","x360 y34 w105 h18","Место:"],["Edit","x360 y52 w105 h24 vPostCity","г. Минск"],["Text","x15 y82 w450 h18","Должность, ГУВД Минского горисполкома, звание, ФИО:"],["Edit","x15 y100 w450 h24 vPostOfficer",OfficerAuthor()],["Text","x15 y130 w240 h18","ФИО нарушителя:"],["Edit","x15 y148 w240 h24 vPostFIO"],["Text","x265 y130 w200 h18","Дата рождения (г.р.):"],["Edit","x265 y148 w200 h24 vPostBirth"],["Text","x15 y178 w265 h18","Место рождения (страна, город):"],["Edit","x15 y196 w265 h24 vPostBirthPlace","Республика Беларусь, г. Минск"],["Text","x290 y178 w175 h18","Гражданство:"],["Edit","x290 y196 w175 h24 vPostCitizen","Республика Беларусь"],["Text","x15 y226 w450 h18","Адрес проживания (город, улица, дом, квартира):"],["Edit","x15 y244 w450 h24 vPostAddress","г. Минск, ул. "],["Text","x15 y274 w285 h18","Работает (организация, должность):"],["Edit","x15 y292 w285 h24 vPostWork"],["Text","x310 y274 w155 h18","Моб. телефон (+375...):"],["Edit","x310 y292 w155 h24 vPostPhone","+375"],["Text","x15 y322 w160 h18","Образование:"],["DropDownList","x15 y340 w160 vPostEdu Choose3","нет|базовое|среднее|профессионально-техническое|среднее специальное|высшее"],["Text","x185 y322 w280 h18","Паспорт (серия, номер, кем и когда выдан):"],["Edit","x185 y340 w280 h24 vPostDoc"],["Text","x15 y370 w450 h18","УСТАНОВИЛ (дата, время, место и обстоятельства правонарушения):"],["Font","s9 Norm cWhite","Segoe UI"],["Edit","x15 y388 w450 h46 +VScroll WantReturn vPostFabula"],["Font","s9 Bold cWhite","Segoe UI"],["Text","x15 y440 w85 h18","Часть КоАП:"],["Edit","x15 y458 w85 h24 vPostPart"],["Text","x110 y440 w105 h18","Статья КоАП:"],["Edit","x110 y458 w105 h24 vPostArticle"],["Button","x222 y458 w30 h24 gAddExtraArticleRow","+"],["Text","x262 y440 w203 h18","Размер штрафа (в род. падеже):"],["Edit","x262 y458 w203 h24 vPostPunishment","1 базовой величины"],["Button","x15 y492 w220 h32 gCopyDocAction","КОПИРОВАТЬ ПОСТАНОВЛЕНИЕ"],["Button","x245 y492 w220 h32 gSaveDocAction","Сохранить в файл"],["Button","x15 y530 w450 h26 gCloseCurrentGui","Закрыть"]])
    Gui, Show, w480 h566, Постановление о наложении взыскания
    Return

AddExtraArticleRow:
    Cfg := {ProtoGui: [ProtoExtraArticles, "Proto", 534, 15, 110, 85, 105], PostGui: [PostExtraArticles, "Post", 486, 15, 110, 85, 105], ArrestGui: [ArrestExtraArticles, "Arr", 464, 15, 0, 415, 0]}[A_Gui]
    arr := Cfg[1]
    if (arr.Length() >= 4) {
        MsgBox, 262192, Лимит, Добавлено максимум дополнительных статей (4).
        Return
    }
    Gui, %A_Gui%:+HwndGuiHwnd
    WinGet, cList, ControlListHwnd, ahk_id %GuiHwnd%
    cutY := (Cfg[3] - 1) + (arr.Length() * 28)
    Loop, Parse, cList, `n
    {
        GuiControlGet, p, %A_Gui%:Pos, %A_LoopField%
        if (pY >= cutY)
            GuiControl, %A_Gui%:MoveDraw, %A_LoopField%, % "y" . (pY + 28)
    }
    WinGetPos,,,, wH, ahk_id %GuiHwnd%
    WinMove, ahk_id %GuiHwnd%,,,,, % (wH + 28)
    AddArticlePairRow(A_Gui, arr, Cfg[2], Cfg[4], Cfg[5], Cfg[3] + (arr.Length() * 28), Cfg[6], Cfg[7])
    Return

BuildDocByGui(GuiName) {
    Global
    Gui, %GuiName%:Submit, NoHide
    NL := Chr(10)
    if (GuiName = "ArrestGui") {
        detFull := Trim(ArrLastName . " " . ArrFirstMid)
        detIni := MakeInitials(detFull), offIni := MakeInitials(Rang)
        pairs := CollectPairs("ArrestGui", ArrArticle, "", ArrestExtraArticles), artsStr := ""
        for i, it in pairs
            artsStr .= (i > 1 ? ", " : "") . it.p
        t := "ПРОТОКОЛ" . NL . "административного задержания" . NL . ArrDay . "." . ArrMonth . " " . ArrYear . "г.                                                                                       " . ArrCity . NL . ArrOfficer . NL . "(должность, специальное звание, ф.и.о. лица, производящего процессуальное действие)," . NL . "руководствуясь ст. 8.2–8.5 ПИКоАП Республики Беларусь составил настоящий протокол об административном задержании:" . NL . "1. Фамилия: " . ArrLastName . NL . "2. Имя, отчество: " . ArrFirstMid . NL . "3. Число, месяц, год рождения: " . ArrBirthDate . "г.р" . NL . "4. Место рождения: " . ArrBirthPlace . NL . "5. Место жительства: " . ArrAddress . ", телефон " . ArrPhone . NL . "6. Гражданство: " . ArrCitizen . NL . "7. Место работы (учебы), телефон " . ArrWork . NL . "8. Занимаемая должность: " . ArrPosition . NL . "9. Документ, удостоверяющий личность: " . ArrDoc . NL . "Задержанному(ой) " . (Trim(ArrFioDat) != "" ? ArrFioDat : detFull) . NL . "в соответствии с п. 5 ч. 1 ст. 4.1 ПИКоАП Республики Беларусь разъяснено право иметь защитника с момента фактического задержания." . NL . "                                                            ________                            " . detIni . NL . "                                                                 (подпись)                           (инициалы, фамилия)" . NL . "Основание задержания вменяется в вину совершение административного правонарушения, предусмотренного " . artsStr . NL . "Место фактического задержания: " . ArrPlace . NL . "Время фактического задержания: " . ArrHour . " часов " . ArrMin . " минут" . NL . "Протокол составил                                                                      " . offIni . NL . "                                                                 (подпись)                           (инициалы, фамилия)" . NL . "С протоколом об административном задержании ознакомлен(а)." . NL . "Задержанный(ая)                                                                        " . detIni . NL . "                                                                 (подпись)                           (инициалы, фамилия)"
        Return {text: t, num: "", folder: "Протоколы_задержания", prefix: "Протокол_задержания", seed: detFull, label: "Протокол административного задержания"}
    }
    if (GuiName = "DtpGui") {
        if (Trim(DtpNum) != "")
            IniWrite, %DtpNum%, %UserSettingsFile%, DTP, LastNum
        c1 := (DtpStatus = "Оформлено на месте") ? "☑" : "☐", c2 := (DtpStatus = "Передано в ГАИ") ? "☑" : "☐"
        t := "Протокол ДТП №" . DtpNum . NL . NL . "═══════════════════════════" . NL . "       КАРТОЧКА УЧЁТА ДТП" . NL . "═══════════════════════════" . NL . NL . "Номер ДТП: " . DtpNum . NL . "Дата и время: " . DtpDateTime . NL . "Адрес: " . DtpAddress . NL . NL . "УЧАСТНИКИ:" . NL . "Водитель 1:" . NL . "- ФИО: " . (Trim(DtpDrv1FIO) != "" ? DtpDrv1FIO : "—") . " ТС: " . (Trim(DtpDrv1TS) != "" ? DtpDrv1TS : "—") . " ГРЗ: " . (Trim(DtpDrv1GRZ) != "" ? DtpDrv1GRZ : "—") . NL . "Водитель 2:" . NL . "- ФИО: " . (Trim(DtpDrv2FIO) != "" ? DtpDrv2FIO : "отсутствует") . " ТС: " . (Trim(DtpDrv2TS) != "" ? DtpDrv2TS : "—") . " ГРЗ: " . (Trim(DtpDrv2GRZ) != "" ? DtpDrv2GRZ : "—") . NL . NL . "ПОСТРАДАВШИЕ (если есть):" . NL . "- ФИО: " . (Trim(DtpInjuredFIO) != "" ? DtpInjuredFIO : "отсутствуют") . " Степень: " . (DtpInjuryDegree = "отсутствуют" ? "—" : DtpInjuryDegree) . NL . NL . "ОБСТОЯТЕЛЬСТВА:" . NL . DtpCircumstances . NL . NL . "ВИНОВНИК:" . NL . "- ФИО: " . (Trim(DtpCulpritFIO) != "" ? DtpCulpritFIO : "устанавливается") . " Статья КоАП/УК: " . (Trim(DtpArticle) != "" ? DtpArticle : "—") . NL . NL . "ОФОРМИЛ:" . NL . "Сотрудник ГАИ: " . DtpOfficer . " Дата: " . DtpSignDate . NL . NL . "СТАТУС:" . NL . c1 . " Оформлено на месте" . NL . c2 . " Передано в ГАИ"
        Return {text: t, num: DtpNum, folder: "Учет_ДТП", prefix: "Протокол_ДТП", seed: DtpCulpritFIO, label: "Карточка учёта ДТП"}
    }
    if (GuiName = "ProtoGui") {
        if (Trim(ProtoNum) != "")
            IniWrite, %ProtoNum%, %UserSettingsFile%, Protocol, LastNum
        t := "ПРОТОКОЛ №" . ProtoNum . NL . "об административном правонарушении " . NL . NL . "«" . ProtoDay . "» " . ProtoMonth . " " . ProtoYear . " г. " . NL . NL . "Я, " . ProtoOfficer . " в   соответствии   со   статьей   11.24  Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях  составил  настоящий  протокол о том, что" . NL . "гражданин(ка)" . NL . NL . NL . "Фамилия Имя Отчество: " . ProtoFIO . NL . "Дата и место рождения: " . ProtoBirth . NL . "Русским языком " . ProtoLang . NL . "Место жительства: " . ProtoAddress . NL . "Гражданство: " . ProtoCitizen . NL . "Документ, удостоверяющий личность(серия, номер, кем выдан): " . ProtoDoc . NL . "Место работы или учебы: " . ProtoWork . NL . "Номер м. телефона: " . ProtoPhone . NL . NL . "Дата и время совершения " . NL . "административного правонарушения: " . ProtoDateTime . NL . NL . "Место совершения" . NL . "административного правонарушения: " . ProtoPlace . NL . NL . ProtoFabula . ", совершив тем самым административное правонарушение, предусмотренное " . FormatArticlesList("ProtoGui", ProtoPart, ProtoArticle, ProtoExtraArticles, "proto") . NL . NL . "Свидетели (при наличии): " . ProtoWitnesses . NL . NL . "Гражданину были разъяснены его права, предусмотренные статьями 4.1, 11.24, 12.1 Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях, статьей 27 Конституции Республики Беларусь." . NL . NL . "Подпись правонарушителя: " . NL . "Подпись сотрудника, составившего протокол: " . Familiya . NL . NL . "((никнейм нарушителя в Roblox: " . ProtoRoblox . "))" . NL . "((никнейм нарушителя в Discord: " . ProtoDiscord . "))"
        Return {text: t, num: ProtoNum, folder: "Протоколы", prefix: "Протокол", seed: ProtoFIO, label: "Протокол"}
    }
    if (Trim(PostNum) != "")
        IniWrite, %PostNum%, %UserSettingsFile%, Postanovlenie, LastNum
    postIni := MakeInitials(PostFIO)
    t := "ПОСТАНОВЛЕНИЕ № " . PostNum . NL . "о наложении административного взыскания" . NL . "«" . PostDay . "» " . PostMonth . " " . PostYear . " г.                                                                   " . PostCity . NL . "(дата составления постановления)                                         (место вынесения постановления)" . NL . "Я, " . PostOfficer . NL . "(наименование органа, должность, фамилия, собственное имя, отчество (если таковое имеется) лица, вынесшего постановление)," . NL . "рассмотрев дело об административном правонарушении в отношении:" . NL . PostFIO . NL . "(фамилия, собственное имя, отчество (если таковое имеется)" . NL . PostBirth . " г.р., родившегося(шейся) " . PostBirthPlace . "," . NL . "(число, месяц, год рождения)                               (страна, регион, район, населенный пункт)" . NL . "гражданина(ки) " . PostCitizen . ", проживающего(ей) " . PostAddress . "," . NL . "(гражданство)                             (страна, регион, район, населенный пункт, улица, дом, корпус, квартира)" . NL . "работающего(ей) " . PostWork . "," . NL . "(наименование организации)" . NL . "мобильный телефон " . PostPhone . ", образование: " . PostEdu . "," . NL . "личность которого(ой) установлена по паспорту гражданина Республики Беларусь, " . PostDoc . NL . "(идентификационный номер, наименование документа, серия и номер, дата и место выдачи)" . NL . "УСТАНОВИЛ:" . NL . PostFabula . "," . NL . "т.е. совершил(а) правонарушение, ответственность за которое предусмотрена " . FormatArticlesList("PostGui", PostPart, PostArticle, PostExtraArticles, "post") . NL . "Лицу, привлекаемому к административной ответственности, разъяснены его права и обязанности, предусмотренные ст. 4.1 Процессуально-исполнительного кодекса Республики Беларусь об административных правонарушениях (далее – ПИКоАП)." . NL . "В связи с признанием вины в совершении административного правонарушения и согласием на наложение административного взыскания без составления протокола об административном правонарушении, руководствуясь ч. 1 ст. 10.3 ПИКоАП," . NL . "ПОСТАНОВИЛ:" . NL . "1. Подвергнуть " . postIni . " административному взысканию в виде штрафа в размере " . PostPunishment . "." . NL . "2. Разъяснить лицу, подвергнутому взысканию, что в соответствии с ч. 1 ст. 17.2 ПИКоАП штраф должен быть уплачен не позднее одного месяца со дня вступления в законную силу настоящего постановления." . NL . "В случае неуплаты штрафа в сроки, установленные ч. 1 ст. 17.2 ПИКоАП, примененный размер штрафа увеличивается на две базовые величины, а также может быть взыскан принудительно." . NL . "Настоящее постановление вступает в законную силу с момента его вынесения." . NL . "Подпись лица, составившего постановление  ___________________ (" . Familiya . ")" . NL . "                                                     (подпись)" . NL . "Постановление мне объявлено," . NL . "последствия неуплаты штрафа мне разъяснены ________/" . postIni . "/" . NL . "                                             (подпись, фамилия и инициалы лица, привлекаемого к административной ответственности)"
    Return {text: t, num: PostNum, folder: "Постановления", prefix: "Постановление", seed: PostFIO, label: "Постановление"}
}

CopyDocAction:
    d := BuildDocByGui(A_Gui), Clipboard := d.text
    MsgBox, 262208, Скопировано, % d.label . (d.num != "" ? " №" . d.num : "") . " скопирован(а) в буфер обмена!", 2
    Return

SaveDocAction:
    d := BuildDocByGui(A_Gui), p := SaveDocToTxt(d.folder, d.prefix . (d.num != "" ? "_" . d.num : ""), d.seed, d.text)
    MsgBox, 262208, Сохранено, % d.label . (d.num != "" ? " №" . d.num : "") . " сохранен(а) в папку «" . d.folder . "»!`n" . p, 3
    Return

OpenProfileSettings:
    InitDarkGui("ProfileGui", [["Text","x15 y15 w270 h20 cYellow","Личные данные для отыгровок:"],["Text","x15 y45 w270 h20","Звание и фамилия (пр. Капитан Михайлов):"],["Edit","x15 y65 w270 h24 vInputRang",Rang],["Text","x15 y100 w270 h20","Должность (пр. Начальник УГАИ):"],["Edit","x15 y120 w270 h24 vInputDoljnost",Doljnost],["Text","x15 y155 w270 h20","Фамилия для /do (пр. Михайлов):"],["Edit","x15 y175 w270 h24 vInputFamiliya",Familiya],["Button","x15 y215 w130 h32 gSaveProfileSettings","СОХРАНИТЬ"],["Button","x155 y215 w130 h32 gCloseCurrentGui","ОТМЕНА"]])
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
    MsgBox, 262208, Профиль сохранен, % "Данные обновлены!`n`nЗвание: " . Rang . "`nДолжность: " . Doljnost . "`nФамилия: " . Familiya, 3
    Return

OpenBinderSettings:
    SelectedBindIndex := 0
    InitDarkGui("BinderGui", [["Text","x15 y12 w210 h20 cYellow","Список ваших отыгровок:"],["ListBox","x15 y35 w210 h285 vBinderListBox gOnSelectBind AltSubmit"],["Button","x15 y328 w100 h30 gAddNewBindBtn","+ Добавить"],["Button","x125 y328 w100 h30 gDeleteBindBtn","Удалить"],["Button","x15 y366 w210 h28 gResetDefaultBindsBtn","Сбросить на стандартные"],["Text","x240 y12 w340 h20 cYellow","Редактирование выбранной отыгровки:"],["Text","x240 y38 w340 h18","Название (для подсказки Alt+Q):"],["Edit","x240 y58 w340 h24 vBindNameEdit"],["Text","x240 y92 w340 h18","Клавиша активации (нажмите нужную клавишу):"],["Hotkey","x240 y112 w180 h24 vBindHotkeyCtrl"],["Button","x430 y112 w150 h24 gClearBindHotkeyBtn","Очистить клавишу"],["Text","x240 y146 w340 h18","Текст отыгровки (каждая строчка отправится в чат):"],["Font","s9 Norm cWhite","Segoe UI"],["Edit","x240 y166 w340 h154 +VScroll WantReturn vBindTextEdit"],["Font","s8 Norm cSilver","Segoe UI"],["Text","x240 y324 w340 h30","Переменные: {Rang}, {Doljnost}, {Familiya}`nПауза перед Enter: напишите в начале строки (по ум. 200 мс)"],["Font","s9 Bold cWhite","Segoe UI"],["Button","x240 y360 w165 h34 gSaveCurrentBindBtn","СОХРАНИТЬ ИЗМЕНЕНИЯ"],["Button","x415 y360 w165 h34 gCloseCurrentGui","ЗАКРЫТЬ"]])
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
    SelectedBindIndex := BinderListBox, bind := BindsList[SelectedBindIndex]
    for ctrl, val in {BindNameEdit: bind.name, BindHotkeyCtrl: bind.key, BindTextEdit: bind.text}
        GuiControl, BinderGui:, %ctrl%, %val%
    Return

AddNewBindBtn:
    BindsList.Push({name: "Новая отыгровка", key: "", text: "me достал удостоверение из кармана`ndo Удостоверение в руке."})
    SaveAllBindsToIni(), RefreshBinderListBox()
    GuiControl, BinderGui:Choose, BinderListBox, % BindsList.Length()
    GoSub, OnSelectBind
    Return

DeleteBindBtn:
    if (SelectedBindIndex < 1 || SelectedBindIndex > BindsList.Length())
        Return
    MsgBox, 262180, Удаление, % "Удалить отыгровку «" . BindsList[SelectedBindIndex].name . "»?"
    IfMsgBox, No
        Return
    UnregisterAllBinds(), BindsList.RemoveAt(SelectedBindIndex), SaveAllBindsToIni(), LoadAndRegisterBinds(), RefreshBinderListBox()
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
    if (BindHotkeyCtrl != "")
        for idx, b in BindsList
            if (idx != SelectedBindIndex && b.key = BindHotkeyCtrl) {
                MsgBox, 262192, Конфликт клавиш, % "Эта клавиша уже назначена на отыгровку «" . b.name . "»! Сначала очистите её там."
                Return
            }
    UnregisterAllBinds()
    BindsList[SelectedBindIndex] := {name: BindNameEdit, key: BindHotkeyCtrl, text: BindTextEdit}
    SaveAllBindsToIni(), LoadAndRegisterBinds(), SavedIdx := SelectedBindIndex, RefreshBinderListBox()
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
    WriteBindsIni([{name: "Представиться", key: "F1", text: "Здравия желаю" . NL . "{Doljnost} ГУВД по г. Минску" . NL . "{Rang}."}, {name: "Требование остановки", key: "F2", text: "[М]Спереди движущееся авто, остановитесь справа и прижмитесь к обочине."}, {name: "Разбить стекло", key: "F3", text: "me приложив силу, разбил..." . NL . "...стекло авто и, открыв дверь, вытащил гражданина"}, {name: "Подножка", key: "F4", text: "me догнав гражданина, дал тому подножку"}, {name: "Повалить", key: "F5", text: "me разбежавшись накинулся на человека..." . NL . "..., после чего заломал тому руки"}, {name: "Обыск", key: "F6", text: "me достав с пояса перчатки, надел те на руки" . NL . "me прохлопал гражданина напротив, осмотрел его карманы" . NL . "do Что нашел {Familiya} при обыске?"}])
}

SaveAllBindsToIni() {
    Global BindsList
    WriteBindsIni(BindsList)
}

UnregisterAllBinds() {
    Global BindsList
    for _, b in BindsList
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
    TargetText := ""
    for _, b in BindsList
        if (b.key = A_ThisHotkey) {
            TargetText := b.text
            break
        }
    if (TargetText = "")
        Return
    for k, v in {"{Rang}": Rang, "{Doljnost}": Doljnost, "{Familiya}": Familiya}
        TargetText := StrReplace(TargetText, k, v)
    Loop, Parse, TargetText, % Chr(10), % Chr(13)
    {
        if ((Line := A_LoopField) = "")
            continue
        Delay := 200
        if RegExMatch(Line, "^(\d+)(.*)$", m)
            Delay := m1, Line := m2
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
    bgB := DllCall("CreateSolidBrush", "UInt", BgBGR, "Ptr"), hvB := DllCall("CreateSolidBrush", "UInt", HoverBGR, "Ptr")
    if (IsMultiLine) {
        Gui, %GuiName%:Add, Text, x%X% y%Y% w%W% h9 g%Label% hwndPadHwnd
        TextY := Y + 9, TextH := H - 9
        Gui, %GuiName%:Add, Text, x%X% y%TextY% w%W% h%TextH% Center cWhite g%Label% hwndBtnHwnd, %Text%
        BtnMap[BtnHwnd] := {bgBrush: bgB, hoverBrush: hvB, hovered: false, pair: PadHwnd}, BtnMap[PadHwnd] := {bgBrush: bgB, hoverBrush: hvB, hovered: false, pair: BtnHwnd}
    } else {
        Gui, %GuiName%:Add, Text, x%X% y%Y% w%W% h%H% +0x200 Center cWhite g%Label% hwndBtnHwnd, %Text%
        BtnMap[BtnHwnd] := {bgBrush: bgB, hoverBrush: hvB, hovered: false, pair: 0}
    }
}

OnCtlColorStatic(wParam, lParam) {
    Global BtnMap
    if (BtnMap.HasKey(lParam)) {
        DllCall("SetTextColor", "Ptr", wParam, "UInt", 0xFFFFFF), DllCall("SetBkMode", "Ptr", wParam, "Int", 1)
        Return BtnMap[lParam].hovered ? BtnMap[lParam].hoverBrush : BtnMap[lParam].bgBrush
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
    } else
        LastHoveredHwnd := 0
}

SetButtonHover(hwnd, state) {
    Global BtnMap
    if ((btn := BtnMap[hwnd]).hovered = state)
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
    for _, btn in BtnMap
        DllCall("DeleteObject", "Ptr", btn.bgBrush), DllCall("DeleteObject", "Ptr", btn.hoverBrush)
    BtnMap := {}
}

ShowKoap:
ShowUk:
ShowMainArticles:
ShowOsnovaniya:
    CurrentSearchSource := (A_ThisLabel = "ShowKoap") ? KoapText : (A_ThisLabel = "ShowUk") ? UkText : (A_ThisLabel = "ShowOsnovaniya") ? OsnovaniyaText : (SelectedDepartment = "ГАИ" ? MainArticles_GAI : MainArticles_PPSM)
    sTitle := (A_ThisLabel = "ShowKoap") ? "КоАП РБ" : (A_ThisLabel = "ShowUk") ? "УК РБ" : (A_ThisLabel = "ShowOsnovaniya") ? "Основания" : "Основные статьи КоАП/УК " . SelectedDepartment
    InitDarkGui("SearchGui", [["Text","x10 y14","Поиск:"],["Edit","x65 y10 w525 h25 vSearchQuery gFilterSearchText"],["Edit","x10 y45 w580 h445 vSearchOutput ReadOnly +VScroll -WantReturn",CurrentSearchSource]], "+AlwaysOnTop +Resize", "383838", 10, "Norm")
    Gui, Show, w600 h500 NoActivate, %sTitle%
    Return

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
    for _, g in ["SearchGui", "ProfileGui", "BinderGui", "ProtoGui", "DocSelectGui", "DtpGui", "ArrestGui", "PostGui", "OsnovaniyaAlert"]
        Gui, %g%:Destroy
    CleanUpBrushes()
    Return

CloseCurrentGui:
DocSelectGuiGuiClose:
DocSelectGuiGuiEscape:
ArrestGuiGuiClose:
ArrestGuiGuiEscape:
DtpGuiGuiClose:
DtpGuiGuiEscape:
ProtoGuiGuiClose:
ProtoGuiGuiEscape:
PostGuiGuiClose:
PostGuiGuiEscape:
ProfileGuiGuiClose:
ProfileGuiGuiEscape:
BinderGuiGuiClose:
BinderGuiGuiEscape:
SearchGuiGuiClose:
SearchGuiGuiEscape:
    Gui, %A_Gui%:Destroy
    Return

GuiEscape:
GuiClose:
    Gui, 1:Destroy
    CleanUpBrushes()
    Return
