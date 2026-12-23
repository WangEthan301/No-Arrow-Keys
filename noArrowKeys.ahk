#Requires AutoHotkey v2.0
#SingleInstance Off    ; CloseOtherCopies does this job, for copies in any folder
#DllLoad "wtsapi32"

global AppVersion := "1.0.0"
; The compiler gives the .exe the version from the line above.
;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
;@Ahk2Exe-SetVersion %U_version%
;@Ahk2Exe-SetName noArrowKeys
;@Ahk2Exe-SetDescription noArrowKeys
;@Ahk2Exe-SetCompanyName CheesyintheHead
;@Ahk2Exe-SetCopyright Copyright (c) 2026 CheesyintheHead

; A colour saved from the tray menu is used instead of this one.
global BorderColor := "0x45c992"
global BorderThickness := 6    ; at 100% display scaling

global SettingsFile := A_AppData "\noArrowKeys\settings.ini"
global StartupSwitches := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"

global CapsNav := false
global CapsUsed := false
global HeldLetter := ""    ; the letter being held down as an arrow
global ColorWindow := 0    ; the "Border colour" window, while it's open

if A_Args.Length
    RunCommand(A_Args*)

CloseOtherCopies()
LoadColor()
MakeTrayMenu()
UpdateBorder()
SetTimer UpdateBorder, 250
WatchForLockScreen()

; ----------------------------
; CAPSLOCK LOGIC
; ----------------------------

*CapsLock:: {
    global CapsNav, CapsUsed
    if CapsNav    ; key repeat, so it's still the same press
        return
    CapsNav := true
    CapsUsed := false
}

*CapsLock Up:: {
    global CapsNav := false

    if !CapsUsed {
        SetCapsLockState !GetKeyState("CapsLock", "T")
        UpdateBorder()
    }
}

; The letter that's held down keeps repeating if Caps Lock comes up first. It counts as
; an arrow until it comes up too, so it doesn't type anything.
#HotIf CapsNav || SubStr(ThisHotkey, 2, 4) = HeldLetter

; Key codes, because typing a plain i takes other keys on some keyboards, such as Turkish.
*vk49::SendArrow("Up", ThisHotkey)       ; I
*vk4A::SendArrow("Left", ThisHotkey)     ; J
*vk4B::SendArrow("Down", ThisHotkey)     ; K
*vk4C::SendArrow("Right", ThisHotkey)    ; L

*vk49 Up::
*vk4A Up::
*vk4B Up::
*vk4C Up::
{
    global HeldLetter
    if SubStr(ThisHotkey, 2, 4) = HeldLetter
        HeldLetter := ""
}

#HotIf

SendArrow(arrow, hotkey)
{
    global CapsUsed, HeldLetter
    if !CapsNav
        return
    CapsUsed := true
    HeldLetter := SubStr(hotkey, 2, 4)
    ; Not SendInput. It stops the script from seeing keys for a moment, so letting go of
    ; Caps Lock could be missed and I, J, K and L would stay stuck as arrows.
    SetKeyDelay -1
    SendEvent "{Blind}{" arrow "}"
}

; Scripts can't see keys being released on the lock screen, or in an administrator prompt or
; program. Without this, letting go of Caps Lock there would also leave the letters stuck.
WatchForLockScreen()
{
    OnMessage 0x2B1, (*) => ForgetCapsLock()    ; Windows sends this when the PC locks or unlocks
    DllCall("wtsapi32\WTSRegisterSessionNotification", "ptr", A_ScriptHwnd, "uint", 0)
    SetTimer CheckForAdmin, 250
}

; Waits until you leave, because a few ordinary programs look the same from here, such as
; the KeePassXC password manager, and the arrows do work in those.
CheckForAdmin()
{
    static inAdmin := false
    wasInAdmin := inAdmin
    inAdmin := CapsNav && (AdminPromptShowing() || AdminProgramInFront())
    if wasInAdmin && !inAdmin && CapsNav
        ForgetCapsLock()
}

; Windows doesn't let scripts open the screen that prompts are shown on.
AdminPromptShowing()
{
    if desktop := DllCall("OpenInputDesktop", "uint", 0, "int", false, "uint", 1, "ptr")
        DllCall("CloseDesktop", "ptr", desktop)
    return !desktop
}

