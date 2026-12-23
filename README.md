# noArrowKeys

Arrow keys without moving your hands. Hold Caps Lock and use I, J, K and L.

**[Download it or try the border in your browser](https://wangethan301.github.io/No-Arrow-Keys/)**

| Hold Caps Lock and press | You get |
| --- | --- |
| I | Up |
| J | Left |
| K | Down |
| L | Right |

- You can still combine Shift, Ctrl, Alt and Win with the arrow keys. For instance, Caps Lock + Shift + L will select text to the right.
- Caps Lock + Win + L doesn't work because Windows intercepts that to lock the computer.
- Simply tap Caps Lock to toggle it on or off normally.
- A coloured border will show around your main display when Caps Lock is activated.

## Install

You need Windows 10 or 11, 64-bit. There's no requirement to have AutoHotkey or admin rights.

1. Download [`noArrowKeys-Setup.exe`](https://github.com/WangEthan301/No-Arrow-Keys/releases/latest/download/noArrowKeys-Setup.exe) and open it.
2. Click through it. If you have selected a colour on the [webpage](https://wangethan301.github.io/No-Arrow-Keys/), it will be part of the file name and the app will start in that colour, so don't rename the file. An icon with a white exclamation mark appears near the clock. It may be behind the **^** arrow.

To update, just run the newer installer. Your settings will be retained.

### Windows will probably warn you

None of the files are signed, so neither your browser nor Windows can verify their source.

- Your browser may hold the download back. In Edge, click the three dots beside the download, select **Keep**, then **Show more** and **Keep anyway**.
- Your PC might refuse to run the installer; choose **More info**, and then **Run anyway**.
- Your antivirus might mistakenly block it, though I do not suggest disabling your antivirus for this.
- If Smart App Control is enabled, Windows will refuse to run the installer; I do not suggest disabling it for this either.

The SHA-256 listed on the [release page](https://github.com/WangEthan301/No-Arrow-Keys/releases/latest) allows you to confirm if your file matches the one GitHub created from these sources. It doesn't attest to the file's safety.

### With AutoHotkey instead

If you have [AutoHotkey v2](https://www.autohotkey.com/), you can run the script directly:

1. Download `noArrowKeys.ahk` from the [latest release](https://github.com/WangEthan301/No-Arrow-Keys/releases/latest).
2. Put it in a folder where it can stay, keep its name, then double-click it.

Its icon is a green **H**. To update, save over the file in the same location, using the same filename.

## Settings

Right-click the icon near the clock:

- **Border colour...** takes a colour code such as `#45C992`, or lets you pick a colour.
- **Start with Windows** starts noArrowKeys when you sign in. If you relocate the script, disable and then re-enable this setting.
- **Exit** closes it.

In the script, `BorderThickness` near the top sets how thick the border is.

## Good to know

- It's for Windows only.
- It doesn't work while a program running as administrator is in front, because Windows blocks it there.
- It doesn't work with Japanese keyboards, where the Caps Lock key switches how you type instead.
- Some online games refuse to run while it's open, because their cheat protection looks for AutoHotkey. Exit it before you play.
- Only one instance can run at a time. Launching a new instance will close the existing one.
- Your colour is saved in `%APPDATA%\noArrowKeys\settings.ini`. It isn't sent anywhere.

## Remove it

- **Installed app:** open Windows' **Settings**, choose **Apps**, then find noArrowKeys and uninstall it. This will also remove your colour.
- **Script:** turn off **Start with Windows**, choose **Exit**, then delete the script and the `%APPDATA%\noArrowKeys` folder.

## Make a new release

1. Change `AppVersion` at the top of `noArrowKeys.ahk`, then commit and push it.
2. Push a tag with the same number, e.g. `v1.0.1`. GitHub makes the installer, runs its tests, and creates a draft release.
3. Grab the installer from the draft on the [releases page](https://github.com/WangEthan301/No-Arrow-Keys/releases). Scan it at [virustotal.com](https://www.virustotal.com/) and try it on your PC.
4. Publish the draft. The website will update itself in a few minutes.

## Licence

noArrowKeys uses the [MIT licence](LICENSE). The .exe files also contain AutoHotkey, which uses the [GPL v2](licenses/AutoHotkey.txt). Its source code comes with every release.
