; ============================================================
; Core/Recorder.ahk
; Universal Macro Recorder
; AutoHotkey v2
; ============================================================

class MacroRecorder {
    __New() {
        this.IsRecording := false
        this.IsPlaying := false

        this.Events := []
        this.StartTick := 0
        this.LastMouseX := 0
        this.LastMouseY := 0

        this.Speed := 1.0
        this.LoopEnabled := false
        this.LoopCount := 1

        this.PressedKeys := Map()
        this.PressedButtons := Map()

        this.RegisteredHotkeys := []
        this.MousePollFn := ObjBindMethod(this, "PollMouse")

        this.MouseTimerMs := 10

        this.ControlKeys := Map()
        for key in ["F6", "F7", "F8", "F9", "F10"] {
            this.ControlKeys[key] := true
        }

        this.KeyboardKeys := this.BuildKeyboardKeyList()
        this.MouseButtons := ["LButton", "RButton", "MButton", "XButton1", "XButton2"]
        this.WheelKeys := ["WheelUp", "WheelDown", "WheelLeft", "WheelRight"]
    }

    ; --------------------------------------------------------
    ; Record
    ; --------------------------------------------------------

    Start() {
        if this.IsRecording
            return false

        this.Events := []
        this.PressedKeys.Clear()
        this.PressedButtons.Clear()

        MouseGetPos &x, &y
        this.LastMouseX := x
        this.LastMouseY := y

        this.StartTick := A_TickCount
        this.IsRecording := true

        CoordMode("Mouse", "Screen")
        SendMode("Input")

        this.RegisterHotkeys()
        SetTimer(this.MousePollFn, this.MouseTimerMs)

        return true
    }

    Stop() {
        if !this.IsRecording
            return false

        this.IsRecording := false
        SetTimer(this.MousePollFn, 0)
        this.UnregisterHotkeys()

        return true
    }

    ToggleRecord() {
        if this.IsRecording
            return this.Stop()

        return this.Start()
    }

    PollMouse() {
        if !this.IsRecording
            return

        MouseGetPos &x, &y

        if (x != this.LastMouseX || y != this.LastMouseY) {
            this.LastMouseX := x
            this.LastMouseY := y
            this.AddEvent("MouseMove", { x: x, y: y })
        }
    }

    AddEvent(type, data := 0) {
        if !this.IsRecording
            return

        elapsed := A_TickCount - this.StartTick

        ev := {
            time: elapsed,
            type: type,
            x: "",
            y: "",
            key: "",
            state: "",
            wheel: 0,
            text: ""
        }

        if IsObject(data) {
            if data.HasOwnProp("x")
                ev.x := data.x
            if data.HasOwnProp("y")
                ev.y := data.y
            if data.HasOwnProp("key")
                ev.key := data.key
            if data.HasOwnProp("state")
                ev.state := data.state
            if data.HasOwnProp("wheel")
                ev.wheel := data.wheel
            if data.HasOwnProp("text")
                ev.text := data.text
        } else if (data != 0) {
            ev.text := data
        }

        this.Events.Push(ev)
    }

    ; --------------------------------------------------------
    ; Hotkeys
    ; --------------------------------------------------------

    RegisterHotkeys() {
        this.RegisteredHotkeys := []

        for key in this.KeyboardKeys {
            downName := "~*" key
            upName := "~*" key " up"

            Hotkey(downName, ObjBindMethod(this, "OnKeyDown", key), "On")
            Hotkey(upName, ObjBindMethod(this, "OnKeyUp", key), "On")

            this.RegisteredHotkeys.Push(downName)
            this.RegisteredHotkeys.Push(upName)
        }

        for btn in this.MouseButtons {
            downName := "~*" btn
            upName := "~*" btn " up"

            Hotkey(downName, ObjBindMethod(this, "OnMouseDown", btn), "On")
            Hotkey(upName, ObjBindMethod(this, "OnMouseUp", btn), "On")

            this.RegisteredHotkeys.Push(downName)
            this.RegisteredHotkeys.Push(upName)
        }

        for wheel in this.WheelKeys {
            name := "~*" wheel
            Hotkey(name, ObjBindMethod(this, "OnWheel", wheel), "On")

            this.RegisteredHotkeys.Push(name)
        }
    }

