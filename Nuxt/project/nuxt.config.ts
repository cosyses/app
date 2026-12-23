// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  devtools: { enabled: true },
  devServer: {
    // Host names of .env, Vite reads the same variable
    allowedHosts: process.env.__VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS?.split(',') ?? [],
  },
})
