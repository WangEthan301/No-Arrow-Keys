<#
Installs, upgrades and uninstalls noArrowKeys the way a person would, and checks the result.

GitHub runs this on a fresh Windows machine, as a new user without administrator rights.
See .github\workflows\build.yml. Don't run it on your own PC. It clicks and types by itself,
and it ends by removing noArrowKeys and the saved colour.
#>
param(
    [Parameter(Mandatory)] [string]$Setup,       # the installer to test
    [Parameter(Mandatory)] [string]$OldSetup,    # the same installer with a lower version number
    [Parameter(Mandatory)] [string]$Shots        # a folder for the screenshots
)
$ErrorActionPreference = 'Stop'

# ----------------------------
# WINDOWS, BUTTONS AND KEYS
# ----------------------------

Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Accessibility
Add-Type -ReferencedAssemblies Accessibility -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class Win
{
    delegate bool EachWindow(IntPtr window, IntPtr data);
    [DllImport("user32.dll")] static extern bool EnumWindows(EachWindow each, IntPtr data);
    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent, EachWindow each, IntPtr data);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] static extern bool IsWindowEnabled(IntPtr window);
    [DllImport("user32.dll")] static extern IntPtr GetParent(IntPtr window);
    [DllImport("user32.dll")] static extern int GetDlgCtrlID(IntPtr window);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out int process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder text, int size);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr w, StringBuilder l, uint flags, uint ms, out IntPtr result);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr w, string l, uint flags, uint ms, out IntPtr result);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern int GetMenuItemCount(IntPtr menu);
    [DllImport("user32.dll")] static extern int GetMenuItemID(IntPtr menu, int item);
    [DllImport("user32.dll")] static extern uint GetMenuState(IntPtr menu, uint item, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetMenuString(IntPtr menu, uint item, StringBuilder text, int size, uint flags);
    [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] static extern void mouse_event(uint flags, int x, int y, uint data, UIntPtr extra);
    [DllImport("user32.dll")] static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
    [DllImport("user32.dll")] static extern short GetKeyState(int key);
    [DllImport("oleacc.dll")] static extern int AccessibleObjectFromWindow(IntPtr window, uint part, ref Guid type, [MarshalAs(UnmanagedType.IUnknown)] out object found);

    public static string Class(IntPtr window) { var b = new StringBuilder(200); GetClassName(window, b, 200); return b.ToString(); }
    public static string Text(IntPtr window) { var b = new StringBuilder(2000); IntPtr r; SendMessageTimeout(window, 0xD, (IntPtr)2000, b, 2, 1000, out r); return b.ToString(); }
    public static void SetText(IntPtr window, string text) { IntPtr r; SendMessageTimeout(window, 0xC, IntPtr.Zero, text, 2, 1000, out r); }
    public static int Process(IntPtr window) { int p; GetWindowThreadProcessId(window, out p); return p; }
    public static bool Enabled(IntPtr window) { return IsWindowEnabled(window); }

    // Every window, or every control inside a window.
    public static IntPtr[] All(IntPtr parent, bool visibleOnly)
    {
        var found = new List<IntPtr>();
        EachWindow each = (w, d) => { if (!visibleOnly || IsWindowVisible(w)) found.Add(w); return true; };
        if (parent == IntPtr.Zero) EnumWindows(each, IntPtr.Zero); else EnumChildWindows(parent, each, IntPtr.Zero);
        return found.ToArray();
    }

    public static void Post(IntPtr window, uint message, int w, int l) { PostMessage(window, message, (IntPtr)w, (IntPtr)l); }
    public static void Press(IntPtr button) { PostMessage(GetParent(button), 0x111, (IntPtr)(GetDlgCtrlID(button) & 0xFFFF), button); }

    // The first checkbox in the installer's list. Asked the way a screen reader would.
    static Accessibility.IAccessible Box(IntPtr list) { var type = new Guid("618736E0-3C3D-11CF-810C-00AA00389B71"); object found; AccessibleObjectFromWindow(list, 0xFFFFFFFC, ref type, out found); return (Accessibility.IAccessible)found; }
    public static string BoxText(IntPtr list) { return Box(list).get_accName(1); }
    public static bool BoxTicked(IntPtr list) { return (Convert.ToInt32(Box(list).get_accState(1)) & 0x10) != 0; }
    public static void ClickBox(IntPtr list) { IntPtr r; SendMessageTimeout(list, 0x186, IntPtr.Zero, "", 2, 1000, out r); Post(list, 0x100, 0x20, 0x390001); Post(list, 0x101, 0x20, unchecked((int)0xC0390001)); }

    // The items of an open menu: text, number, and whether it's ticked.
    public static string[] Menu(IntPtr popup)
    {
        IntPtr menu; SendMessageTimeout(popup, 0x1E1, IntPtr.Zero, "", 2, 1000, out menu);
        var items = new List<string>();
        for (int i = 0; i < GetMenuItemCount(menu); i++) { var b = new StringBuilder(200); GetMenuString(menu, (uint)i, b, 200, 0x400); items.Add(b + "|" + GetMenuItemID(menu, i) + "|" + ((GetMenuState(menu, (uint)i, 0x400) & 8) != 0)); }
        return items.ToArray();
    }

    public static void Click(int x, int y) { SetCursorPos(x, y); mouse_event(2, 0, 0, 0, UIntPtr.Zero); mouse_event(4, 0, 0, 0, UIntPtr.Zero); }
    public static void Key(byte key, bool down) { keybd_event(key, 0, down ? 0u : 2u, UIntPtr.Zero); }
    public static bool CapsLock() { return (GetKeyState(0x14) & 1) != 0; }
}
'@

