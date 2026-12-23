# noArrowKeys

Arrow keys without moving your hands. Hold Caps Lock and use I, J, K and L.

**[Download it or try the border in your browser](https://wangethan301.github.io/No-Arrow-Keys/)**

| Hold Caps Lock and press | You get |
| --- | --- |
| I | Up |
| J | Left |
| K | Down |
| L | Right |

- Shift, Ctrl, Alt and Win still combine with the arrows. For example, Caps Lock + Shift + L selects text to the right.
- The one exception is Caps Lock + Win + L. It locks the PC, because Windows reserves Win + L.
- Tap Caps Lock on its own to turn it on or off as usual.
- A coloured border surrounds your main monitor while Caps Lock is on.

## Install

You need Windows 10 or 11 (64-bit). You don't need AutoHotkey or an administrator.

1. Download [`noArrowKeys-Setup.exe`](https://github.com/WangEthan301/No-Arrow-Keys/releases/latest/download/noArrowKeys-Setup.exe) and open it.
2. Click through it. If you picked a colour on the [webpage](https://wangethan301.github.io/No-Arrow-Keys/), it's in the file's name and the app starts with it, so don't rename the file first. An icon with a white exclamation mark appears near the clock. It may be behind the **^** arrow.

To update, open the newer installer. It keeps your colour.

### Windows will probably warn you

The files aren't signed, so Windows and your browser don't know who made them.

- Your browser may hold the download back. In Edge, choose the three dots next to it, then **Keep**, **Show more** and **Keep anyway**.
- Windows may stop the installer from opening. Choose **More info**, then **Run anyway**.
- An antivirus program may block the app by mistake. I don't recommend turning yours off for this.
- If Smart App Control is on, Windows blocks the installer completely. I don't recommend turning that off either.

The SHA-256 on the [release page](https://github.com/WangEthan301/No-Arrow-Keys/releases/latest) shows whether your file is the one GitHub built from this code. It doesn't prove that the file is safe.

### With AutoHotkey instead

If you use [AutoHotkey v2](https://www.autohotkey.com/), you can run the script itself:

1. Download `noArrowKeys.ahk` from the [latest release](https://github.com/WangEthan301/No-Arrow-Keys/releases/latest).
2. Put it in a folder where it can stay, keep its name, then double-click it.

Its icon is a green **H**. To update, replace the old file with the new one, in the same folder and with the same name.

## Settings

Right-click the icon near the clock:

- **Border colour...** takes a colour code such as `#45C992`, or lets you pick a colour.
- **Start with Windows** starts noArrowKeys when you sign in. If you move the script later, turn this off and on again.
- **Exit** closes it.

In the script, `BorderThickness` near the top sets how thick the border is.

## Good to know

- It's for Windows only.
- It doesn't work while a program running as administrator is in front, because Windows blocks it there.
- It doesn't work with Japanese keyboards, where the Caps Lock key switches how you type instead.
- Some online games refuse to run while it's open, because their cheat protection looks for AutoHotkey. Exit it before you play.
- Only one copy runs at a time. Starting another copy closes the first.
- Your colour is saved in `%APPDATA%\noArrowKeys\settings.ini`. It isn't sent anywhere.

## Remove it

- **Installed app:** open Windows' **Settings**, choose **Apps**, then find noArrowKeys and uninstall it. This also deletes your colour.
- **Script:** turn off **Start with Windows**, choose **Exit**, then delete the script and the `%APPDATA%\noArrowKeys` folder.

## Make a new release

1. Change `AppVersion` at the top of `noArrowKeys.ahk`, then commit and push it.
2. Push a tag with the same number, such as `v1.0.1`. GitHub builds the installer, tests it and makes a draft release.
3. Download the installer from the draft on the [releases page](https://github.com/WangEthan301/No-Arrow-Keys/releases). Scan it at [virustotal.com](https://www.virustotal.com/) and try it on your PC.
4. Publish the draft. The webpage updates itself a few minutes later.

## Licence

noArrowKeys uses the [MIT licence](LICENSE). The .exe files also contain AutoHotkey, which uses the [GPL v2](licenses/AutoHotkey.txt). Its source code comes with every release.
