#Requires AutoHotkey v2.0

class ActionEditor {

    __New(listView) {

        this.LV := listView
        this.Events := []
        this.ContextRow := 0
        this.BuildContextMenu()
        this.UndoStack := []
        this.CopyBuffer := ""
        this.EnableDragDrop()

        OnMessage(0x100, ObjBindMethod(this, "HandleKey"))

        this.LV.OnEvent("DoubleClick", ObjBindMethod(this,"EditAction"))
    }

    Load(events) {

        this.Events := events

        this.Refresh()
        
    }

    Refresh() {

        this.LV.Delete()

        index := 1

        for e in this.Events {

            info := ""

            switch e.type {

                case "MouseMove":
                    info := e.x "," e.y

                case "MouseDown","MouseUp":
                    info := e.key

                case "KeyDown","KeyUp":
                    info := e.key

                case "Sleep":
                    info := e.value " ms"

                case "Text":
                    info := e.text

                default:
                    info := ""
            }

            this.LV.Add(
                "",
                index,
                e.time,
                e.type,
                info
            )

            index++
        }
    }

    Add(event) {

        this.Events.Push(event)

        this.Refresh()
    }

    Delete(row) {

        if row<1
            return

        if row>this.Events.Length
            return

        this.Events.RemoveAt(row)

        this.Refresh()
    }
        MoveUp(row) {

        if row<=1
            return

        temp := this.Events[row]

        this.Events[row] := this.Events[row-1]

        this.Events[row-1] := temp

        this.Refresh()

        this.LV.Modify(row-1,"Select Focus")
    }

    MoveDown(row) {

        if row>=this.Events.Length
            return

        temp := this.Events[row]

        this.Events[row] := this.Events[row+1]

        this.Events[row+1] := temp

        this.Refresh()

        this.LV.Modify(row+1,"Select Focus")
    }

    EditAction(lv,row) {

        if row<1
            return

        ev := this.Events[row]

        switch ev.type {

            case "Sleep":

                r := InputBox(
                    "Delay (ms)",
                    "Edit Delay",
                    ,
                    ev.value
                )

                if (r.Result!="OK")
                    return

                ev.value := Integer(r.Value)

            case "MouseMove":

                r := InputBox(
                    "X,Y",
                    "Edit Position",
                    ,
                    ev.x "," ev.y
                )

                if (r.Result!="OK")
                    return

                p := StrSplit(r.Value,",")

                if p.Length>=2 {

                    ev.x := Integer(Trim(p[1]))
                    ev.y := Integer(Trim(p[2]))
                }

            case "MouseDown","MouseUp","KeyDown","KeyUp":

                r := InputBox(
                    "Key",
                    "Edit Key",
                    ,
                    ev.key
                )

                if (r.Result!="OK")
                    return

                ev.key := Trim(r.Value)

            case "Text":

                r := InputBox(
                    "Text",
                    "Edit Text",
                    ,
                    ev.text
                )

                if (r.Result!="OK")
                    return

                ev.text := r.Value
        }

        this.Events[row] := ev

        this.Refresh()

        this.LV.Modify(row,"Select Focus")
    }
        Duplicate(row) {

        if (row < 1 || row > this.Events.Length)
            return

        src := this.Events[row]
        dst := {}

        for k, v in src.OwnProps()
            dst.%k% := v

        this.Events.InsertAt(row + 1, dst)

        this.Refresh()

        this.LV.Modify(row + 1, "Select Focus")
    }

    InsertDelay(row) {

        if (row < 1)
            row := this.Events.Length

        r := InputBox(
            "Delay (ms)",
            "Insert Delay",
            ,
            "100"
        )

        if (r.Result != "OK")
            return

        delay := Integer(r.Value)

        ev := {}

        ev.time := 0
        ev.type := "Sleep"
        ev.value := delay

        this.Events.InsertAt(row + 1, ev)

        this.Refresh()

        this.LV.Modify(row + 1, "Select Focus")
    }

    InsertMouseClick(row) {

        MouseGetPos &mx, &my

        ev1 := {}

        ev1.time := 0
        ev1.type := "MouseDown"
        ev1.x := mx
        ev1.y := my
        ev1.key := "LButton"

        ev2 := {}

        ev2.time := 50
        ev2.type := "MouseUp"
        ev2.x := mx
        ev2.y := my
        ev2.key := "LButton"

        this.Events.InsertAt(row + 1, ev1)
        this.Events.InsertAt(row + 2, ev2)

        this.Refresh()

        this.LV.Modify(row + 1, "Select Focus")
    }

