#Requires AutoHotkey v2.0

global CapsNav := false
global CapsUsed := false
global WinHeld := false

global BorderColor := "0x66bb6a"
global BorderThickness := 6    ; at 100% display scaling

A_MenuMaskKey := "vkE8"    ; a key that does nothing, used to keep the Start menu closed
UpdateBorder()
SetTimer UpdateBorder, 250

; ----------------------------
; CAPSLOCK LOGIC
; ----------------------------

*CapsLock:: {
    global CapsNav, CapsUsed, WinHeld
    if CapsNav    ; key repeat, so it's still the same press
        return
    CapsNav := true
    CapsUsed := false

    WinHeld := GetKeyState("LWin") || GetKeyState("RWin")
    if WinHeld    ; hide it from Windows, for the reason given at *LWin below
        Send "{Blind}{vkE8}{LWin Up}{RWin Up}"
}

*CapsLock Up:: {
    global CapsNav := false

    if !CapsUsed {
        SetCapsLockState !GetKeyState("CapsLock", "T")
        UpdateBorder()
    }
}

#HotIf CapsNav

*i::SendArrow("Up")
*j::SendArrow("Left")
*k::SendArrow("Down")
*l::SendArrow("Right")

; Windows locks the PC on Win+L, and a script can't block that shortcut. To keep
; Caps+Win+L from setting it off, the Win key is hidden from Windows while Caps Lock is
; held, and SendArrow adds it to each arrow instead.
*LWin::
*RWin::
{
    global WinHeld := true
}

*LWin Up::
*RWin Up::
{
    global WinHeld := false
}

#HotIf

SendArrow(key)
{
    global CapsUsed := true
    SendInput "{Blind}" (WinHeld ? "#" : "") "{" key "}"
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
    if GetKeyState("CapsLock", "T")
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
