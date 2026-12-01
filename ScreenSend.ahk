; ScreenSend — choose where new windows open, and send any window
; (fullscreen games included) to any screen with one hotkey.
; https://github.com/EggsMachina/ScreenSend
;
; Requires AutoHotkey v2.0 (or use the compiled ScreenSend.exe).

#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
Persistent

;@Ahk2Exe-SetName ScreenSend
;@Ahk2Exe-SetDescription ScreenSend - send windows to any screen
;@Ahk2Exe-SetVersion 1.0.1

global APP_NAME := "ScreenSend"
global APP_VERSION := "1.0.1"
global TASK_NAME := "ScreenSend"
global INI := A_ScriptDir "\ScreenSend.ini"

; open-on mode: "remember" (Windows default), "main", "second"
global OpenOn := IniRead(INI, "Settings", "OpenOn", "remember")
if !(OpenOn = "remember" || OpenOn = "main" || OpenOn = "second")
    OpenOn := "remember"

; ScreenSend --list-screens [file]  → describe screens (for troubleshooting)
if A_Args.Length && A_Args[1] = "--list-screens" {
    txt := ""
    for s in GetScreens()
        txt .= "Screen " s.num (s.primary ? " (main)" : "") "  " s.name
            . "  " (s.R - s.L) "x" (s.B - s.T) " at " s.L "," s.T "`n"
    if A_Args.Length >= 2 {
        try FileDelete(A_Args[2])
        FileAppend(txt, A_Args[2])
    } else
        MsgBox(txt, APP_NAME " screens")
    ExitApp()
}

BuildTrayMenu()
A_IconHidden := false
A_IconTip := APP_NAME " " APP_VERSION

; ── Watch for newly created windows ─────────────────────────────────────
DllCall("RegisterShellHookWindow", "Ptr", A_ScriptHwnd)
OnMessage(DllCall("RegisterWindowMessage", "Str", "SHELLHOOK", "UInt"), OnShellMessage)

; ── Hotkeys ─────────────────────────────────────────────────────────────
; Ctrl+Alt+Shift+1..9  send the active window to that screen
; Ctrl+Alt+Shift+0     show screen numbers
; Ctrl+Alt+C           center the active window on its current screen
Loop 9
    Hotkey("^!+" A_Index, SendActiveTo.Bind(A_Index))
Hotkey("^!+0", (*) => IdentifyScreens())
Hotkey("^!c", (*) => CenterActive())

if !FileExist(INI) {
    IniWrite(OpenOn, INI, "Settings", "OpenOn")
    TrayTip("Right-click the tray icon to choose where new windows open.`n"
        . "Ctrl+Alt+Shift+[number] sends a window to that screen.", APP_NAME " is running")
}

; ════════════════════════════════════════════════════════════════════════
; Screen numbering
; Matches the numbers in Windows Settings > System > Display
; (the same numbers "Identify" shows there).
; ════════════════════════════════════════════════════════════════════════

; Returns an array of screens in Windows Settings order:
; [{num, handle, L, T, R, B, wL, wT, wR, wB, primary}]
GetScreens() {
    screens := []
    ; Map GDI device names (\\.\DISPLAYn) -> Settings number
    settingsNum := GetSettingsNumbers()
    Loop MonitorGetCount() {
        idx := A_Index
        MonitorGet(idx, &L, &T, &R, &B)
        MonitorGetWorkArea(idx, &wL, &wT, &wR, &wB)
        name := MonitorGetName(idx)
        num := settingsNum.Has(name) ? settingsNum[name] : 0
        screens.Push({num: num, name: name, L: L, T: T, R: R, B: B
            , wL: wL, wT: wT, wR: wR, wB: wB, primary: idx = MonitorGetPrimary()})
    }
    ; Any screen we couldn't number gets the next free number, left to right
    used := Map()
    for s in screens
        if s.num
            used[s.num] := true
    SortBy(screens, (a, b) => a.L - b.L)
    for s in screens
        if !s.num {
            n := 1
            while used.Has(n)
                n++
            s.num := n, used[n] := true
        }
    SortBy(screens, (a, b) => a.num - b.num)
    return screens
}