    InsertKey(row) {

        r := InputBox(
            "Key",
            "Insert Key",
            ,
            "Space"
        )

        if (r.Result != "OK")
            return

        key := Trim(r.Value)

        down := {}

        down.time := 0
        down.type := "KeyDown"
        down.key := key

        up := {}

        up.time := 30
        up.type := "KeyUp"
        up.key := key

        this.Events.InsertAt(row + 1, down)
        this.Events.InsertAt(row + 2, up)

        this.Refresh()

        this.LV.Modify(row + 1, "Select Focus")
    }
        BuildContextMenu() {

        this.Menu := Menu()

        this.Menu.Add(
            "Edit",
            ObjBindMethod(this, "MenuEdit")
        )

        this.Menu.Add()

        this.Menu.Add(
            "Duplicate",
            ObjBindMethod(this, "MenuDuplicate")
        )

        this.Menu.Add(
            "Delete",
            ObjBindMethod(this, "MenuDelete")
        )

        this.Menu.Add()

        this.Menu.Add(
            "Move Up",
            ObjBindMethod(this, "MenuMoveUp")
        )

        this.Menu.Add(
            "Move Down",
            ObjBindMethod(this, "MenuMoveDown")
        )

        this.Menu.Add()

        this.Menu.Add(
            "Insert Delay",
            ObjBindMethod(this, "MenuInsertDelay")
        )

        this.Menu.Add(
            "Insert Mouse Click",
            ObjBindMethod(this, "MenuInsertMouse")
        )

        this.Menu.Add(
            "Insert Key",
            ObjBindMethod(this, "MenuInsertKey")
        )

        this.LV.OnEvent(
            "ContextMenu",
            ObjBindMethod(this, "ShowContextMenu")
        )
    }

    ShowContextMenu(ctrl, item, isRightClick, x, y) {

        if (item > 0)
            this.ContextRow := item
        else
            this.ContextRow := this.Events.Length

        this.Menu.Show()
    }

    MenuEdit(*) {
        this.EditAction(this.LV, this.ContextRow)
    }

    MenuDuplicate(*) {
        this.Duplicate(this.ContextRow)
    }

    MenuDelete(*) {
        this.Delete(this.ContextRow)
    }

    MenuMoveUp(*) {
        this.MoveUp(this.ContextRow)
    }

    MenuMoveDown(*) {
        this.MoveDown(this.ContextRow)
    }

    MenuInsertDelay(*) {
        this.InsertDelay(this.ContextRow)
    }

    MenuInsertMouse(*) {
        this.InsertMouseClick(this.ContextRow)
    }

    MenuInsertKey(*) {
        this.InsertKey(this.ContextRow)
    }
        ;=========================================================
    ; Undo / Redo
    ;=========================================================

    SaveState() {

        copy := []

        for ev in this.Events {

            obj := {}

            for k, v in ev.OwnProps()
                obj.%k% := v

            copy.Push(obj)
        }

        if !IsSet(this.UndoStack)
            this.UndoStack := []

        this.UndoStack.Push(copy)

        if this.UndoStack.Length > 100
            this.UndoStack.RemoveAt(1)
    }

    Undo(*) {

        if !IsSet(this.UndoStack)
            return

        if this.UndoStack.Length = 0
            return

        this.Events := this.UndoStack.Pop()

        this.Refresh()
    }

    ;=========================================================
    ; Copy
    ;=========================================================

    Copy(row) {

        if row < 1
            return

        if row > this.Events.Length
            return

        this.CopyBuffer := {}

        for k, v in this.Events[row].OwnProps()
            this.CopyBuffer.%k% := v
    }

    Paste(row) {

        if !IsSet(this.CopyBuffer)
            return

        obj := {}

        for k, v in this.CopyBuffer.OwnProps()
            obj.%k% := v

        this.Events.InsertAt(row + 1, obj)

        this.Refresh()

        this.LV.Modify(row + 1, "Select Focus")
    }

    ;=========================================================
    ; Keyboard Shortcuts
    ;=========================================================

    HandleKey(wParam, lParam, msg, hwnd) {

        vk := Format("{:X}", wParam)

        ; Delete
        if (vk = "2E") {

            row := this.LV.GetNext()

            if row
                this.Delete(row)

            return
        }

        ; Ctrl+C
        if GetKeyState("Ctrl") && GetKeyState("c","P") {

            row := this.LV.GetNext()

            if row
                this.Copy(row)

            return
        }

        ; Ctrl+V
        if GetKeyState("Ctrl") && GetKeyState("v","P") {

            row := this.LV.GetNext()

            if !row
                row := this.Events.Length

            this.Paste(row)

            return
        }

        ; Ctrl+Z
        if GetKeyState("Ctrl") && GetKeyState("z","P") {

            this.Undo()

            return
        }

        ; Ctrl+Up
        if GetKeyState("Ctrl") && GetKeyState("Up","P") {

            row := this.LV.GetNext()

            if row
                this.MoveUp(row)

            return
        }

        ; Ctrl+Down
        if GetKeyState("Ctrl") && GetKeyState("Down","P") {

            row := this.LV.GetNext()

            if row
                this.MoveDown(row)

            return
        }
    }
        ;=========================================================
    ; Drag & Drop Reorder
    ;=========================================================

