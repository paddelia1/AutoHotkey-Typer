# AutoHotkey-Typer - free text expander for Windows

**Type a short abbreviation or press a hotkey, and your text appears: email
addresses, signatures, SQL snippets, URLs, even encrypted passwords.**

Free and open source. One portable `.exe`: no installer, no account, no
libraries. AutoHotkey is not needed for text and secret snippets; optional
action snippets require an installed AutoHotkey v2 runtime.

**Version 1.6** - [**Download AHK-Typer.exe**](https://github.com/paddelia1/AutoHotkey-Typer/releases/latest)
| [Quick start](#quick-start) | [Examples](docs/examples.md) | [Security](docs/setup-and-security.md)

<!-- SCREENSHOT: save a GIF as docs/images/demo.gif, then replace this comment with:
![Typing ;em in AutoHotkey-Typer expands to a full email address](docs/images/demo.gif)
-->

| You do this | It types |
|---|---|
| Type `;em` | Your email address |
| Press Ctrl + Alt + Shift + S | Your signature |
| Press one hotkey in your VPN client | Username, Tab, password, Enter |

Passwords are encrypted with Windows DPAPI and decrypted only at the moment
they are typed. Text and secret snippets never use the clipboard.

Written in AutoHotkey v2. I use it, and the scripts it grew from, 20 to 30
times a day.

## Features

- Snippets triggered by a **hotkey** (for example Ctrl + Alt + Shift + S)
  or a **hotstring** (type `;em` and it becomes your email address)
- **Actions**: run AutoHotkey v2 code from the same trigger editor when an
  AutoHotkey v2 runtime is detected
- **Encrypted secrets** with Windows DPAPI - only your Windows account on
  your PC can decrypt them. Added from the tray menu, never typed into the
  file by hand
- Secrets are decrypted only at the moment they are typed
- **Optional secret lock**: after you have been away, the next secret asks
  for your PIN once - never while you are working, never after unlocking
  Windows, never for plain snippets
- **Login sequences**: one hotkey types username, Tab, password and Enter -
  for VPN clients, web logins, database tools
- One-page **Add / edit snippet** window for plain text, actions, and secrets: hotkey
  builder with Ctrl / Alt / Shift / Win checkboxes, live notation and
  conflict verdict, window picker, Delete. No need to edit the file by hand
- **Password generator** built into the secret window: passwords (8 - 64
  characters) or passphrases from the 7,772-word EFF list, using the
  Windows cryptographic random generator. Defaults are rated **Strong** or
  better, and the result goes straight into the encrypted secret
- Snippets can be limited to one or more programs or windows
- **Shortcut checker**: hotkeys that would break Windows are refused;
  hotkeys that clash with common shortcuts (Ctrl+T, Ctrl+C, AltGr...) are
  reported
- **Works on the first start**: your snippet file is created with example
  snippets to try right away; remove them in one click when you are ready
- Plain text is typed exactly as written (no AutoHotkey escaping); actions
  run separately and may use the clipboard or network as their code specifies
- Duplicate and invalid triggers are reported at startup, not silently ignored
- Tray menu: Add / edit snippet (also on double-click), Snippet file
  (edit, open folder, remove example snippets), Reload, Suspend, About,
  Exit. Red tray icon, grey while suspended
- Snippet file stored in `%AppData%\AutoHotkey-Typer`, outside OneDrive and
  git folders, with a warning if it ends up in a synced folder

## Download and verify

1. Open the [latest release](https://github.com/paddelia1/AutoHotkey-Typer/releases/latest) and download **AHK-Typer.exe**.
2. Check the file: the release notes list its **SHA-256** (also attached as
   `AHK-Typer.exe.sha256`). In PowerShell, in the download folder:

   ```powershell
   (Get-FileHash .\AHK-Typer.exe -Algorithm SHA256).Hash
   ```

   The result must match the release notes (upper or lower case does not
   matter). All versions and their hashes: [Releases](https://github.com/paddelia1/AutoHotkey-Typer/releases).
3. Run it. Windows may show *"Windows protected your PC"* because the file
   is not code-signed: choose **More info > Run anyway**.

The red **T** icon appears in the system tray.

## Quick start

1. Start **AHK-Typer.exe** (or `src\AutoHotkey-Typer.ahk` with
   [AutoHotkey v2](https://www.autohotkey.com/v2/) installed).
2. It works right away: your snippet file is created with **example
   snippets**. Type `;addr` anywhere, or `;hi` in Notepad, or press
   **Ctrl + Alt + Shift + S**. All examples: [docs/examples.md](docs/examples.md).
3. Add your own: double-click the tray icon to open **Add / edit snippet**,
   choose **Plain text**, **Action** (if AutoHotkey v2 is detected), or
   **Secret (encrypted)**, set a trigger, **Save**.
4. When you no longer need the examples (named `Ex - ...`): right-click the
   tray icon > **Snippet file > Remove example snippets**. Your own
   snippets are not touched.
5. To start it automatically when you sign in to Windows, see
   [Start automatically](docs/setup-and-security.md#start-automatically-when-you-sign-in-to-windows)
   in the setup guide.

## Snippet file

You normally never edit it - **Add / edit snippet** writes it for you. It
looks like this:

```ini
[Email]
Hotstring=;em
Text=you@example.com

[Signature]
Hotkey=^!+s
Text=Best regards,\nYour Name

[Google selected text]
Hotkey=^!+g
Action=A_Clipboard := ""\nSend("^c")\nClipWait(1)\nif A_Clipboard\n    Run("https://www.google.com/search?q=" . A_Clipboard)

[SQL template]
Hotkey=^!+q
Text=SELECT TOP (100)\n     t.Column1\n    ,t.Column2\nFROM dbo.TableName AS t;
Window=ahk_exe Ssms.exe | ahk_exe Code.exe

[VPN login]
Hotkey=^!+l
Username=jdoe
Secret=dpapi1:AQAAANCMnd8B...
Window=ahk_exe vpnui.exe
Submit=1
```

| Key         | Meaning                                                        |
|-------------|----------------------------------------------------------------|
| `Hotkey`    | Key combination in AutoHotkey notation - see [docs/hotkey-notation.md](docs/hotkey-notation.md) |
| `Hotstring` | Abbreviation replaced as you type                              |
| `Text`      | What gets typed. `\n` = Enter, `\t` = Tab, `\\` = backslash    |
| `Action`    | AutoHotkey v2 code to run when the trigger fires                |
| `Secret`    | Encrypted value (`dpapi1:...`), created with **Add / edit snippet** in the tray menu |
| `Window`    | Optional. Part of a window title, or `ahk_exe program.exe`. Several windows: separate with `\|`. Recommended for secrets |
| `Username`  | Secrets only: typed first, then Tab, then the secret (login sequence) |
| `Separator` | `Tab` (default) or `Enter` between username and secret         |
| `Submit`    | `1` presses Enter after the secret                             |
| `Delay`     | Milliseconds between login steps (default `150`)               |
| `AllowRisky`| `1` silences the checker's warning for this hotkey             |
| `Enabled`   | `1` or `0` (default `1`)                                       |

Each snippet needs a `Hotkey`, a `Hotstring`, or both, and exactly one of
`Text`, `Action`, or `Secret`. Actions run as a separate AutoHotkey v2 script;
AHK-Typer only offers the Action type when it detects an AutoHotkey v2 runtime.

**Where it lives:** `%AppData%\AutoHotkey-Typer\snippets.ini` - one file,
yours. **Portable mode:** put a `snippets.ini` next to the `.exe` (or
script) and it is used instead.

> **Security:** `Text=` values are plain text - use the **Secret** type in **Add / edit snippet** for
> passwords and keys. Prerequisites, safe storage and how the encryption works
> are in [docs/setup-and-security.md](docs/setup-and-security.md).
> Action code is also stored as plain text and runs with your Windows account's
> permissions. Only run code you trust; actions may access the clipboard,
> files, or network.

## Hotkey symbols at a glance

| Symbol | Key   |
|--------|-------|
| `^`    | Ctrl  |
| `!`    | Alt   |
| `+`    | Shift |
| `#`    | Win   |

`^!+e` = Ctrl + Alt + Shift + E. The full guide, including which combinations
to avoid and the AltGr trap on European keyboards, is in
[docs/hotkey-notation.md](docs/hotkey-notation.md).

## Roadmap

| Area | Content | Status |
|------|---------|--------|
| Engine | Hotkeys, hotstrings, window filters (several per snippet), tray menu, own icon | Done |
| Secrets | DPAPI encryption, masked entry, decrypt only when typed | Done |
| Generator | Passwords and EFF-list passphrases, cryptographic randomness | Done |
| Snippet dialog | Add / edit / delete plain snippets and secrets, hotkey builder, window picker | Done |
| Conflict checker | Reserved Windows shortcuts, common app shortcuts, AltGr warning, live verdict | Done |
| Login sequence | Username, Tab, password, optional Enter, in one hotkey | Done |
| Secret lock | Optional PIN after being away; Windows unlock counts as proof | Done |
| Examples | Example snippets created in your file on the first start, removable in one click | Done |
| Release | AHK-Typer.exe with SHA-256 in the release notes, build script | Done |
| Docs | Where snippets cannot type (Windows credential dialogs, elevated windows), examples guide | Done |
| Feedback | Tray message when a filtered snippet does not fire, naming the active window | Next |
| Snippet list | Table of all snippets with Enable / Disable | Planned |
| Conflict checker | Hotkeys already taken by other running apps; layout-aware AltGr check | Planned |
| Screenshots | Dialog and tray screenshots in the README | Planned |

## Project layout

```
src/AutoHotkey-Typer.ahk     main script (compiles to AHK-Typer.exe)
src/lib/                     Config, Engine, Tray, Dpapi, Checker, SecretDialog,
                             PwGen, GeneratorDialog, Wordlist
src/res/                     tray icons (active, suspended)
examples/snippets.sample.ini first-run template: welcome note + example snippets, embedded in the .exe
build/Build-AhkTyper.ps1     builds dist/AHK-Typer.exe, its SHA-256 and release notes
docs/                        user documentation
dist/                        build output (not committed - published as Releases)
```

### Building the .exe yourself

Requires AutoHotkey v2 with its Ahk2Exe compiler. From the repo folder:

```powershell
.\build\Build-AhkTyper.ps1
```

It writes `dist\AHK-Typer.exe`, `dist\AHK-Typer.exe.sha256` and
`dist\release-notes.md`, and prints the command to publish the release.

## How it's made

AutoHotkey-Typer is my own design, built with AI as an assistant.

- **What I did:** I started over from AutoHotkey scripts I had used for four or
  five years, with three goals: make it safe, make it easy to use without
  reading code, and make it something I would be proud to share. I own the
  design, the flow and the logic.
- **What AI did:** Claude is my main tool: several of its models, Claude Code,
  and the Claude app set up with my own preferences and skills. AI wrote the
  bulk of the code under my direction. I also use Copilot in VS Code, switching
  models to suit the task. Gemini, ChatGPT, Kiro and Perplexity have a smaller
  role, for research and cross-checks.
- **How it was checked:** I review the code for correctness and have AI change
  it when I want a different pattern or approach. I use the app, and the
  scripts it grew from, 20 to 30 times a day. The [changelog](CHANGELOG.md)
  lists the bugs found and fixed along the way.

## Documentation

- [Examples](docs/examples.md) - ready-made recipes to learn the tool fast
- [Setup and security](docs/setup-and-security.md) - prerequisites, where the
  file lives, where snippets cannot type, encryption, safe-storage checklist
- [Reading and writing hotkeys](docs/hotkey-notation.md) - `^ ! + #`, keys to
  avoid, the AltGr trap

## Feedback and questions

Ideas, questions and bug reports are very welcome:

| You want to... | Go to |
|---|---|
| Ask a question, suggest an idea, or share your snippet setup | [GitHub Discussions](https://github.com/paddelia1/AutoHotkey-Typer/discussions) |
| Report a bug or request a specific feature | [GitHub Issues](https://github.com/paddelia1/AutoHotkey-Typer/issues) - the templates ask for what is needed |
| Leave feedback without a GitHub account | Comment on the [LinkedIn post](LINKEDIN-POST-URL) |

When reporting a bug, include the AHK-Typer version (tray icon > About) and your
Windows version. Never paste a real password or a `Secret=` line.

## License

Apache 2.0 - see [LICENSE](LICENSE).

## Credits

Passphrases use the **EFF Large Wordlist** by the Electronic Frontier
Foundation ([eff.org/dice](https://www.eff.org/dice)), licensed under
[CC BY 3.0 US](https://creativecommons.org/licenses/by/3.0/us/). The four
hyphenated words were removed; see `src/lib/Wordlist.ahk`.

---

Copyright 2026 Philippe Addelia
