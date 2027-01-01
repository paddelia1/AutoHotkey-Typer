/*
Script            : AutoHotkey-Typer - Engine
FileName          : Engine.ahk
Author            : Philippe Addelia
Created           : 2026-10-24 13:45 EDT
Modified          : 2026-10-25 12:55 EDT
Preferred Location: src\lib\
Version           : 1.6
Purpose           : Binds snippets to hotkeys / hotstrings and types them.
                    Secrets stay encrypted in memory and are decrypted only
                    at the moment they are typed. Actions run as a separate
                    AutoHotkey v2 script.
                    1.0.3 : Window= accepts several rules separated by |
                    1.6   : secrets ask for the PIN first when the optional
                            secret lock is on and the user was away
                    1.3   : login sequence - username, Tab/Enter, secret,
                            optional Enter
*/

; ---------------------------------------------------------------------
;  Register every snippet. Returns { Count, Errors, Warnings }.
;  Count = number of triggers (hotkeys + hotstrings) bound.
; ---------------------------------------------------------------------
RegisterSnippets(snippets) {
    errors   := []
    warnings := []
    count    := 0
    seen     := Map()           ; normalized trigger + window -> snippet name
    seen.CaseSense := false

    for s in snippets {
        if s.IsSecret
            action := TypeSecret.Bind(s.Secret, s.Name, s.Login)
        else if s.IsAction
            action := RunAction.Bind(s.Action, s.Name)
        else
            action := TypeSnippet.Bind(s.Text)
        SetWindowContext(s.Window)

        if (s.Hotkey != "") {
            id := "HK|" NormalizeHotkey(s.Hotkey) "|" s.Window
            issues := CheckHotkey(s.Hotkey)
            if HasBlock(issues) {
                errors.Push(FormatIssues(s.Name, s.Hotkey, issues) " - skipped")
            } else if seen.Has(id) {
                errors.Push("[" s.Name "] hotkey " s.Hotkey " is already used by ["
                    seen[id] "] - skipped")
            } else {
                try {
                    Hotkey(s.Hotkey, action, "On")
                    seen[id] := s.Name
                    count++
                    if (issues.Length && !s.AllowRisky)
                        warnings.Push(FormatIssues(s.Name, s.Hotkey, issues))
                } catch as err {
                    errors.Push("[" s.Name "] hotkey " s.Hotkey " is not valid - "
                        err.Message)
                }
            }
        }

        if (s.Hotstring != "") {
            id := "HS|" s.Hotstring "|" s.Window
            if seen.Has(id) {
                errors.Push("[" s.Name "] hotstring " s.Hotstring " is already used by ["
                    seen[id] "] - skipped")
            } else {
                try {
                    ; * = fire right away, no space or Enter needed after it
                    Hotstring(":*:" s.Hotstring, action, "On")
                    seen[id] := s.Name
                    count++
                } catch as err {
                    errors.Push("[" s.Name "] hotstring " s.Hotstring " is not valid - "
                        err.Message)
                }
            }
        }
    }

    HotIf()                     ; back to global context
    return {Count: count, Errors: errors, Warnings: warnings}
}

; Types the text literally - no AutoHotkey escaping, never uses the clipboard
TypeSnippet(text, *) {
    SendText(text)
}

; Runs the user-provided action body in a temporary AHK v2 script.
RunAction(action, name, *) {
    WaitForModifiers()
    runtime := FindAutoHotkeyV2()
    if (runtime = "") {
        TrayTip("Could not run [" name "]: AutoHotkey v2 was not found."
            , APP_NAME, "Iconx")
        return
    }

    scriptFile := A_Temp "\AHK-Typer-Action-" A_TickCount "-"
        . Random(100000, 999999) ".ahk"
    script := "#Requires AutoHotkey v2.0`n"
        . "try FileDelete(A_ScriptFullPath)`n" action
    try {
        FileAppend(script, scriptFile, "UTF-8")
        Run('"' runtime '" "' scriptFile '"')
    } catch as err {
        try FileDelete(scriptFile)
        TrayTip("Could not start action [" name "]: " err.Message
            , APP_NAME, "Iconx")
    }
}