    EnableDragDrop() {

        this.DragRow := 0

        this.LV.OnEvent(
            "Click",
            ObjBindMethod(this, "BeginDrag")
        )

        this.LV.OnEvent(
            "DoubleClick",
            ObjBindMethod(this, "EditAction")
        )
    }

    BeginDrag(ctrl, row) {

        if row < 1
            return

        this.DragRow := row

        SetTimer(
            ObjBindMethod(this, "TrackDrag"),
            20
        )
    }

    TrackDrag() {

        if !GetKeyState("LButton","P") {

            SetTimer(
                ObjBindMethod(this, "TrackDrag"),
                0
            )

            this.DropAction()

            return
        }
    }

    DropAction() {

        if this.DragRow = 0
            return

        target := this.LV.GetNext()

        if target = 0
            target := this.Events.Length

        if target = this.DragRow {

            this.DragRow := 0
            return
        }

        this.MoveAction(
            this.DragRow,
            target
        )

        this.DragRow := 0
    }

    MoveAction(from,to) {

        if from=to
            return

        if from<1
            return

        if to<1
            return

        ev := this.Events[from]

        this.Events.RemoveAt(from)

        if to>this.Events.Length
            this.Events.Push(ev)
        else
            this.Events.InsertAt(to,ev)

        this.Refresh()

        this.LV.Modify(to,"Select Focus")
    }

    ;=========================================================
    ; Select All
    ;=========================================================

    SelectAll() {

        Loop this.Events.Length
            this.LV.Modify(A_Index,"Select")
    }

    ClearSelection() {

        Loop this.Events.Length
            this.LV.Modify(A_Index,"-Select")
    }

    ;=========================================================
    ; Multi Delete
    ;=========================================================

    DeleteSelected() {

        rows := []

        row := 0

        while row := this.LV.GetNext(row) {

            rows.Push(row)
        }

        Loop rows.Length {

            idx := rows[
                rows.Length-A_Index+1
            ]

            this.Events.RemoveAt(idx)
        }

        this.Refresh()
    }
        ;=========================================================
    ; Multi Selection
    ;=========================================================

    GetSelectedRows() {

        rows := []

        row := 0

        while row := this.LV.GetNext(row)
            rows.Push(row)

        return rows
    }

    SelectRange(first,last) {

        if first>last {
            tmp:=first
            first:=last
            last:=tmp
        }

        this.ClearSelection()

        Loop last-first+1
            this.LV.Modify(first+A_Index-1,"Select")
    }

    ;=========================================================
    ; Copy Multiple
    ;=========================================================

    CopySelected() {

        rows := this.GetSelectedRows()

        if rows.Length=0
            return

        this.CopyBuffer := []

        for r in rows {

            src := this.Events[r]

            obj := {}

            for k,v in src.OwnProps()
                obj.%k% := v

            this.CopyBuffer.Push(obj)
        }
    }

    PasteSelected(row) {

        if !IsObject(this.CopyBuffer)
            return

        insert := row

        for ev in this.CopyBuffer {

            obj := {}

            for k,v in ev.OwnProps()
                obj.%k% := v

            this.Events.InsertAt(insert+1,obj)

            insert++
        }

        this.Refresh()

        this.ClearSelection()

        Loop this.CopyBuffer.Length
            this.LV.Modify(row+A_Index,"Select")
    }

    ;=========================================================
    ; Export Selection
    ;=========================================================

    ExportSelected(file) {

        rows := this.GetSelectedRows()

        if rows.Length=0
            return

        arr := []

        for r in rows {

            obj := {}

            for k,v in this.Events[r].OwnProps()
                obj.%k% := v

            arr.Push(obj)
        }

        MacroStorage.Save(
            file,
            arr,
            1.0,
            false
        )
    }

    ;=========================================================
    ; Import
    ;=========================================================

    Import(file,row:=0) {

        arr := MacroStorage.Load(file)

        if arr.Length=0
            return

        if row<=0
            row:=this.Events.Length

        for ev in arr {

            obj := {}

            for k,v in ev.OwnProps()
                obj.%k% := v

            this.Events.InsertAt(row+1,obj)

            row++
        }

        this.Refresh()
    }

    ;=========================================================
    ; Search
    ;=========================================================

    Find(type) {

        Loop this.Events.Length {

            if this.Events[A_Index].type=type {

                this.ClearSelection()

                this.LV.Modify(A_Index,"Select Focus Vis")

                return A_Index
            }
        }

        return 0
    }

    ;=========================================================
    ; Replace Delay
    ;=========================================================

    ReplaceAllDelay(oldDelay,newDelay) {

        for ev in this.Events {

            if ev.type="Sleep" {

                if ev.value=oldDelay
                    ev.value:=newDelay
            }
        }

        this.Refresh()
    }

}