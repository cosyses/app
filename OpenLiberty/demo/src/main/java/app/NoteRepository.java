package app;

import java.util.List;

import jakarta.enterprise.context.ApplicationScoped;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import jakarta.transaction.Transactional;

@ApplicationScoped
@Transactional
public class NoteRepository {

    @PersistenceContext
    private EntityManager entityManager;

    public void add(Note note) {
        this.entityManager.persist(note);
    }

    public List<Note> latest() {
        return this.entityManager.createQuery("select n from Note n order by n.id desc", Note.class)
            .setMaxResults(20)
            .getResultList();
    }

}
