import { Test, TestingModule } from '@nestjs/testing';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';

describe('AppController', () => {
  let appController: AppController;

  beforeEach(async () => {
    const app: TestingModule = await Test.createTestingModule({
      controllers: [AppController],
      providers: [
        {
          provide: AppService,
          useValue: {
            database: () => 'none',
            latest: () =>
              Promise.resolve([
                { id: 1, text: '<b>', created: '2026-01-01T00:00:00.000Z' },
              ]),
          },
        },
      ],
    }).compile();

    appController = app.get<AppController>(AppController);
  });

  it('shows the notes', async () => {
    expect(await appController.index()).toContain('&lt;b&gt;');
  });
});
