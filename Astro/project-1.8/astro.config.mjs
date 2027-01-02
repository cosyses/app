// @ts-check
import node from '@astrojs/node';
import { defineConfig } from 'astro/config';

// https://astro.build/config
export default defineConfig({
	// Pages are rendered for each request, except those with: export const prerender = true
	output: 'server',
	adapter: node({ mode: 'standalone' }),
});
