// @ts-check
import node from '@astrojs/node';
import { defineConfig } from 'astro/config';

// The address of the application in the browser (.env), also behind a server that offers it with HTTPS. Read by the build
const origin = new URL(process.env.ORIGIN || 'http://localhost:4321');

// https://astro.build/config
export default defineConfig({
	// Pages are rendered for each request, except those with: export const prerender = true
	output: 'server',
	adapter: node({ mode: 'standalone' }),
	security: {
		allowedDomains: [
			{
				protocol: origin.protocol === 'https:' ? 'https' : 'http',
				hostname: origin.hostname,
				...(origin.port && { port: origin.port }),
			},
		],
	},
});
