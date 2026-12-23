import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { App } from 'supertest/types.js';
import { AppModule } from './../src/app.module.js';

describe('AppController (e2e)', () => {
  let app: INestApplication<App>;

  beforeAll(async () => {
    // A database of its own, not that of .env
    delete process.env.DATABASE_URL;
    process.env.SQLITE_PATH = ':memory:';

    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    await app.init();
  });

  const post = (text: string) =>
    request(app.getHttpServer()).post('/notes').type('form').send({ text });

  it('adds a note', async () => {
    await post('First <note>').expect(303);
    await request(app.getHttpServer())
      .get('/')
      .expect(200)
      .expect(/First &lt;note&gt;/);
  });

  it('refuses an empty note', async () => {
    await post(' ').expect(422);
  });

  it('refuses other sites', async () => {
    await post('Note').set('Origin', 'http://evil.example').expect(403);
  });

  afterAll(async () => {
    await app.close();
  });
});
