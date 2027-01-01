import { contextBridge, ipcRenderer } from 'electron';
import type { DemoApi } from './api';

// The page gets these functions only, neither Node.js nor ipcRenderer itself
const demo: DemoApi = {
  versions: {
    electron: process.versions.electron,
    chrome: process.versions.chrome,
    node: process.versions.node,
  },
  loadNotes: () => ipcRenderer.invoke('notes:load'),
  addNote: (text) => ipcRenderer.invoke('notes:add', text),
};

contextBridge.exposeInMainWorld('demo', demo);
