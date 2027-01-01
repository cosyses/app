import { invoke } from "@tauri-apps/api/core";

interface Note {
  text: string;
  created: number;
}

const element = <T extends HTMLElement>(id: string) =>
  document.getElementById(id) as T;

function showNotes(notes: Note[]) {
  const items = notes.map((note) => {
    const created = new Date(note.created);
    const item = document.createElement("li");
    const time = document.createElement("time");
    time.dateTime = created.toISOString();
    time.textContent = created.toLocaleString();
    item.append(note.text, " ", time);
    return item;
  });
  element("notes").replaceChildren(...items);
  element("empty").hidden = notes.length > 0;
}

// The commands are functions in src-tauri/src/lib.rs
element("form").addEventListener("submit", async (event) => {
  event.preventDefault();
  const input = element<HTMLInputElement>("text");
  showNotes(await invoke<Note[]>("add_note", { text: input.value }));
  input.value = "";
});

const versions = await invoke<{ tauri: string; webview: string }>("versions");
element("tauri").textContent = versions.tauri;
element("webview").textContent = versions.webview;
showNotes(await invoke<Note[]>("load_notes"));
