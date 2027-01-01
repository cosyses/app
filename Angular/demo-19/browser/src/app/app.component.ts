import { Component, isDevMode, signal, VERSION } from '@angular/core';
import { DatePipe } from '@angular/common';
import { addNote, loadNotes } from './notes';

@Component({
  imports: [DatePipe],
  selector: 'app-root',
  templateUrl: './app.component.html',
})
export class AppComponent {
  protected readonly version = VERSION.full;
  protected readonly mode = isDevMode() ? 'development' : 'production';
  protected readonly notes = signal(loadNotes());

  protected add(event: Event, input: HTMLInputElement): void {
    event.preventDefault();
    this.notes.update((notes) => addNote(notes, input.value));
    input.value = '';
  }
}