    UnregisterHotkeys() {
        for _, name in this.RegisteredHotkeys {
            try Hotkey(name, "Off")
        }
        this.RegisteredHotkeys := []
    }

    OnKeyDown(key, *) {
        if !this.IsRecording
            return

        if this.ControlKeys.Has(key)
            return

        if this.PressedKeys.Has(key)
            return

        this.PressedKeys[key] := true
        this.AddEvent("KeyDown", { key: key })
    }

    OnKeyUp(key, *) {
        if !this.IsRecording
            return

        if this.ControlKeys.Has(key)
            return

        if this.PressedKeys.Has(key)
            this.PressedKeys.Delete(key)

        this.AddEvent("KeyUp", { key: key })
    }

    OnMouseDown(btn, *) {
        if !this.IsRecording
            return

        if this.PressedButtons.Has(btn)
            return

        this.PressedButtons[btn] := true
        MouseGetPos &x, &y
        this.AddEvent("MouseDown", { key: btn, x: x, y: y, state: "Down" })
    }

    OnMouseUp(btn, *) {
        if !this.IsRecording
            return

        if this.PressedButtons.Has(btn)
            this.PressedButtons.Delete(btn)

        MouseGetPos &x, &y
        this.AddEvent("MouseUp", { key: btn, x: x, y: y, state: "Up" })
    }

    OnWheel(wheelName, *) {
        if !this.IsRecording
            return

        delta := 1
        switch wheelName {
            case "WheelUp":
                delta := 1
            case "WheelDown":
                delta := -1
            case "WheelLeft":
                delta := -1
            case "WheelRight":
                delta := 1
        }

        MouseGetPos &x, &y
        this.AddEvent("MouseWheel", { key: wheelName, x: x, y: y, wheel: delta })
    }

    ; --------------------------------------------------------
    ; Playback
    ; --------------------------------------------------------

    Play() {
        return this.PlayEvents(this.Events, this.Speed, this.LoopEnabled, this.LoopCount)
    }

    PlayFromFile(filePath) {
        events := this.LoadFromFile(filePath)
        if (events.Length = 0)
            return false

        return this.PlayEvents(events, this.Speed, this.LoopEnabled, this.LoopCount)
    }

    PlayEvents(events, speed := 1.0, loopEnabled := false, loopCount := 1) {
        if (events.Length = 0)
            return false

        if (speed <= 0)
            speed := 1.0

        this.IsPlaying := true

        CoordMode("Mouse", "Screen")
        SendMode("Input")

        totalLoops := 1
        if loopEnabled {
            if (loopCount <= 0)
                totalLoops := 0x7FFFFFFF
            else
                totalLoops := loopCount
        }

        if (totalLoops = 0x7FFFFFFF) {
            while this.IsPlaying {
                this.PlayEventList(events, speed)
            }
        } else {
            Loop totalLoops {
                if !this.IsPlaying
                    break
                this.PlayEventList(events, speed)
            }
        }

        this.IsPlaying := false
        return true
    }

    PlayEventList(events, speed) {
        lastTime := 0

        for _, ev in events {
            if !this.IsPlaying
                break

            delay := Round((ev.time - lastTime) / speed)
            if (delay > 0)
                Sleep(delay)

            this.ReplayEvent(ev)
            lastTime := ev.time
        }
    }

    ReplayEvent(ev) {
        switch ev.type {
            case "MouseMove":
                if (ev.x != "" && ev.y != "")
                    MouseMove ev.x, ev.y, 0

            case "MouseDown":
                if (ev.x != "" && ev.y != "")
                    MouseMove ev.x, ev.y, 0
                if (ev.key != "")
                    Send("{" ev.key " down}")

            case "MouseUp":
                if (ev.x != "" && ev.y != "")
                    MouseMove ev.x, ev.y, 0
                if (ev.key != "")
                    Send("{" ev.key " up}")

            case "MouseWheel":
                if (ev.key = "WheelUp")
                    Send("{WheelUp}")
                else if (ev.key = "WheelDown")
                    Send("{WheelDown}")
                else if (ev.key = "WheelLeft")
                    Send("{WheelLeft}")
                else if (ev.key = "WheelRight")
                    Send("{WheelRight}")

            case "KeyDown":
                if (ev.key != "")
                    Send("{" ev.key " down}")

            case "KeyUp":
                if (ev.key != "")
                    Send("{" ev.key " up}")
        }
    }