function Pause-For($Milliseconds) {
    $end = (Get-Date).AddMilliseconds($Milliseconds)
    do { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 10 } while ((Get-Date) -lt $end)
}

# Waits until the block gives something, and returns it.
function Wait-For([scriptblock]$Block, $Seconds = 15) {
    $end = (Get-Date).AddSeconds($Seconds)
    do { $found = & $Block; if ($found) { return $found }; Pause-For 50 } while ((Get-Date) -lt $end)
}

function Find-Window($Class, $Title, $Parent = [IntPtr]::Zero, [switch]$Hidden) {
    [Win]::All($Parent, !$Hidden) | Where-Object { (!$Class -or [Win]::Class($_) -eq $Class) -and (!$Title -or [Win]::Text($_).Replace('&', '') -eq $Title) } | Select-Object -First 1
}

function Press-Button($Window, $Text) {
    $button = Wait-For { $b = Find-Window '' $Text $Window; if ($b -and [Win]::Enabled($b)) { $b } }
    if (!$button) { Stop-Test "There's no '$Text' button." }
    [Win]::Press($button)
}

function Save-Screenshot($Name) {
    Pause-For 300
    $screen = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $image = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height
    [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)
    $image.Save("$Shots\$Name.png")
}

# Something unexpected happened, so show what's on the screen and stop.
function Stop-Test($Why) {
    Save-Screenshot 'stopped-here'
    foreach ($window in [Win]::All([IntPtr]::Zero, $true)) {
        $texts = @([Win]::All($window, $true) | ForEach-Object { [Win]::Text($_) } | Where-Object { $_ })
        Write-Output "window: $([Win]::Class($window)) '$([Win]::Text($window))' $($texts -join ' / ')" | Out-Host
    }
    throw $Why
}

$script:passed = 0; $script:total = 0
function Check($Name, $Ok, $Details) {
    $script:total++
    if ($Ok) { $script:passed++; Write-Host "PASS  $Name" } else { Write-Host "FAIL  $Name | $Details" }
}

# ----------------------------
# THE APP AND ITS FILES
# ----------------------------

$folder = "$env:LOCALAPPDATA\Programs\noArrowKeys"
$exe = "$folder\noArrowKeys.exe"
$settings = "$env:APPDATA\noArrowKeys\settings.ini"
$startup = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup"
$startMenu = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\noArrowKeys.lnk"
$uninstallKeys = 'Software\Microsoft\Windows\CurrentVersion\Uninstall'
$switches = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'
$shell = New-Object -ComObject WScript.Shell

function Get-App { @(Get-Process noArrowKeys -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) }
function Get-Version { (Get-Item $exe).VersionInfo.ProductVersion }
function Get-Registered { @(Get-ChildItem "HKCU:\$uninstallKeys" -ErrorAction SilentlyContinue | Get-ItemProperty | Where-Object { $_.DisplayName -like '*noArrowKeys*' }) }

# The shortcuts in the Startup folder that open noArrowKeys, as "name > target".
function Get-Shortcuts {
    @(Get-ChildItem "$startup\*.lnk" | ForEach-Object { $link = $shell.CreateShortcut($_.FullName); "$($_.Name) > $($link.TargetPath) $($link.Arguments)".Trim() } | Where-Object { $_ -match 'noArrowKeys' })
}
function Test-OneShortcut { $found = @(Get-Shortcuts); $found.Count -eq 1 -and $found[0] -eq "noArrowKeys.lnk > $exe" }

