#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

#Include Core\Recorder.ahk
#Include Core\Storage.ahk
#Include Core\Playback.ahk

global APP_NAME := "Universal Macro Recorder"
global APP_VERSION := "2.0"

global ROOT := A_ScriptDir
global COLLECTION_DIR := ROOT "\Collections"

global Recorder := MacroRecorder()
global Player := MacroPlayback()

global MainGui
global CollectionTree
global MacroList
global ActionList
global StatusBarCtrl

global CurrentCollection := ""
global CurrentMacro := ""

Init()

Init() {
    EnsureFolders()
    BuildGUI()
    LoadCollections()
    MainGui.Show("w1200 h720")
}

EnsureFolders() {
    global COLLECTION_DIR

    if !DirExist(COLLECTION_DIR)
        DirCreate(COLLECTION_DIR)

    if !DirExist(COLLECTION_DIR "\General")
        DirCreate(COLLECTION_DIR "\General")
}
BuildGUI() {

    global MainGui
    global CollectionTree
    global MacroList
    global ActionList
    global StatusBarCtrl

    MainGui := Gui("+Resize +MinSize900x600", APP_NAME)
    MainGui.SetFont("s10", "Segoe UI")

    ;========================
    ; Toolbar
    ;========================

    MainGui.AddButton("x15 y10 w90 h32","Record").OnEvent("Click",StartRecord)
    MainGui.AddButton("x110 y10 w90 h32","Stop").OnEvent("Click",StopRecord)
    MainGui.AddButton("x205 y10 w90 h32","Play").OnEvent("Click",PlayMacro)
    MainGui.AddButton("x300 y10 w90 h32","Save").OnEvent("Click",SaveCurrentMacro)

    MainGui.AddButton("x410 y10 w120 h32","New Collection").OnEvent("Click",NewCollection)
    MainGui.AddButton("x540 y10 w100 h32","New Macro").OnEvent("Click",NewMacro)

    ;========================
    ; Collections
    ;========================

    MainGui.AddText("x15 y60","Collections")

    CollectionTree := MainGui.AddTreeView(
        "x15 y80 w250 h560"
    )

    CollectionTree.OnEvent(
        "ItemSelect",
        CollectionChanged
    )

    ;========================
    ; Macro list
    ;========================

    MainGui.AddText("x280 y60","Macros")

    MacroList := MainGui.AddListView(
        "x280 y80 w280 h560 +Grid",
        ["Name"]
    )

    MacroList.OnEvent(
        "DoubleClick",
        MacroSelected
    )

    ;========================
    ; Action List
    ;========================

    MainGui.AddText("x575 y60","Actions")

    ActionList := MainGui.AddListView(
        "x575 y80 w600 h560 +Grid",
        ["Time","Type","Info"]
    )

    StatusBarCtrl := MainGui.AddStatusBar()

    MainGui.OnEvent(
        "Close",
        (*)=>ExitApp()
    )
}
LoadCollections() {

    global COLLECTION_DIR
    global CollectionTree

    CollectionTree.Delete()

    firstID := 0

    Loop Files COLLECTION_DIR "\*", "D" {

        id := CollectionTree.Add(A_LoopFileName)

        if (firstID = 0)
            firstID := id
    }

    if (firstID)
        CollectionTree.Modify(firstID, "Select")
}

CollectionChanged(ctrl, item) {

    global CurrentCollection

    if (item = 0)
        return

    CurrentCollection := ctrl.GetText(item)

    LoadMacros(CurrentCollection)
}

LoadMacros(collection) {

    global COLLECTION_DIR
    global MacroList

    MacroList.Delete()

    folder := COLLECTION_DIR "\" collection

    Loop Files folder "\*.macro" {

        SplitPath(
            A_LoopFileFullPath,
            &name
        )

        MacroList.Add("", name)
    }
}

MacroSelected(ctrl, row) {

    global CurrentCollection
    global CurrentMacro

    if (row = 0)
        return

    CurrentMacro := ctrl.GetText(row)

    LoadActions(
        CurrentCollection,
        CurrentMacro
    )
}

