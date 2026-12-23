import { createRequire } from 'node:module';
import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Header,
  Headers,
  Post,
  Redirect,
  UnprocessableEntityException,
} from '@nestjs/common';
import { AppService } from './app.service.js';
import type { Note } from './notes.js';
import { renderPage } from './page.js';
import { isSameOrigin } from './same-origin.js';

const { version } = createRequire(import.meta.url)(
  '@nestjs/core/package.json',
) as { version: string };

@Controller()
export class AppController {
  constructor(private readonly appService: AppService) {}

  @Get()
  @Header('Content-Type', 'text/html; charset=utf-8')
  async index(): Promise<string> {
    return renderPage({
      framework: 'NestJS',
      version,
      database: this.appService.database(),
      notes: await this.appService.latest(),
    });
  }

  @Post('notes')
  @Redirect('/', 303)
  async add(
    @Body('text') text: unknown,
    @Headers('origin') origin?: string,
    @Headers('host') host?: string,
  ): Promise<void> {
    if (!isSameOrigin(origin, host)) {
      throw new ForbiddenException();
    }
    if (!(await this.appService.add(text))) {
      throw new UnprocessableEntityException('A note has 1 to 200 characters');
    }
  }

  @Get('api/notes')
  latest(): Promise<Note[]> {
    return this.appService.latest();
  }
}