; Windows Settings numbers displays in the order of the display paths
; returned by QueryDisplayConfig (target ID order). We read each active
; path's source device name and number them by sorted target ID.
GetSettingsNumbers() {
    result := Map()
    static QDC_ONLY_ACTIVE_PATHS := 2
    pathCount := 0, modeCount := 0
    if DllCall("GetDisplayConfigBufferSizes", "UInt", QDC_ONLY_ACTIVE_PATHS
        , "UInt*", &pathCount, "UInt*", &modeCount) != 0
        return result
    paths := Buffer(pathCount * 72, 0)
    modes := Buffer(modeCount * 64, 0)
    if DllCall("QueryDisplayConfig", "UInt", QDC_ONLY_ACTIVE_PATHS
        , "UInt*", &pathCount, "Ptr", paths, "UInt*", &modeCount, "Ptr", modes, "Ptr", 0) != 0
        return result
    list := []
    Loop pathCount {
        p := paths.Ptr + (A_Index - 1) * 72
        ; DISPLAYCONFIG_PATH_SOURCE_INFO: adapterId(8) id(4) modeInfoIdx(4) statusFlags(4) = 20
        srcAdapterLo := NumGet(p, 0, "UInt"), srcAdapterHi := NumGet(p, 4, "Int")
        srcId := NumGet(p, 8, "UInt")
        ; DISPLAYCONFIG_PATH_TARGET_INFO starts at 20: adapterId(8) id(4)
        tgtId := NumGet(p, 28, "UInt")
        ; DISPLAYCONFIG_SOURCE_DEVICE_NAME: header(20) + viewGdiDeviceName WCHAR[32]
        req := Buffer(20 + 64, 0)
        NumPut("Int", 1, req, 0)          ; DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME
        NumPut("UInt", 84, req, 4)        ; size
        NumPut("UInt", srcAdapterLo, req, 8)
        NumPut("Int", srcAdapterHi, req, 12)
        NumPut("UInt", srcId, req, 16)
        if DllCall("DisplayConfigGetDeviceInfo", "Ptr", req) != 0
            continue
        gdi := StrGet(req.Ptr + 20, 32, "UTF-16")
        list.Push({gdi: gdi, tgt: tgtId, adapter: srcAdapterLo})
    }
    SortBy(list, (a, b) => (a.adapter != b.adapter) ? (a.adapter < b.adapter ? -1 : 1) : (a.tgt < b.tgt ? -1 : a.tgt > b.tgt ? 1 : 0))
    for i, item in list
        if !result.Has(item.gdi)
            result[item.gdi] := i
    return result
}

SortBy(arr, cmp) {  ; simple insertion sort (few screens)
    Loop arr.Length - 1 {
        i := A_Index + 1, item := arr[i], j := i - 1
        while j >= 1 && cmp(arr[j], item) > 0 {
            arr[j + 1] := arr[j], j--
        }
        arr[j + 1] := item
    }
}

ScreenByNum(screens, n) {
    for s in screens
        if s.num = n
            return s
    return 0
}

PrimaryScreen(screens) {
    for s in screens
        if s.primary
            return s
    return screens[1]
}

; The "second monitor": the lowest-numbered screen that isn't the main one.
SecondScreen(screens) {
    for s in screens
        if !s.primary
            return s
    return 0
}

ScreenAt(screens, x, y) {
    for s in screens
        if (x >= s.L && x < s.R && y >= s.T && y < s.B)
            return s
    return PrimaryScreen(screens)
}

; ════════════════════════════════════════════════════════════════════════
; Moving windows
; ════════════════════════════════════════════════════════════════════════

IsMovable(hwnd) {
    if !hwnd || !WinExist("ahk_id " hwnd)
        return false
    try {
        if WinGetPID(hwnd) = DllCall("GetCurrentProcessId")
            return false
        cls := WinGetClass(hwnd)
        for c in ["Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd"]
            if cls = c
                return false
        return true
    }
    return false
}

