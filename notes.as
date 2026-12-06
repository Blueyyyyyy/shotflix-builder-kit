class TrackNote
{
    string title;
    string body;
    string legacyKey;
}

UI::Text@ noteContext, noteStatus, notePreview;
UI::TextInput@ folderInput, noteTitle, noteInput;
UI::Dropdown@ noteFolders, savedNotes;
UI::Button@ openFolder, currentMapFolder, copyNotesLocation, newNote, editNote, saveNote, cancelEditNote;
UI::Button@ deleteNote, deleteFolder, confirmNoteDelete, cancelNoteDelete;
array<TrackNote@> folderNotes;
array<string> savedFolders;
string currentNoteFolder, lastNoteScope;
int activeNote = -1;
bool pendingNoteDelete, pendingFolderDelete, editingNote;

void BuildNotesPage()
{
    string folders = Storage::Get("track-folders", "");
    for (int i = 0, count = Json::Count(folders, "folders"); i < count; i++)
    {
        string name = Json::String(folders, "folders." + i, "");
        if (name != "") savedFolders.insertLast(name);
    }
    KitText("Saved tracks", 17);
    @noteFolders = kit.AddDropdown(458);
    kit.NewRow();
    RefreshFolderList();
    @folderInput = kit.AddTextInput(458, "Enter a track name", 15);
    folderInput.clearOnSubmit = false;
    kit.NewRow();
    @openFolder = kit.AddButton("Open named track");
    @currentMapFolder = kit.AddButton("Use current track");
    kit.NewRow();
    @noteContext = KitText("Notes", 17);
    @savedNotes = kit.AddDropdown(458);
    kit.NewRow();
    @notePreview = KitText("", 16);
    @newNote = kit.AddButton("New note");
    @editNote = kit.AddButton("Edit note");
    @deleteNote = kit.AddButton("Delete note");
    kit.NewRow();
    @noteTitle = kit.AddTextInput(458, "Note title", 15);
    noteTitle.clearOnSubmit = false;
    kit.NewRow();
    @noteInput = kit.AddTextInput(458, "Write or edit your private note", 15);
    noteInput.clearOnSubmit = false;
    kit.NewRow();
    @saveNote = kit.AddButton("Save note");
    @cancelEditNote = kit.AddButton("Cancel edit");
    kit.NewRow();
    @deleteFolder = kit.AddButton("Delete track folder");
    @copyNotesLocation = kit.AddButton("Copy storage file path");
    copyNotesLocation.SetTooltip("The Windows storage file contains all tracks. Browse or delete individual tracks here.");
    kit.NewRow();
    @confirmNoteDelete = kit.AddButton("Confirm delete");
    @cancelNoteDelete = kit.AddButton("Cancel");
    kit.NewRow();
    @noteStatus = KitText("", 14);
    RefreshNoteActions();
}

void RefreshNoteActions()
{
    bool confirming = pendingNoteDelete || pendingFolderDelete;
    notePreview.visible = !editingNote;
    noteTitle.visible = editingNote;
    noteInput.visible = editingNote;
    saveNote.visible = editingNote;
    cancelEditNote.visible = editingNote;
    newNote.visible = !confirming && !editingNote && currentNoteFolder != "";
    editNote.visible = !confirming && !editingNote && activeNote >= 0;
    deleteNote.visible = editNote.visible;
    deleteFolder.visible = !confirming && !editingNote && currentNoteFolder != "" &&
        (savedFolders.find(currentNoteFolder) >= 0 || folderNotes.length() > 0);
    copyNotesLocation.visible = !confirming && !editingNote && folderNotes.length() > 0;
    confirmNoteDelete.visible = confirming;
    cancelNoteDelete.visible = confirming;
}

void RefreshFolderList()
{
    noteFolders.ClearOptions();
    noteFolders.AddOption(savedFolders.length() == 0 ? "No saved tracks yet" : "Choose a saved track");
    for (uint i = 0; i < savedFolders.length(); i++) noteFolders.AddOption(savedFolders[i]);
    noteFolders.selected = savedFolders.find(currentNoteFolder) + 1;
}

void RememberFolder()
{
    if (currentNoteFolder == "" || savedFolders.find(currentNoteFolder) >= 0) return;
    savedFolders.insertLast(currentNoteFolder);
    SaveFolderList();
}

void SaveFolderList()
{
    string list = "{\"folders\":[";
    for (uint i = 0; i < savedFolders.length(); i++)
    {
        if (i > 0) list += ",";
        list += Json::Quote(savedFolders[i]);
    }
    Storage::Set("track-folders", list + "]}");
    RefreshFolderList();
}

