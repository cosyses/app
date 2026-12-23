export default defineEventHandler(async () => ({ database: databaseName(), notes: await latestNotes() }))
