export interface Note {
  text: string;
  created: string;
}

/** What the window may use of the system, provided by preload.ts */
export interface DemoApi {
  versions: { electron: string; chrome: string; node: string };
  loadNotes: () => Promise<Note[]>;
  addNote: (text: string) => Promise<Note[]>;
}

declare global {
  interface Window {
    demo: DemoApi;
  }
}