; Prefer the current interpreter in source mode. For the compiled app, locate
; an installed v2 interpreter through the file association or standard paths.
FindAutoHotkeyV2() {
    if (!A_IsCompiled && VerCompare(A_AhkVersion, "2.0") >= 0
            && FileExist(A_AhkPath))
        return A_AhkPath

    for key in ["HKEY_CURRENT_USER\Software\Classes\AutoHotkeyScript\Shell\Open\Command"
              , "HKEY_LOCAL_MACHINE\Software\Classes\AutoHotkeyScript\Shell\Open\Command"
              , "HKEY_CLASSES_ROOT\AutoHotkeyScript\Shell\Open\Command"] {
        try command := RegRead(key)
        catch
            continue
        matched := RegExMatch(command, '^\s*"([^"]+\.exe)"', &match)
        if !matched
            matched := RegExMatch(command, '^\s*(.+?\.exe)(?:\s|$)', &match)
        if matched {
            path := match[1]
            if IsAutoHotkeyV2(path)
                return path
        }
    }

    paths := []
    pf86 := EnvGet("ProgramFiles(x86)")
    for root in [A_ProgramFiles, pf86] {
        if (root = "")
            continue
        for exe in ["AutoHotkey64.exe", "AutoHotkey.exe", "AutoHotkey32.exe"]
            paths.Push(root "\AutoHotkey\v2\" exe)
    }
    for path in paths
        if IsAutoHotkeyV2(path)
            return path
    return ""
}

IsAutoHotkeyV2(path) {
    if !FileExist(path)
        return false
    try version := FileGetVersion(path)
    catch
        return false
    return VerCompare(version, "2.0") >= 0
}

; Decrypts just in time, types, then drops the plain text right away.
; With a login (1.3): username, Tab or Enter, secret, optional Enter.
TypeSecret(encrypted, name, login, *) {
    if !EnsureSecretUnlocked(name)          ; optional secret lock (1.6)
        return
    try {
        plain := DpapiUnprotect(encrypted)
    } catch {
        TrayTip("Could not decrypt [" name "]. Add the secret again.", APP_NAME, "Iconx")
        return
    }
    WaitForModifiers()
    if (login.User != "") {
        SendText(login.User)
        Sleep(login.Delay)
        Send(login.Sep = "Enter" ? "{Enter}" : "{Tab}")
        Sleep(login.Delay)
    }
    SendText(plain)
    plain := ""
    if login.Submit {
        Sleep(login.Delay)
        Send("{Enter}")
    }
}

; Wait until Ctrl / Alt / Shift / Win from the hotkey are released, so Tab
; and Enter are not sent as Ctrl+Tab or Alt+Enter (at most 1 s per key)
WaitForModifiers() {
    for k in ["Ctrl", "Alt", "Shift", "LWin", "RWin"]
        KeyWait(k, "T1")
}

; ---------------------------------------------------------------------
;  Window restriction: one cached criterion per distinct Window= value
; ---------------------------------------------------------------------
SetWindowContext(win) {
    static cache := Map()
    if (win = "") {
        HotIf()
        return
    }
    if !cache.Has(win)
        cache[win] := MakeWindowCheck(win)
    HotIf(cache[win])
}

; Window= may list several rules:  Connect ahk_exe Ssms.exe | ahk_exe mstsc.exe
; The snippet is active when ANY of them matches the active window.
MakeWindowCheck(win) {
    rules := SplitWindowRules(win)
    return (*) => AnyWindowActive(rules)
}

AnyWindowActive(rules) {
    for r in rules
        if WinActive(r)
            return true
    return false
}

SplitWindowRules(win) {
    rules := []
    for r in StrSplit(win, "|")
        if (Trim(r) != "")
            rules.Push(Trim(r))
    return rules
}

; ---------------------------------------------------------------------
;  Normalize a hotkey so "!^E" and "^!e" are seen as the same trigger.
;  Prefix flags ~ * $ do not change which keys are pressed, so drop them.
;  Left/right markers (< >) depend on order, so those are kept as typed.
; ---------------------------------------------------------------------
NormalizeHotkey(hk) {
    mods := ""
    i := 1
    while (i <= StrLen(hk) && InStr("~*$<>^!+#", SubStr(hk, i, 1)))
        mods .= SubStr(hk, i, 1), i++
    key  := StrLower(SubStr(hk, i))
    mods := StrReplace(StrReplace(StrReplace(mods, "~"), "*"), "$")

    if !(InStr(mods, "<") || InStr(mods, ">")) {
        sorted := ""
        for m in ["^", "!", "+", "#"]
            if InStr(mods, m)
                sorted .= m
        mods := sorted
    }
    return mods key
}
