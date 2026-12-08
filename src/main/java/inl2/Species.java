package inl2;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Entitet för tabellen species. */
@Entity
@Table(name = "species")
public class Species {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "species_id")
    private Integer id;

    @Column(name = "name", nullable = false, unique = true, length = 30)
    private String name;

    protected Species() {
        // krävs av JPA
    }

    public Integer getId() { return id; }
    public String getName() { return name; }
}