function Set-WindowsSwitch([byte]$FirstByte) {
    if (!(Test-Path $switches)) { New-Item $switches -Force | Out-Null }
    Set-ItemProperty $switches 'noArrowKeys.lnk' ([byte[]](@($FirstByte) + @(0) * 11)) -Type Binary
}
function Test-WindowsSwitch { $null -ne (Get-ItemProperty $switches -ErrorAction SilentlyContinue).'noArrowKeys.lnk' }

function Get-MainWindow { Wait-For { Find-Window 'AutoHotkey' $exe -Hidden } }

# Opens the tray menu, reads it, and closes it again.
function Get-TrayMenu {
    $main = Get-MainWindow
    [Win]::Post($main, 0x404, 0, 0x205)
    $popup = Wait-For { Find-Window '#32768' }
    if (!$popup) { Stop-Test "The tray menu didn't open." }
    Pause-For 200
    $items = @{}
    foreach ($item in [Win]::Menu($popup)) { $text, $id, $ticked = $item.Split('|'); $items[$text] = @{ Id = [int]$id; Ticked = $ticked -eq 'True' } }
    [Win]::Post($main, 0x1F, 0, 0)
    Wait-For { !(Find-Window '#32768') } | Out-Null
    $items
}
function Test-TrayTick { (Get-TrayMenu)['Start with Windows'].Ticked }
function Select-TrayItem($Text) { [Win]::Post((Get-MainWindow), 0x111, (Get-TrayMenu)[$Text].Id, 0); Pause-For 500 }

function Press-Key([byte]$Key) { [Win]::Key($Key, $true); Pause-For 40; [Win]::Key($Key, $false); Pause-For 120 }
function Get-Border {
    # The colour in the middle of each edge of the screen.
    $size = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $dot = New-Object System.Drawing.Bitmap 1, 1; $pen = [System.Drawing.Graphics]::FromImage($dot)
    foreach ($point in @(($size.Width / 2), 2), @(($size.Width / 2), ($size.Height - 3)), @(2, ($size.Height / 2)), @(($size.Width - 3), ($size.Height / 2))) {
        $pen.CopyFromScreen([int]$point[0], [int]$point[1], 0, 0, $dot.Size); '{0:X6}' -f ($dot.GetPixel(0, 0).ToArgb() -band 0xFFFFFF)
    }
}

# Clicks through the installer. -Startup changes the checkbox first.
# Returns whether the checkbox was ticked when it appeared.
function Install-App($File, $Name, $Startup) {
    $process = Start-Process $File -PassThru
    $wizard = Wait-For { Find-Window 'TWizardForm' } 60
    if (!$wizard) { Stop-Test "The installer didn't open." }
    $list = Wait-For { Find-Window 'TNewCheckListBox' '' $wizard }
    if (!$list) { Stop-Test "The installer has no checkbox." }
    $script:boxText = [Win]::BoxText($list)
    $wasTicked = [Win]::BoxTicked($list)
    if ($null -ne $Startup -and $Startup -ne $wasTicked) {
        [Win]::ClickBox($list)
        if (!(Wait-For { [Win]::BoxTicked($list) -eq $Startup } 3)) { Stop-Test "The checkbox didn't change." }
    }
    Save-Screenshot "$Name-1"
    Press-Button $wizard 'Install'
    if (!(Wait-For { Find-Window '' 'Finish' $wizard } 60)) { Stop-Test "The installer didn't finish." }
    Save-Screenshot "$Name-2"
    Press-Button $wizard 'Finish'
    if (!$process.WaitForExit(20000)) { Stop-Test "The installer didn't close." }
    Wait-For { (Get-App).Count -eq 1 } | Out-Null
    Pause-For 500
    $wasTicked
}

# Runs a program without showing anything, and returns its exit code.
function Invoke-Silently($File) {
    $process = Start-Process $File '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -PassThru
    $null = $process.Handle    # without this, PowerShell forgets the exit code
    if (!$process.WaitForExit(60000)) { Stop-Test "$File didn't finish." }
    Pause-For 500
    $process.ExitCode
}

