import vine from '@vinejs/vine'

export const noteValidator = vine.compile(
  vine.object({
    text: vine.string().trim().minLength(1).maxLength(200),
  })
)
