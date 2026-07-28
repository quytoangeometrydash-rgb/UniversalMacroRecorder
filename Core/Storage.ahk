#Requires AutoHotkey v2.0

class MacroStorage {

    static Save(filePath, events, speed := 1.0, loop := false) {

        txt := ""
        txt .= "UMR1`n"
        txt .= "speed=" speed "`n"
        txt .= "loop=" (loop ? 1 : 0) "`n"
        txt .= "count=" events.Length "`n"

        for e in events {

            line := ""

            line .= e.time "|"
            line .= e.type "|"

            if e.HasOwnProp("x")
                line .= e.x
            line .= "|"

            if e.HasOwnProp("y")
                line .= e.y
            line .= "|"

            if e.HasOwnProp("key")
                line .= e.key
            line .= "|"

            if e.HasOwnProp("state")
                line .= e.state
            line .= "|"

            if e.HasOwnProp("wheel")
                line .= e.wheel

            txt .= line "`n"
        }

        FileDelete(filePath)
        FileAppend(txt,filePath,"UTF-8")
    }


    static Load(filePath){

        arr := []

        if !FileExist(filePath)
            return arr

        txt := FileRead(filePath,"UTF-8")

        lines := StrSplit(txt,"`n","`r")

        Loop lines.Length{

            if A_Index<=4
                continue

            line := Trim(lines[A_Index])

            if line=""
                continue

            p := StrSplit(line,"|")

            ev := {}

            ev.time := Integer(p[1])
            ev.type := p[2]

            if p[3]!=""
                ev.x := Integer(p[3])

            if p[4]!=""
                ev.y := Integer(p[4])

            if p[5]!=""
                ev.key := p[5]

            if p[6]!=""
                ev.state := p[6]

            if p.Length>=7 && p[7]!=""
                ev.wheel := Integer(p[7])

            arr.Push(ev)
        }

        return arr
    }

}