    StopPlaying() {
        this.IsPlaying := false
    }

    ; --------------------------------------------------------
    ; Save / Load
    ; --------------------------------------------------------

    SaveToFile(filePath, macroName := "", loopEnabled := false, loopCount := 1, speed := 1.0) {
        if (filePath = "")
            return false

        out := ""
        out .= "UMR1`n"
        out .= "name|" this.EncodeField(macroName) "`n"
        out .= "loop|" (loopEnabled ? 1 : 0) "`n"
        out .= "loopcount|" loopCount "`n"
        out .= "speed|" speed "`n"
        out .= "count|" this.Events.Length "`n"

        for _, ev in this.Events {
            line := "E|"
            line .= ev.time "|"
            line .= this.EncodeField(ev.type) "|"
            line .= this.EncodeField(ev.x) "|"
            line .= this.EncodeField(ev.y) "|"
            line .= this.EncodeField(ev.key) "|"
            line .= this.EncodeField(ev.state) "|"
            line .= ev.wheel "|"
            line .= this.EncodeField(ev.text)
            out .= line "`n"
        }

        FileDelete(filePath)
        FileAppend(out, filePath, "UTF-8")
        return true
    }

    LoadFromFile(filePath) {
        loaded := []

        if !FileExist(filePath)
            return loaded

        text := FileRead(filePath, "UTF-8")
        lines := StrSplit(text, "`n", "`r")

        if (lines.Length < 2)
            return loaded

        if (Trim(lines[1]) != "UMR1")
            return loaded

        Loop lines.Length {
            line := Trim(lines[A_Index])
            if (line = "" || A_Index <= 6)
                continue

            parts := StrSplit(line, "|")
            if (parts.Length < 9)
                continue

            if (parts[1] != "E")
                continue

            ev := {
                time: Integer(parts[2]),
                type: this.DecodeField(parts[3]),
                x: this.DecodeField(parts[4]),
                y: this.DecodeField(parts[5]),
                key: this.DecodeField(parts[6]),
                state: this.DecodeField(parts[7]),
                wheel: Integer(parts[8]),
                text: this.DecodeField(parts[9])
            }

            loaded.Push(ev)
        }

        return loaded
    }

    ; --------------------------------------------------------
    ; Helpers
    ; --------------------------------------------------------

    BuildKeyboardKeyList() {
        keys := []

        for ch in StrSplit("abcdefghijklmnopqrstuvwxyz") {
            keys.Push(ch)
        }

        for n in StrSplit("0123456789") {
            keys.Push(n)
        }

        for k in ["Space", "Enter", "Tab", "Backspace", "Esc", "Insert", "Delete", "Home", "End", "PgUp", "PgDn", "Up", "Down", "Left", "Right", "CapsLock", "ScrollLock", "NumLock", "PrintScreen", "Pause"] {
            keys.Push(k)
        }

        for f in ["F1","F2","F3","F4","F5","F11","F12","F13","F14","F15","F16","F17","F18","F19","F20","F21","F22","F23","F24"] {
            keys.Push(f)
        }

        for m in ["LShift", "RShift", "LControl", "RControl", "LAlt", "RAlt"] {
            keys.Push(m)
        }

        for p in ["Numpad0","Numpad1","Numpad2","Numpad3","Numpad4","Numpad5","Numpad6","Numpad7","Numpad8","Numpad9","NumpadDot","NumpadDiv","NumpadMult","NumpadAdd","NumpadSub","NumpadEnter"] {
            keys.Push(p)
        }

        return keys
    }

    EncodeField(value) {
        value := value ""
        value := StrReplace(value, "\", "\\")
        value := StrReplace(value, "|", "\p")
        value := StrReplace(value, "`n", "\n")
        value := StrReplace(value, "`r", "\r")
        return value
    }

    DecodeField(value) {
        value := value ""
        value := StrReplace(value, "\r", "`r")
        value := StrReplace(value, "\n", "`n")
        value := StrReplace(value, "\p", "|")
        value := StrReplace(value, "\\", "\")
        return value
    }
}