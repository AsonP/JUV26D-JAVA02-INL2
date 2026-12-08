package inl2;

import jakarta.persistence.EntityManagerFactory;

import java.util.List;

/**
 * Samlar JPA-frågorna mot pet. Varje metod öppnar en egen EntityManager
 * och stänger den med try-with-resources.
 */
public class PetRepository {

    private final EntityManagerFactory emf;

    public PetRepository(EntityManagerFactory emf) {
        this.emf = emf;
    }

    /** Alla djur. Hibernate hämtar art och ägare med extra SELECT-satser (N+1). */
    public List<Pet> findAll() {
        try (var em = emf.createEntityManager()) {
            return em.createQuery("SELECT p FROM Pet p ORDER BY p.id", Pet.class)
                     .getResultList();
        }
    }

    /** Alla djur med art och ägare i en enda SELECT (JOIN FETCH). */
    public List<Pet> findAllWithSpeciesAndOwner() {
        try (var em = emf.createEntityManager()) {
            return em.createQuery("""
                            SELECT p FROM Pet p
                            JOIN FETCH p.species
                            JOIN FETCH p.owner
                            ORDER BY p.id""", Pet.class)
                     .getResultList();
        }
    }
}
