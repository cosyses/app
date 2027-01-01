import { REQUEST_CONTEXT } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { AppComponent } from './app.component';

describe('AppComponent', () => {
  it('shows the notes', async () => {
    const page = { database: 'none', notes: [{ id: 1, text: 'First <note>', created: '2025-01-01T00:00:00.000Z' }] };
    await TestBed.configureTestingModule({
      imports: [AppComponent],
      providers: [{ provide: REQUEST_CONTEXT, useValue: page }],
    }).compileComponents();
    const fixture = TestBed.createComponent(AppComponent);
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).querySelector('li')?.textContent).toContain('First <note>');
  });
});
