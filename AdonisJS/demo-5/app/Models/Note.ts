import { BaseModel, column } from '@ioc:Adonis/Lucid/Orm'
import type { DateTime } from 'luxon'

export default class Note extends BaseModel {
  @column({ isPrimary: true })
  public id: number

  @column()
  public text: string

  @column.dateTime({ autoCreate: true })
  public createdAt: DateTime
}
