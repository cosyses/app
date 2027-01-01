import { Component, inject, makeStateKey, REQUEST_CONTEXT, TransferState, VERSION } from '@angular/core';
import type { PageData } from './page-data';

const pageKey = makeStateKey<PageData>('page');

@Component({
  selector: 'app-root',
  templateUrl: './app.component.html',
})
export class AppComponent {
  private readonly state = inject(TransferState);
  // Passed on by server.ts, null in the browser, which gets the data with the page
  private readonly context = inject(REQUEST_CONTEXT, { optional: true }) as PageData | null;

  protected readonly version = VERSION.full;
  protected readonly page = this.context ?? this.state.get(pageKey, { database: 'none', notes: [] });

  constructor() {
    if (this.context) {
      this.state.set(pageKey, this.context);
    }
  }
}