; Windows doesn't let scripts look into programs running as administrator either.
AdminProgramInFront()
{
    DllCall("GetWindowThreadProcessId", "ptr", DllCall("GetForegroundWindow", "ptr"), "uint*", &pid := 0)
    if !pid
        return false
    if program := DllCall("OpenProcess", "uint", 0x400, "int", false, "uint", pid, "ptr")
        DllCall("CloseHandle", "ptr", program)
    return !program
}

ForgetCapsLock()
{
    global CapsNav := false
    global CapsUsed := true    ; so letting go later doesn't switch Caps Lock
    global HeldLetter := ""
}

; ----------------------------
; BORDER SYSTEM
; ----------------------------

; Shows, moves or hides the border to match Caps Lock and the main monitor. It runs
; four times a second, so it also follows a new resolution or display scaling, and
; Caps Lock being switched by another program.
UpdateBorder()
{
    static bars := [], drawn := ""

    ; Work in real pixels. Otherwise display scaling would stretch the border.
    old := DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

    want := ""
    if ColorWindow || GetKeyState("CapsLock", "T")
    {
        w := A_ScreenWidth
        h := A_ScreenHeight
        t := Max(1, Round(BorderThickness * MainMonitorScale()))
        want := w " " h " " t " " BorderColor
    }

    if want != drawn
    {
        drawn := want
        if !bars.Length
            bars.Push(MakeGui(), MakeGui(), MakeGui(), MakeGui())

        if want = ""
        {
            for bar in bars
                bar.Hide()
        }
        else
        {
            ShowBar(bars[1], 0, 0, w, t)        ; top
            ShowBar(bars[2], 0, h - t, w, t)    ; bottom
            ShowBar(bars[3], 0, 0, t, h)        ; left
            ShowBar(bars[4], w - t, 0, t, h)    ; right
        }
    }

    ; The taskbar moves in front of the border when it's clicked, so keep moving it back.
    if want != ""
    {
        for bar in bars
            WinMoveTop bar
    }

    DllCall("SetThreadDpiAwarenessContext", "ptr", old, "ptr")
}

MakeGui()
{
    ; E0x20 lets clicks through, but only on a layered window. WinSetTransparent makes it one.
    g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20")
    WinSetTransparent 255, g
    return g
}

ShowBar(bar, x, y, w, h)
{
    bar.BackColor := BorderColor
    bar.Show("NA x" x " y" y " w" w " h" h)
}

; 1.5 means the main monitor is set to 150%.
MainMonitorScale()
{
    monitor := DllCall("MonitorFromPoint", "int64", 0, "uint", 1, "ptr")
    DllCall("Shcore\GetDpiForMonitor", "ptr", monitor, "int", 0, "uint*", &dpi := 96, "uint*", &dpiY := 96)
    return dpi / 96
}

; ----------------------------
; BORDER COLOUR
; ----------------------------

LoadColor()
{
    global BorderColor
    saved := SavedColor()
    if saved != ""
        BorderColor := saved
}

SavedColor()
{
    return ReadColor(IniRead(SettingsFile, "Border", "Color", ""))
}

StoreColor(color)
{
    SplitPath SettingsFile, , &folder
    DirCreate folder
    IniWrite color, SettingsFile, "Border", "Color"
}

; Accepts #45C992, 45c992 or 0x45C992. Returns 0x45C992, or "" if it isn't a colour code.
ReadColor(text)
{
    return RegExMatch(Trim(text), "i)^(#|0x)?([0-9a-f]{6})$", &m) ? "0x" StrUpper(m[2]) : ""
}

