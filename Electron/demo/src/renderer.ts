import './index.css';
import type { Note } from './api';

const element = <T extends HTMLElement>(id: string) =>
  document.getElementById(id) as T;

function showNotes(notes: Note[]) {
  const items = notes.map((note) => {
    const item = document.createElement('li');
    const time = document.createElement('time');
    time.dateTime = note.created;
    time.textContent = new Date(note.created).toLocaleString();
    item.append(note.text, ' ', time);
    return item;
  });
  element('notes').replaceChildren(...items);
  element('empty').hidden = notes.length > 0;
}

const { versions } = window.demo;
element('electron').textContent = versions.electron;
element('chrome').textContent = versions.chrome;
element('node').textContent = versions.node;

element('form').addEventListener('submit', async (event) => {
  event.preventDefault();
  const input = element<HTMLInputElement>('text');
  showNotes(await window.demo.addNote(input.value));
  input.value = '';
});

showNotes(await window.demo.loadNotes());
