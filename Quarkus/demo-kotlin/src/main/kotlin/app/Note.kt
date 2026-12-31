package app

import java.time.Instant
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.Locale

import io.quarkus.hibernate.orm.panache.kotlin.PanacheCompanion
import io.quarkus.hibernate.orm.panache.kotlin.PanacheEntity
import io.quarkus.panache.common.Sort
import jakarta.persistence.Column
import jakarta.persistence.Entity

@Entity
class Note : PanacheEntity() {

    companion object : PanacheCompanion<Note> {

        private val FORMAT = DateTimeFormatter.ofPattern("d MMM yyyy, HH:mm", Locale.ENGLISH).withZone(ZoneOffset.UTC)

        fun latest(): List<Note> = findAll(Sort.descending("id")).page(0, 20).list()

    }

    @Column(nullable = false, length = 200)
    lateinit var text: String

    @Column(nullable = false)
    var created: Instant = Instant.now()

    fun createdText(): String = FORMAT.format(created)

}