# The webpage puts the picked colour in the installer's name, and a browser may add a number.
function Get-ColouredSetup($Colour) {
    $file = "$env:TEMP\noArrowKeys-Setup-$Colour (1).exe"
    Copy-Item $Setup $file
    $file
}

function Remove-AppThenUninstall {
    Wait-For { (Get-App).Count -eq 1 } | Out-Null; Get-App | Stop-Process; Pause-For 500; Remove-Item $exe
    Invoke-Silently (Get-Registered)[0].UninstallString.Trim('"') | Out-Null
    Wait-For { !(Test-Path $folder) } | Out-Null; Pause-For 500
}

# ----------------------------
# THE TEST
# ----------------------------

try {
    if ((Test-Path $folder) -or (Test-Path $settings) -or (Get-Registered)) { throw 'noArrowKeys is already on this PC, and this test would remove it.' }
    $version = (Get-Item $Setup).VersionInfo.ProductVersion.Trim()
    $oldVersion = (Get-Item $OldSetup).VersionInfo.ProductVersion.Trim()
    Write-Host "Testing $version, upgraded from $oldVersion, as $(whoami)`n"

    # Windows makes this folder the first time someone signs in. This user never has.
    New-Item $startup -ItemType Directory -Force | Out-Null
    $other = $shell.CreateShortcut("$startup\Another app.lnk"); $other.TargetPath = 'C:\Windows\notepad.exe'; $other.Save()

    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Check 'this user is not an administrator' (!$admin)
    $ahk = @((Get-Command 'AutoHotkey*' -ErrorAction SilentlyContinue)) + @('C:\Program Files\AutoHotkey', "$env:LOCALAPPDATA\Programs\AutoHotkey", 'HKLM:\SOFTWARE\AutoHotkey', 'HKCU:\SOFTWARE\AutoHotkey', 'Registry::HKEY_CLASSES_ROOT\.ahk' | Where-Object { Test-Path $_ })
    Check 'AutoHotkey is not installed' ($ahk.Count -eq 0) $ahk

    Write-Host "`nFresh install"
    $ticked = Install-App $OldSetup 'install'
    Check 'the checkbox says Start with Windows and starts ticked' ($ticked -and $boxText -eq 'Start with Windows') "$boxText $ticked"
    Check 'it installs in the user''s own folder' ((Test-Path $exe) -and (Get-Version) -eq $oldVersion)
    $registered = @(Get-Registered)
    Check 'Windows lists it for this user' ($registered.Count -eq 1 -and $registered[0].DisplayVersion -eq $oldVersion) ($registered | Out-String)
    $machine = @("HKLM:\$uninstallKeys\noArrowKeys_is1", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\noArrowKeys_is1", "$env:ProgramFiles\noArrowKeys", "${env:ProgramFiles(x86)}\noArrowKeys" | Where-Object { Test-Path $_ })
    Check 'nothing is installed for the whole PC' ($machine.Count -eq 0) $machine
    Check 'it is in the Start menu' ((Test-Path $startMenu) -and $shell.CreateShortcut($startMenu).TargetPath -eq $exe)
    Check 'the app opens at the end' ((Get-App).Count -eq 1)
    Check 'there is one startup shortcut, to the installed app' (Test-OneShortcut) (Get-Shortcuts)
    Check 'the tray option is ticked too' (Test-TrayTick)

    Write-Host "`nKeys"
    $form = New-Object System.Windows.Forms.Form -Property @{ Text = 'Keys'; TopMost = $true; StartPosition = 'Manual'; Left = 300; Top = 250; Width = 400; Height = 200 }
    $box = New-Object System.Windows.Forms.TextBox -Property @{ Multiline = $true; Dock = 'Fill'; Text = "abc`r`nabc`r`nabc" }
    $form.Controls.Add($box); $form.Show(); Pause-For 300
    $middle = $box.PointToScreen((New-Object System.Drawing.Point 200, 80)); [Win]::Click($middle.X, $middle.Y); Pause-For 300
    $box.SelectionStart = 6; $box.SelectionLength = 0    # the middle of the middle line
    $caps = [Win]::CapsLock(); $moves = @()
    [Win]::Key(0x14, $true); Pause-For 40
    foreach ($letter in 'I', 'K', 'J', 'L') { Press-Key ([byte][char]$letter); $moves += $box.SelectionStart }
    [Win]::Key(0x14, $false); Pause-For 200
    Check 'Caps Lock with I, K, J and L moves up, down, left and right' ("$moves" -eq '1 6 5 6') "$moves"
    Check 'nothing was typed, and Caps Lock did not change' ($box.Text -eq "abc`r`nabc`r`nabc" -and [Win]::CapsLock() -eq $caps) $box.Text
    $form.Close()

    Write-Host "`nTray menu"
    Select-TrayItem 'Start with Windows'
    Check 'turning it off in the tray removes the installer''s shortcut' ((Get-Shortcuts).Count -eq 0 -and !(Test-TrayTick)) (Get-Shortcuts)
    Select-TrayItem 'Border colour...'
    $window = Wait-For { Find-Window 'AutoHotkeyGUI' 'Border colour' }
    [Win]::SetText((Find-Window 'Edit' '' $window), '#3366FF'); Pause-For 300
    Save-Screenshot 'colour'
    Press-Button $window 'Save'; Pause-For 500
    Check 'a new border colour is saved' ((Get-Content $settings -Raw) -match 'Color=0x3366FF') (Get-Content $settings -Raw)

    Write-Host "`nUpgrade while the app is running, with startup off"
    $before = (Get-App)[0].Id
    $ticked = Install-App $Setup 'upgrade'
    Check 'the checkbox shows that startup is off' (!$ticked)
    $registered = @(Get-Registered)
    Check 'the new version replaced the old one' ((Get-Version) -eq $version -and $registered.Count -eq 1 -and $registered[0].DisplayVersion -eq $version) "$(Get-Version) $($registered | Out-String)"
    Check 'the new version is running, and only once' ((Get-App).Count -eq 1 -and (Get-App)[0].Id -ne $before) (Get-App)
    Check 'startup is still off' ((Get-Shortcuts).Count -eq 0 -and !(Test-TrayTick)) (Get-Shortcuts)
    Check 'the saved colour is still there' ((Get-Content $settings -Raw) -match 'Color=0x3366FF')
    Press-Key 0x14; Pause-For 500
    $border = Get-Border
    Save-Screenshot 'border'
    Check 'tapping Caps Lock turns it on and shows the border in that colour' ([Win]::CapsLock() -ne $caps -and "$border" -eq '3366FF 3366FF 3366FF 3366FF') "$border"
    Press-Key 0x14; Pause-For 500
    Check 'tapping it again turns both off' ([Win]::CapsLock() -eq $caps -and (Get-Border) -notcontains '3366FF') "$(Get-Border)"

    Write-Host "`nOne shortcut, whoever changes it"
    Select-TrayItem 'Start with Windows'
    Check 'turning it on in the tray makes the same shortcut' (Test-OneShortcut) (Get-Shortcuts)
    $made = $shell.CreateShortcut("$startup\My arrow keys.lnk"); $made.TargetPath = 'C:\Tools\noArrowKeys.ahk'; $made.Save()
    $ticked = Install-App (Get-ColouredSetup '00AA55') 'again'
    Check 'the checkbox shows that startup is on' $ticked
    Check 'a colour in the installer''s name does not replace the saved one' ((Get-Content $settings -Raw) -match 'Color=0x3366FF') (Get-Content $settings -Raw)
    Check 'a second, hand-made shortcut is cleaned up' (Test-OneShortcut) (Get-Shortcuts)
    Set-WindowsSwitch 3
    $ticked = Install-App $Setup 'switched-off' $true
    Check 'the checkbox shows when Windows'' own settings turned it off' (!$ticked)
    Check 'ticking it turns it on again' ((Test-OneShortcut) -and !(Test-WindowsSwitch) -and (Test-TrayTick)) (Get-Shortcuts)
    $ticked = Install-App $Setup 'untick' $false
    Check 'unticking it turns the tray option off' ($ticked -and (Get-Shortcuts).Count -eq 0 -and !(Test-TrayTick)) (Get-Shortcuts)

    Write-Host "`nSilent upgrade"
    $before = (Get-App)[0].Id
    $code = Invoke-Silently $Setup
    Check 'it finishes and opens the app again' ($code -eq 0 -and (Wait-For { (Get-App).Count -eq 1 -and (Get-App)[0].Id -ne $before })) "exit code $code"
    Check 'startup is still off, and the colour is still there' ((Get-Shortcuts).Count -eq 0 -and (Get-Content $settings -Raw) -match 'Color=0x3366FF') (Get-Shortcuts)

    Write-Host "`nSigning in"
    Select-TrayItem 'Start with Windows'
    Get-App | Stop-Process; Pause-For 300
    Start-Process "$startup\noArrowKeys.lnk"
    Check 'the startup shortcut opens the app' (Wait-For { (Get-App).Count -eq 1 })

    Write-Host "`nUninstall while the app is running"
    Set-WindowsSwitch 2
    Get-MainWindow | Out-Null
    $command = (Get-Registered)[0].UninstallString.Trim('"')
    Start-Process $command
    $question = Wait-For { Find-Window '' 'noArrowKeys Uninstall' }
    if (!$question) { Stop-Test "The uninstaller didn't ask anything." }
    Save-Screenshot 'uninstall-1'
    Press-Button $question 'Yes'
    $answer = Wait-For { $w = Find-Window '' 'noArrowKeys Uninstall'; if ($w -and (Find-Window '' 'OK' $w)) { $w } } 60
    if (!$answer) { Stop-Test "The uninstaller didn't finish." }
    Save-Screenshot 'uninstall-2'
    Press-Button $answer 'OK'; Pause-For 1500
    Check 'the app is closed' (!(Get-Process noArrowKeys -ErrorAction SilentlyContinue))
    Check 'its folder is gone' (!(Test-Path $folder)) (Get-ChildItem $folder -ErrorAction SilentlyContinue)
    Check 'its startup shortcut is gone, and no other one' ((Get-ChildItem $startup).Name -join ' ' -eq 'Another app.lnk') (Get-ChildItem $startup)
    Check 'Windows'' switch for it is gone' (!(Test-WindowsSwitch))
    Check 'it is gone from the Start menu' (!(Test-Path $startMenu))
    Check 'the saved colour is gone' (!(Test-Path "$env:APPDATA\noArrowKeys"))
    Check 'Windows no longer lists it' ((Get-Registered).Count -eq 0)

    Write-Host "`nA colour picked on the webpage"
    Install-App (Get-ColouredSetup 'ff3b30') 'picked' | Out-Null
    Check 'the installer saves the colour in its name' ((Get-Content $settings -Raw -ErrorAction SilentlyContinue) -match 'Color=0xFF3B30') (Get-Content $settings -Raw -ErrorAction SilentlyContinue)
    Get-TrayMenu | Out-Null    # it answers once it's ready for keys
    $caps = [Win]::CapsLock(); Press-Key 0x14; Pause-For 500
    $border = Get-Border
    Save-Screenshot 'picked-border'
    Check 'the app starts with that colour' ([Win]::CapsLock() -ne $caps -and "$border" -eq 'FF3B30 FF3B30 FF3B30 FF3B30') "$border, Caps Lock was $caps and is $([Win]::CapsLock())"
    Press-Key 0x14; Pause-For 300
    Invoke-Silently (Get-Registered)[0].UninstallString.Trim('"') | Out-Null
    Wait-For { !(Test-Path $folder) } | Out-Null; Pause-For 500
    Invoke-Silently (Get-ColouredSetup 'banana') | Out-Null
    Check 'a name without a colour code is ignored' ((Get-App).Count -eq 1 -and !(Test-Path $settings)) (Get-Content $settings -Raw -ErrorAction SilentlyContinue)
    Invoke-Silently (Get-Registered)[0].UninstallString.Trim('"') | Out-Null
    Wait-For { !(Test-Path $folder) } | Out-Null; Pause-For 500

    Write-Host "`nUninstall after an antivirus deleted the app"
    Invoke-Silently $Setup | Out-Null
    Check 'a new install starts with the default colour and startup on' ((Test-OneShortcut) -and !(Test-Path $settings)) (Get-Shortcuts)
    Remove-AppThenUninstall
    Check 'nothing is left behind' (!(Test-Path $folder) -and (Get-Shortcuts).Count -eq 0 -and (Get-Registered).Count -eq 0) (Get-Shortcuts)
    Invoke-Silently $Setup | Out-Null
    $made = $shell.CreateShortcut("$startup\noArrowKeys.lnk"); $made.TargetPath = 'C:\Tools\noArrowKeys.ahk'; $made.Save()
    Remove-AppThenUninstall
    Check 'the .ahk keeps its own startup shortcut' (!(Test-Path $folder) -and "$(Get-Shortcuts)" -eq 'noArrowKeys.lnk > C:\Tools\noArrowKeys.ahk') (Get-Shortcuts)
}
catch {
    $script:total++
    Write-Host "FAIL  the test stopped | $_`n$($_.ScriptStackTrace)"
}
Write-Host "`n$passed of $total checks passed"
exit [int]($passed -ne $total)
