# noArrowKeys

Arrow keys without moving your hands. Hold Caps Lock and use I, J, K and L.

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

You need Windows 10 or 11 and [AutoHotkey v2](https://www.autohotkey.com/).

1. Download `noArrowKeys.ahk` from the [latest release](../../releases/latest).
2. Put it in a folder where it can stay, keep its name, then double-click it.

A green **H** icon appears near the clock. It may be behind the **^** arrow.

## Settings

Right-click the green **H** icon:

- **Border colour...** takes a colour code such as `#66BB6A`, or lets you pick a colour.
- **Start with Windows** starts noArrowKeys when you sign in. If you move the file later, turn this off and on again.
- **Exit** closes it.

The border's thickness is set by `BorderThickness` at the top of the script.

## Good to know

- It's for Windows only.
- It doesn't work while a program running as administrator is in front, because Windows blocks it there.
- It doesn't work with Japanese keyboards, where the Caps Lock key switches how you type instead.
- Only one copy runs at a time. Starting another copy closes the first.
- Your colour is saved in `%APPDATA%\noArrowKeys\settings.ini`. It isn't sent anywhere.

## Remove it

Turn off **Start with Windows**, choose **Exit**, then delete the script and the `%APPDATA%\noArrowKeys` folder.

## Licence

[MIT](LICENSE)
