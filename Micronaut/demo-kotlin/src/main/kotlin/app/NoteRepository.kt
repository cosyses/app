package app

import io.micronaut.data.annotation.Repository
import io.micronaut.data.jpa.repository.JpaRepository

@Repository
interface NoteRepository : JpaRepository<Note, Long>