; The border stays on while this window is open, as a preview.
ShowColorWindow(*)
{
    global ColorWindow, BorderColor
    if ColorWindow
    {
        ColorWindow.Show()
        return
    }

    before := BorderColor
    ColorWindow := Gui(, "Border colour")
    ColorWindow.SetFont("s9", "Segoe UI")
    ColorWindow.AddText(, "Colour code, such as #45C992:")
    code := ColorWindow.AddEdit("w110", StrReplace(ReadColor(before), "0x", "#"))
    choose := ColorWindow.AddButton("x+8 yp-1 w110", "Choose...")
    save := ColorWindow.AddButton("xm y+16 w110 Default", "Save")
    cancel := ColorWindow.AddButton("x+8 w110", "Cancel")

    code.OnEvent("Change", Preview)
    choose.OnEvent("Click", Pick)
    save.OnEvent("Click", SaveColor)
    cancel.OnEvent("Click", CloseWindow)
    ColorWindow.OnEvent("Close", CloseWindow)
    ColorWindow.OnEvent("Escape", CloseWindow)
    ColorWindow.Show()
    UpdateBorder()

    Preview(*)
    {
        color := ReadColor(code.Value)
        save.Enabled := color != ""
        if color != ""
        {
            BorderColor := color
            UpdateBorder()
        }
    }

    Pick(*)
    {
        color := PickColor(ColorWindow.Hwnd, ReadColor(BorderColor))
        if color != ""
        {
            code.Value := StrReplace(color, "0x", "#")
            Preview()
        }
    }

    SaveColor(*)
    {
        color := ReadColor(code.Value)
        if color = ""
            return
        problem := ""
        try
            StoreColor(color)
        catch as err
            problem := err.Message
        before := color
        CloseWindow()
        if problem != ""
            MsgBox "The colour couldn't be saved, so it will only last until noArrowKeys closes.`n`n" problem, "noArrowKeys", "Icon!"
    }

    CloseWindow(*)
    {
        BorderColor := before
        ColorWindow.Destroy()
        ColorWindow := 0
        UpdateBorder()
    }
}

; Windows' own colour picker. Returns a colour like 0x45C992, or "" if it was cancelled.
PickColor(owner, start)
{
    static custom := Buffer(64, 0)    ; the picker's 16 custom colours
    cc := Buffer(9 * A_PtrSize, 0)    ; CHOOSECOLOR
    NumPut("uint", cc.Size, cc, 0)
    NumPut("ptr", owner, cc, A_PtrSize)
    NumPut("uint", SwapRedBlue(start = "" ? 0 : start), cc, 3 * A_PtrSize)
    NumPut("ptr", custom.Ptr, cc, 4 * A_PtrSize)
    NumPut("uint", 0x3, cc, 5 * A_PtrSize)    ; start on that colour, with the full picker open
    if !DllCall("comdlg32\ChooseColorW", "ptr", cc)
        return ""
    return Format("0x{:06X}", SwapRedBlue(NumGet(cc, 3 * A_PtrSize, "uint")))
}

; Windows stores colours as blue-green-red.
SwapRedBlue(c)
{
    return (c & 0xFF) << 16 | c & 0xFF00 | c >> 16 & 0xFF
}

; ----------------------------
; TRAY MENU AND START WITH WINDOWS
; ----------------------------

MakeTrayMenu()
{
    A_IconTip := "noArrowKeys " AppVersion "`nHold Caps Lock: I J K L are arrow keys"
    A_TrayMenu.Delete()    ; AutoHotkey's own items
    A_TrayMenu.Add("Border colour...", ShowColorWindow)
    A_TrayMenu.Add("Start with Windows", ToggleStartup)
    A_TrayMenu.Add()
    A_TrayMenu.Add("Exit", (*) => ExitApp())
    TickStartup()
    OnMessage(0x404, TrayClick)    ; the tray icon was clicked
}

; Runs just before the menu opens.
TrayClick(wParam, lParam, *)
{
    Critical    ; otherwise Caps Lock's key repeat could undo ForgetCapsLock
    if lParam != 0x205    ; right button released
        return
    ForgetCapsLock()    ; the script can't see it being let go while the menu is open
    TickStartup()       ; Windows' settings can change this too
}

TickStartup()
{
    if StartsWithWindows()
        A_TrayMenu.Check("Start with Windows")
    else
        A_TrayMenu.Uncheck("Start with Windows")
}

ToggleStartup(*)
{
    try
        SetStartup(!StartsWithWindows())
    catch as err
        MsgBox "Start with Windows couldn't be changed.`n`n" err.Message, "noArrowKeys", "Icon!"
    TickStartup()
}

SetStartup(turnOn)
{
    ; Clear every shortcut first, so there can never be two.
    for path in StartupShortcuts()
        FileRecycle path
    if turnOn
    {
        FileCreateShortcut A_ScriptFullPath, A_Startup "\noArrowKeys.lnk", A_ScriptDir
        try RegDelete StartupSwitches, "noArrowKeys.lnk"    ; in case it was switched off in Windows' settings
    }
}

