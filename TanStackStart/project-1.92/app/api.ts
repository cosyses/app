import { createStartAPIHandler, defaultAPIFileRouteHandler } from '@tanstack/start/api'

// Answers the addresses below /api with the files in routes/api
export default createStartAPIHandler(defaultAPIFileRouteHandler)
