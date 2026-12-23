import { REQUEST_CONTEXT } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { App } from './app';

describe('App', () => {
  it('shows the notes', async () => {
    const page = { database: 'none', notes: [{ id: 1, text: 'First <note>', created: '2026-01-01T00:00:00.000Z' }] };
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [{ provide: REQUEST_CONTEXT, useValue: page }],
    }).compileComponents();
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('li')?.textContent).toContain('First <note>');
  });
});