StartsWithWindows()
{
    for path in StartupShortcuts()
    {
        ; Windows' settings can switch a shortcut off without deleting it. An odd first byte means off.
        SplitPath path, &name
        if !("0x" SubStr(RegRead(StartupSwitches, name, "02"), 1, 2) & 1)
            return true
    }
    return false
}

; Every shortcut in the Startup folder that opens noArrowKeys, whatever the shortcut is called.
StartupShortcuts()
{
    found := []
    Loop Files A_Startup "\*.lnk"
    {
        target := "", args := ""
        try FileGetShortcut A_LoopFileFullPath, &target, , &args
        if IsNoArrowKeys(target " " args)
            found.Push(A_LoopFileFullPath)
    }
    return found
}

; True for the .ahk and the .exe, for copies such as "noArrowKeys (1).ahk", and for this
; file even if it was renamed.
IsNoArrowKeys(text)
{
    return text ~= "i)\\noArrowKeys[^\\]*\.(ahk|exe)\b" || InStr(text, A_ScriptFullPath)
}

; ----------------------------
; ONE COPY AT A TIME
; ----------------------------

; The newest copy wins, whether it's the .ahk or the .exe.
CloseOtherCopies()
{
    ; Copies started at the same moment take turns, or they could close each other.
    ; Sleep lets this copy be closed while it waits for its turn.
    turn := DllCall("CreateMutex", "ptr", 0, "int", false, "str", "noArrowKeys is starting", "ptr")
    Loop 250
    {
        if DllCall("WaitForSingleObject", "ptr", turn, "uint", 0) != 0x102    ; 0x102 = not yet
            break
        Sleep 20
    }
    Sleep -1
    closed := CloseCopies(IsNoArrowKeys)
    DllCall("ReleaseMutex", "ptr", turn)
    DllCall("CloseHandle", "ptr", turn)

    if !closed
    {
        MsgBox "Another copy of noArrowKeys is open and Windows won't let this one close it. It may be running as administrator.`n`nClose it from its tray icon, then try again.", "noArrowKeys", "Icon!"
        ExitApp
    }
}

; Closes the other copies whose window title passes the test. The title starts with the
; file's path. Returns false if one of them is still open.
CloseCopies(test)
{
    DetectHiddenWindows true
    allClosed := true
    for id in WinGetList("ahk_class AutoHotkey")
    {
        try
        {
            if id = A_ScriptHwnd || !test(WinGetTitle(id))
                continue
            pid := WinGetPID(id)
            WinClose id, , 2
            if WinExist(id)
                ProcessClose pid
            if ProcessWaitClose(pid, 1)    ; still there after a second
                allClosed := false
        }
    }
    return allClosed
}

; ----------------------------
; COMMANDS FOR THE INSTALLER
; ----------------------------

; The installer and uninstaller run the app with one of these instead of having their own
; code for it, so they always agree with the tray menu. The app does that one job and
; closes again. Its exit code is the answer.
RunCommand(command, value := "", *)
{
    thisFile := title => InStr(title, A_ScriptFullPath) = 1
    answer := 0
    try
    {
        switch command
        {
            case "/starts-with-windows":    ; 1 = yes, 0 = no
                answer := StartsWithWindows()
            case "/startup-on":
                SetStartup(true)
            case "/startup-off":
                SetStartup(false)
            case "/colour":    ; the colour picked on the webpage. A saved one stays.
                color := ReadColor(value)
                if color = ""
                    throw ValueError("Not a colour code")
                if SavedColor() = ""
                    StoreColor(color)
            case "/close":    ; 1 = it's still open
                answer := !CloseCopies(thisFile)
            case "/uninstall":
                CloseCopies(thisFile)
                RemoveOwnShortcuts()
            default:
                return    ; not a command, so open as usual
        }
    }
    catch
        answer := 2    ; it didn't work
    ExitApp answer
}

; Another copy, such as the .ahk, keeps its shortcut when this one is uninstalled.
RemoveOwnShortcuts()
{
    for path in StartupShortcuts()
    {
        FileGetShortcut path, &target
        if target = A_ScriptFullPath
            FileDelete path
    }
    if !FileExist(A_Startup "\noArrowKeys.lnk")
        try RegDelete StartupSwitches, "noArrowKeys.lnk"
}
