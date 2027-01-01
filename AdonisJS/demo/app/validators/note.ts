import vine from '@vinejs/vine'

export const noteValidator = vine.create({
  text: vine.string().trim().minLength(1).maxLength(200),
})