LoadActions(collection, macro) {

    global COLLECTION_DIR
    global ActionList

    ActionList.Delete()

    file := COLLECTION_DIR "\" collection "\" macro

    events := MacroStorage.Load(file)

    for e in events {

        info := ""

        if e.HasOwnProp("key")
            info := e.key
        else if e.HasOwnProp("x")
            info := e.x "," e.y

        ActionList.Add(
            "",
            e.time,
            e.type,
            info
        )
    }
}
StartRecord(*) {

    global Recorder
    global StatusBarCtrl

    Recorder.Start()

    StatusBarCtrl.SetText(
        "● Recording..."
    )
}

StopRecord(*) {

    global Recorder
    global Player

    Recorder.Stop()
    Player.Stop()

    RefreshActionList()
}

RefreshActionList() {

    global Recorder
    global ActionList

    ActionList.Delete()

    for e in Recorder.Events {

        info := ""

        if e.HasOwnProp("key")
            info := e.key
        else if e.HasOwnProp("x")
            info := e.x "," e.y

        ActionList.Add(
            "",
            e.time,
            e.type,
            info
        )
    }
}

SaveCurrentMacro(*) {

    global Recorder
    global CurrentCollection
    global CurrentMacro
    global COLLECTION_DIR

    if (CurrentCollection = "") {
        MsgBox("Select a collection.")
        return
    }

    if (CurrentMacro = "") {

        r := InputBox(
            "Macro name:",
            "Save Macro"
        )

        if (r.Result != "OK")
            return

        CurrentMacro := Trim(r.Value)

        if (CurrentMacro = "")
            return

        if !InStr(CurrentMacro, ".macro")
            CurrentMacro .= ".macro"
    }

    file := COLLECTION_DIR
        "\" CurrentCollection
        "\" CurrentMacro

    MacroStorage.Save(
        file,
        Recorder.Events,
        Recorder.Speed,
        Recorder.LoopEnabled
    )

    LoadMacros(CurrentCollection)

    MsgBox("Saved.")
}

PlayMacro(*) {

    global Player
    global CurrentCollection
    global CurrentMacro
    global COLLECTION_DIR

    if (CurrentCollection = "")
        return

    if (CurrentMacro = "")
        return

    file := COLLECTION_DIR "\" CurrentCollection "\" CurrentMacro

    Player.Load(
        MacroStorage.Load(file)
    )

    Player.Play()
}
NewCollection(*) {

    global COLLECTION_DIR

    r := InputBox(
        "Collection name:",
        "New Collection"
    )

    if (r.Result != "OK")
        return

    name := Trim(r.Value)

    if (name = "")
        return

    dir := COLLECTION_DIR "\" name

    if !DirExist(dir)
        DirCreate(dir)

    LoadCollections()
}

NewMacro(*) {

    global CurrentCollection
    global CurrentMacro
    global COLLECTION_DIR

    if (CurrentCollection = "") {
        MsgBox("Select a collection.")
        return
    }

    r := InputBox(
        "Macro name:",
        "New Macro"
    )

    if (r.Result != "OK")
        return

    name := Trim(r.Value)

    if (name = "")
        return

    if !InStr(name, ".macro")
        name .= ".macro"

    file := COLLECTION_DIR "\" CurrentCollection "\" name

    if !FileExist(file)
        FileAppend("", file, "UTF-8")

    CurrentMacro := name

    LoadMacros(CurrentCollection)
}

Notify(msg) {
    TrayTip("Universal Macro Recorder", msg)
}

About(*) {
    MsgBox(
        "Universal Macro Recorder`nVersion 2.0",
        "About"
    )
}

OpenCollectionsFolder(*) {
    global COLLECTION_DIR
    Run(COLLECTION_DIR)
}

OpenMacrosFolder(*) {
    global COLLECTION_DIR
    Run(COLLECTION_DIR)
}