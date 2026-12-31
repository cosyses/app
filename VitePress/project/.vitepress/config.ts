import { defineConfig } from 'vitepress'

// https://vitepress.dev/reference/site-config
export default defineConfig({
  title: 'My website',
  description: 'A website made with VitePress',
  head: [['link', { rel: 'icon', type: 'image/svg+xml', href: '/favicon.svg' }]],
  srcExclude: ['README.md'],
  themeConfig: {
    // https://vitepress.dev/reference/default-theme-config
    nav: [{ text: 'Home', link: '/' }],
  },
  vite: {
    server: {
      // Host names the development server answers, besides localhost
      allowedHosts: process.env.ALLOWED_HOSTS?.split(',') ?? [],
    },
  },
})
