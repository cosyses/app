import { Injectable } from '@nestjs/common';
import { addNote, databaseName, latestNotes, type Note } from './notes';

@Injectable()
export class AppService {
  database(): string {
    return databaseName();
  }

  latest(): Promise<Note[]> {
    return latestNotes();
  }

  add(text: unknown): Promise<boolean> {
    return addNote(text);
  }
}