string FolderStorageKey(const string &in folder)
{
    string key = "track-folder";
    for (uint i = 0; i < folder.length(); i++) key += "." + uint(folder[i]);
    return key;
}

void RefreshNotesList()
{
    savedNotes.ClearOptions();
    savedNotes.AddOption("Select a saved note");
    for (uint i = 0; i < folderNotes.length(); i++) savedNotes.AddOption(folderNotes[i].title);
    savedNotes.selected = activeNote + 1;
}

void ShowNote(int index)
{
    pendingNoteDelete = pendingFolderDelete = false;
    editingNote = false;
    activeNote = index;
    if (index < 0)
    {
        noteTitle.value = "";
        noteInput.value = "";
        notePreview.text = folderNotes.length() == 0 ? "No notes for this track yet." : "Choose a saved note to read it.";
    }
    else
    {
        TrackNote@ note = folderNotes[index];
        noteTitle.value = note.title;
        noteInput.value = note.body;
        notePreview.text = note.body;
    }
    RefreshNoteActions();
}

void AddLoadedNote(const string &in title, const string &in body, const string &in legacyKey = "")
{
    if (body == "") return;
    TrackNote@ note = TrackNote();
    note.title = title;
    note.body = body;
    note.legacyKey = legacyKey;
    folderNotes.insertLast(note);
}

void ImportOldNote(const string &in title, const string &in key)
{
    string body = Storage::Get(key, "");
    if (body == "") return;
    AddLoadedNote(title, body, key);
}

void OpenNoteFolder(const string &in name, const string &in oldScope)
{
    currentNoteFolder = name;
    folderInput.value = name;
    folderNotes.resize(0);
    if (name != "")
    {
        string saved = Storage::Get(FolderStorageKey(name), "");
        int count = Json::Count(saved, "notes");
        for (int i = 0; i < count; i++)
        {
            string path = "notes." + i;
            AddLoadedNote(Json::String(saved, path + ".title", "Note"), Json::String(saved, path + ".body", ""),
                          Json::String(saved, path + ".legacyKey", ""));
        }
        if (count < 0 && oldScope != "")
        {
            ImportOldNote("Map note", "note:" + oldScope);
            int total = Race::CheckpointCount();
            for (int i = 0; i < total; i++)
                ImportOldNote("Checkpoint " + (i + 1), "note:" + oldScope + ":checkpoint:" + i);
        }
    }
    noteContext.text = name == "" ? "Notes" : "Notes for " + name;
    ShowNote(folderNotes.length() == 0 ? -1 : 0);
    RefreshNotesList();
    noteFolders.selected = savedFolders.find(name) + 1;
    noteStatus.text = "";
}

void SaveFolderNotes()
{
    string saved = "{\"notes\":[";
    for (uint i = 0; i < folderNotes.length(); i++)
    {
        if (i > 0) saved += ",";
        saved += "{\"title\":" + Json::Quote(folderNotes[i].title) +
                 ",\"body\":" + Json::Quote(folderNotes[i].body) +
                 ",\"legacyKey\":" + Json::Quote(folderNotes[i].legacyKey) + "}";
    }
    Storage::Set(FolderStorageKey(currentNoteFolder), saved + "]}");
}

void DeleteSavedNotes(const string &in activeTrack, const string &in activeScope)
{
    if (pendingFolderDelete)
    {
        string name = currentNoteFolder;
        array<TrackNote@> removed = folderNotes;
        folderNotes.resize(0);
        SaveFolderNotes();
        for (uint i = 0; i < removed.length(); i++)
            if (removed[i].legacyKey.findFirst("note:") == 0) Storage::Set(removed[i].legacyKey, "");
        // Old editor notes can predate the folder and have no link from its modern notes.
        Storage::Set("note:editor:" + name, "");
        if (name == activeTrack && activeScope != "" && activeScope != "editor:" + name)
        {
            Storage::Set("note:" + activeScope, "");
            for (int i = 0; i < Race::CheckpointCount(); i++)
                Storage::Set("note:" + activeScope + ":checkpoint:" + i, "");
        }
        int index = savedFolders.find(name);
        if (index >= 0) savedFolders.removeAt(index);
        OpenNoteFolder("", "");
        SaveFolderList();
        noteStatus.text = "Deleted " + name + " and its notes.";
    }
    else if (pendingNoteDelete && activeNote >= 0)
    {
        string legacyKey = folderNotes[activeNote].legacyKey;
        folderNotes.removeAt(activeNote);
        SaveFolderNotes();
        if (legacyKey.findFirst("note:") == 0) Storage::Set(legacyKey, "");
        int next = activeNote < int(folderNotes.length()) ? activeNote : int(folderNotes.length()) - 1;
        ShowNote(next);
        RefreshNotesList();
        noteStatus.text = "Note deleted.";
    }
}

