#Requires AutoHotkey v2.0

global CapsNav := false
global CapsUsed := false

global BorderColor := "0x66bb6a"
global BorderThickness := 6

global BorderTop := 0
global BorderBottom := 0
global BorderLeft := 0
global BorderRight := 0

; ----------------------------
; CAPSLOCK LOGIC
; ----------------------------

*CapsLock:: {
    global CapsNav, CapsUsed
    CapsNav := true
    CapsUsed := false
    return
}

*CapsLock Up:: {
    global CapsNav, CapsUsed
    CapsNav := false

    if !CapsUsed {
        SetCapsLockState !GetKeyState("CapsLock", "T")
        ShowCapsBorder(GetKeyState("CapsLock", "T"))
    }
}

#HotIf CapsNav

*j::
{
    global CapsUsed
    CapsUsed := true
    SendInput "{Blind}{Left}"
}

*l::
{
    global CapsUsed
    CapsUsed := true
    SendInput "{Blind}{Right}"
}

*i::
{
    global CapsUsed
    CapsUsed := true
    SendInput "{Blind}{Up}"
}

*k::
{
    global CapsUsed
    CapsUsed := true
    SendInput "{Blind}{Down}"
}

#HotIf

; ----------------------------
; BORDER SYSTEM
; ----------------------------

MakeGui()
{
    global BorderColor

    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")
    g.BackColor := BorderColor
    return g
}

ShowCapsBorder(on)
{
    global BorderTop, BorderBottom, BorderLeft, BorderRight
    global BorderThickness

    if on
    {
        if !BorderTop
        {
            BorderTop := MakeGui()
            BorderTop.Show("x0 y0 w" A_ScreenWidth " h" BorderThickness " NA")

            BorderBottom := MakeGui()
            BorderBottom.Show("x0 y" (A_ScreenHeight - BorderThickness) " w" A_ScreenWidth " h" BorderThickness " NA")

            BorderLeft := MakeGui()
            BorderLeft.Show("x0 y0 w" BorderThickness " h" A_ScreenHeight " NA")

            BorderRight := MakeGui()
            BorderRight.Show("x" (A_ScreenWidth - BorderThickness) " y0 w" BorderThickness " h" A_ScreenHeight " NA")
        }
        else
        {
		BorderTop.Show("NA")
		BorderBottom.Show("NA")
		BorderLeft.Show("NA")
		BorderRight.Show("NA")
        }
    }
    else
    {
        if BorderTop
        {
            BorderTop.Hide()
            BorderBottom.Hide()
            BorderLeft.Hide()
            BorderRight.Hide()
        }
    }
}