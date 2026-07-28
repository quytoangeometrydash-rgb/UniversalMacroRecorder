#Requires AutoHotkey v2.0

class MacroPlayback {

    __New() {
        this.Events := []
        this.Speed := 1.0
        this.Loop := false
        this.LoopCount := 1

        this.IsPlaying := false
        this.StopRequested := false
    }

    Load(events) {
        this.Events := events
    }

    Stop() {
        this.StopRequested := true
        this.IsPlaying := false
    }

    Play() {

        if this.Events.Length = 0
            return

        this.StopRequested := false
        this.IsPlaying := true

        loops := this.Loop ? (this.LoopCount <= 0 ? 999999999 : this.LoopCount) : 1

        Loop loops {

            if this.StopRequested
                break

            this.PlayOnce()
        }

        this.IsPlaying := false
    }

    PlayOnce() {

        lastTime := 0

        for ev in this.Events {

            if this.StopRequested
                break

            delay := ev.time - lastTime

            if (delay > 0)
                Sleep Round(delay / this.Speed)

            this.Execute(ev)

            lastTime := ev.time
        }
    }

    Execute(ev) {

        switch ev.type {

            case "MouseMove":
                MouseMove ev.x, ev.y, 0

            case "MouseDown":
                MouseMove ev.x, ev.y, 0
                Send "{" ev.key " Down}"

            case "MouseUp":
                MouseMove ev.x, ev.y, 0
                Send "{" ev.key " Up}"

            case "KeyDown":
                Send "{" ev.key " Down}"

            case "KeyUp":
                Send "{" ev.key " Up}"

            case "WheelUp":
                Send "{WheelUp}"

            case "WheelDown":
                Send "{WheelDown}"

            case "WheelLeft":
                Send "{WheelLeft}"

            case "WheelRight":
                Send "{WheelRight}"

            case "Sleep":
                Sleep ev.value

            case "Text":
                SendText ev.text
        }
    }
}