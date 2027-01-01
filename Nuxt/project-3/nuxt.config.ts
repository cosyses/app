import { isIP } from 'node:net'

// Host names of .env
const allowedHosts = process.env.__VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS?.split(',') ?? []

// https://nuxt.com/docs/3.x/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2024-11-01',
  // The directories of Nuxt 4, with the pages in app
  future: { compatibilityVersion: 4 },
  devtools: { enabled: true },
  vite: {
    server: { allowedHosts },
    plugins: [
      {
        // The development server of Nuxt 3.15 answers every host name, so another site could read the application and
        // its source through a name of its own that leads here (DNS rebinding). All requests pass Vite first
        name: 'allowed-hosts',
        configureServer(server) {
          server.middlewares.stack.unshift({
            route: '',
            handle: (request, response, next) => {
              const host = (request.headers.host ?? '').replace(/:\d+$/, '')
              const isAddress = isIP(host.replace(/^\[|\]$/g, '')) > 0
              if (isAddress || host === 'localhost' || host.endsWith('.localhost') || allowedHosts.includes(host)) {
                next()
              } else {
                response.writeHead(403, { 'Content-Type': 'text/plain' }).end('This host is not allowed.')
              }
            },
          } satisfies { route: string, handle: import('vite').Connect.NextHandleFunction })
        },
      },
      {
        // Nuxt 3.15 asks the development server for files by their path in the project (/app.vue). Vite 6.4 keeps the
        // files it may load with their full path, and would refuse them
        name: 'imported-files-by-short-path',
        configResolved(config) {
          const { root, safeModulePaths } = config as unknown as { root: string, safeModulePaths: Set<string> }
          const has = safeModulePaths.has.bind(safeModulePaths)
          safeModulePaths.has = path => has(path) || has(root + path)
        },
      },
    ],
  },
})
