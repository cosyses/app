import { createCsrfMiddleware, createStart } from '@tanstack/react-start'

// Refuses forms that were sent by another site. Without this file, TanStack Start only protects its server functions
const csrfMiddleware = createCsrfMiddleware({
  filter: ({ handlerType, request }) => handlerType === 'serverFn' || !['GET', 'HEAD'].includes(request.method),
  // Behind a server with HTTPS, the address of the request is not the one in the browser
  origin: (origin, { request }) => origin === (process.env.ORIGIN || new URL(request.url).origin),
})

export const startInstance = createStart(() => ({ requestMiddleware: [csrfMiddleware] }))