; Put a window on a screen. Fullscreen windows fill it; others keep their
; size and are centered in its work area.
PlaceOn(hwnd, target, screens) {
    state := WinGetMinMax(hwnd)
    if state = -1
        return
    if state = 1
        WinRestore(hwnd)
    WinGetPos(&x, &y, &w, &h, hwnd)
    cur := ScreenAt(screens, x + w // 2, y + h // 2)
    if (w >= cur.R - cur.L && h >= cur.B - cur.T) {
        WinMove(target.L, target.T, target.R - target.L, target.B - target.T, hwnd)
    } else {
        w := Min(w, target.wR - target.wL), h := Min(h, target.wB - target.wT)
        WinMove(target.wL + (target.wR - target.wL - w) // 2
            , target.wT + (target.wB - target.wT - h) // 2, w, h, hwnd)
    }
    if state = 1
        WinMaximize(hwnd)
}

SendActiveTo(n, *) {
    hwnd := WinExist("A")
    if !IsMovable(hwnd)
        return
    screens := GetScreens()
    target := ScreenByNum(screens, n)
    if !target {
        ToolTip("No screen " n), SetTimer(() => ToolTip(), -1200)
        return
    }
    try PlaceOn(hwnd, target, screens)
}

CenterActive() {
    hwnd := WinExist("A")
    if !IsMovable(hwnd)
        return
    screens := GetScreens()
    try {
        WinGetPos(&x, &y, &w, &h, hwnd)
        s := ScreenAt(screens, x + w // 2, y + h // 2)
        w := Min(w, s.wR - s.wL), h := Min(h, s.wB - s.wT)
        WinMove(s.wL + (s.wR - s.wL - w) // 2, s.wT + (s.wB - s.wT - h) // 2, w, h, hwnd)
    }
}

; ── New windows ─────────────────────────────────────────────────────────
; Only reacts when a window is first created; dragging a window later is
; never touched.
OnShellMessage(wParam, lParam, *) {
    if (wParam != 1 || OpenOn = "remember")  ; 1 = HSHELL_WINDOWCREATED
        return
    hwnd := lParam
    ; Apps often restore their saved position a moment after creation, and
    ; slow-starting apps can take a few seconds. Keep checking for ~3 s.
    for delay in [250, 800, 1600, 3000]
        SetTimer(PlaceNewWindow.Bind(hwnd), -delay)
}

PlaceNewWindow(hwnd) {
    static userTook := Map()
    if OpenOn = "remember" || !IsMovable(hwnd)
        return
    ; Once the user grabs the window with the mouse, leave it alone.
    if userTook.Has(hwnd)
        return
    if GetKeyState("LButton", "P") {
        userTook[hwnd] := true
        SetTimer(() => userTook.Delete(hwnd), -4000)
        return
    }
    if !DllCall("IsWindowVisible", "Ptr", hwnd)
        return
    try {
        WinGetPos(&x, &y, &w, &h, hwnd)
        if (w < 50 || h < 50)
            return
        screens := GetScreens()
        target := OpenOn = "second" ? SecondScreen(screens) : PrimaryScreen(screens)
        if !target  ; only one screen connected
            target := PrimaryScreen(screens)
        cur := ScreenAt(screens, x + w // 2, y + h // 2)
        if cur.name = target.name
            return
        PlaceOn(hwnd, target, screens)
    }
}

; ════════════════════════════════════════════════════════════════════════
; Identify screens
; ════════════════════════════════════════════════════════════════════════

IdentifyScreens() {
    static guis := []
    for g in guis
        try g.Destroy()
    guis := []
    for s in GetScreens() {
        g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")  ; click-through
        g.BackColor := "202020"
        g.SetFont("s96 bold cFFFFFF", "Segoe UI")
        g.AddText("Center w260", s.num)
        g.SetFont("s12 norm cBBBBBB")
        g.AddText("Center w260", s.primary ? "main" : "Ctrl+Alt+Shift+" s.num)
        g.Show("NoActivate Hide")
        g.GetPos(,, &gw, &gh)
        g.Show("NoActivate x" (s.L + 40) " y" (s.B - gh - 80))
        guis.Push(g)
    }
    SetTimer(() => (IdentifyClear(guis)), -2500)
}

IdentifyClear(guis) {
    for g in guis
        try g.Destroy()
}

; ════════════════════════════════════════════════════════════════════════
; Tray menu
; ════════════════════════════════════════════════════════════════════════

BuildTrayMenu() {
    m := A_TrayMenu
    m.Delete()
    m.Add(APP_NAME " " APP_VERSION, (*) => 0), m.Disable(APP_NAME " " APP_VERSION)
    m.Add()
    m.Add("New windows open on:", (*) => 0), m.Disable("New windows open on:")
    m.Add("    Main monitor", (*) => SetOpenOn("main"), "Radio")
    m.Add("    Second monitor", (*) => SetOpenOn("second"), "Radio")
    m.Add("    Wherever Windows remembers", (*) => SetOpenOn("remember"), "Radio")
    m.Add()
    m.Add("Identify screens`tCtrl+Alt+Shift+0", (*) => IdentifyScreens())
    m.Add("Hotkeys...", (*) => ShowHotkeys())
    m.Add()
    m.Add("Start with Windows", (*) => ToggleStartup())
    if !A_IsAdmin
        m.Add("Run as administrator (needed for admin apps)", (*) => RelaunchAsAdmin())
    m.Add()
    m.Add("Exit", (*) => ExitApp())
    RefreshTrayMenu()
}

RefreshTrayMenu() {
    m := A_TrayMenu
    for mode, label in Map("main", "    Main monitor", "second", "    Second monitor"
        , "remember", "    Wherever Windows remembers")
        (OpenOn = mode) ? m.Check(label) : m.Uncheck(label)
    StartupEnabled() ? m.Check("Start with Windows") : m.Uncheck("Start with Windows")
}

SetOpenOn(mode) {
    global OpenOn := mode
    IniWrite(mode, INI, "Settings", "OpenOn")
    RefreshTrayMenu()
}

ShowHotkeys() {
    MsgBox(
        "Ctrl+Alt+Shift+1 ... 9`tSend the active window to that screen`n"
        . "`t`t(numbers match Windows Settings > Display)`n"
        . "Ctrl+Alt+Shift+0`tShow screen numbers`n"
        . "Ctrl+Alt+C`t`tCenter the active window`n`n"
        . "Exclusive-fullscreen games can't be moved: press Alt+Enter,`n"
        . "send the window, then Alt+Enter again.",
        APP_NAME " hotkeys", "Iconi")
}

; ── Startup (scheduled task, so it can run with admin rights silently) ──
StartupEnabled() {
    return RunWait(A_ComSpec ' /c schtasks /Query /TN "' TASK_NAME '" >nul 2>&1',, "Hide") = 0
}

LaunchCommand(&exe, &args) {
    if A_IsCompiled {
        exe := A_ScriptFullPath, args := ""
    } else {
        exe := A_AhkPath, args := '"' A_ScriptFullPath '"'
    }
}

ToggleStartup() {
    if StartupEnabled() {
        ps := "Unregister-ScheduledTask -TaskName '" TASK_NAME "' -Confirm:$false"
    } else {
        LaunchCommand(&exe, &args)
        ps := '$u = "$env:USERDOMAIN\$env:USERNAME"; '
            . "$a = New-ScheduledTaskAction -Execute '" exe "'"
            . (args ? " -Argument '" args "'" : "") "; "
            . "$t = New-ScheduledTaskTrigger -AtLogOn -User $u; "
            . "$p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel Highest; "
            . "$s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries "
            . "-ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew; "
            . "Register-ScheduledTask -TaskName '" TASK_NAME "' -Action $a -Trigger $t -Principal $p -Settings $s -Force"
    }
    try RunWait('*RunAs powershell.exe -NoProfile -WindowStyle Hidden -EncodedCommand ' EncodePS(ps),, "Hide")
    RefreshTrayMenu()
}

EncodePS(script) {
    buf := Buffer(StrPut(script, "UTF-16"))
    StrPut(script, buf, "UTF-16")
    size := buf.Size - 2
    DllCall("Crypt32\CryptBinaryToString", "Ptr", buf, "UInt", size, "UInt", 0x40000001, "Ptr", 0, "UInt*", &chars := 0)
    out := Buffer(chars * 2)
    DllCall("Crypt32\CryptBinaryToString", "Ptr", buf, "UInt", size, "UInt", 0x40000001, "Ptr", out, "UInt*", &chars)
    return StrGet(out, "UTF-16")
}

RelaunchAsAdmin() {
    LaunchCommand(&exe, &args)
    try {
        Run('*RunAs "' exe '" /restart ' args)
        ExitApp()
    }
}