void UpdateNotes(bool editing)
{
    string title = editing ? Editor::MapName() : Race::TrackName();
    string oldScope = editing ? (title == "" ? "" : "editor:" + title) : Race::TrackKey();
    if (oldScope != lastNoteScope)
    {
        lastNoteScope = oldScope;
        OpenNoteFolder(title, oldScope);
    }
    bool open = openFolder.Clicked(), folderSubmitted = folderInput.Submitted();
    if (open || folderSubmitted)
    {
        string name = folderSubmitted ? folderInput.text : folderInput.typed;
        if (name == "") noteStatus.text = "Enter a track name first.";
        else
        {
            OpenNoteFolder(name, name == title ? oldScope : "");
            RememberFolder();
        }
    }
    if (currentMapFolder.Clicked()) OpenNoteFolder(title, oldScope);
    if (copyNotesLocation.Clicked() && folderNotes.length() > 0)
    {
        const string path = "%LOCALAPPDATA%\\Ballest\\Saved\\PluginManager\\storage\\shotflix-builder-kit.txt";
        noteStatus.text = Host::SetClipboard(path) ?
            "Path copied. This file holds all tracks. Use Saved tracks above to browse them." :
            "Copy this into File Explorer: " + path;
    }
    if (noteFolders.Changed() && noteFolders.selected > 0 &&
        uint(noteFolders.selected) <= savedFolders.length())
    {
        string name = savedFolders[noteFolders.selected - 1];
        OpenNoteFolder(name, name == title ? oldScope : "");
    }
    if (savedNotes.Changed())
    {
        int index = savedNotes.selected - 1;
        ShowNote(index >= 0 && uint(index) < folderNotes.length() ? index : -1);
        noteStatus.text = "";
    }
    if (newNote.Clicked())
    {
        ShowNote(-1);
        editingNote = true;
        savedNotes.selected = 0;
        if (!editing && Race::CurrentCheckpoint() >= 0)
            noteTitle.value = "Checkpoint " + (Race::CurrentCheckpoint() + 1);
        noteStatus.text = "";
        RefreshNoteActions();
    }
    if (editNote.Clicked() && activeNote >= 0)
    {
        editingNote = true;
        noteStatus.text = "";
        RefreshNoteActions();
    }
    if (cancelEditNote.Clicked()) ShowNote(activeNote);
    if (deleteNote.Clicked() && activeNote >= 0)
    {
        pendingNoteDelete = true;
        noteStatus.text = "Delete “" + folderNotes[activeNote].title + "”?";
        RefreshNoteActions();
    }
    if (deleteFolder.Clicked() && currentNoteFolder != "")
    {
        pendingFolderDelete = true;
        noteStatus.text = "Delete “" + currentNoteFolder + "” and all its notes?";
        RefreshNoteActions();
    }
    if (cancelNoteDelete.Clicked())
    {
        pendingNoteDelete = pendingFolderDelete = false;
        noteStatus.text = "Deletion canceled.";
        RefreshNoteActions();
    }
    if (confirmNoteDelete.Clicked()) DeleteSavedNotes(title, oldScope);
    if (pendingNoteDelete || pendingFolderDelete || !editingNote) return;
    bool save = saveNote.Clicked(), submitted = noteInput.Submitted();
    if (!save && !submitted) return;
    if (currentNoteFolder == "")
    {
        noteStatus.text = "Open a track folder first.";
        return;
    }
    string body = submitted ? noteInput.text : noteInput.typed;
    if (body == "")
    {
        noteStatus.text = "Write a note before saving.";
        return;
    }
    string label = noteTitle.typed;
    if (label == "") label = "Note " + (folderNotes.length() + 1);
    if (activeNote < 0)
    {
        AddLoadedNote(label, body);
        activeNote = int(folderNotes.length()) - 1;
    }
    else
    {
        folderNotes[activeNote].title = label;
        folderNotes[activeNote].body = body;
    }
    SaveFolderNotes();
    RememberFolder();
    ShowNote(activeNote);
    RefreshNotesList();
    noteStatus.text = "Saved in " + currentNoteFolder + ".";
}
