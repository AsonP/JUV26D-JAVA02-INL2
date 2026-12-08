package inl2;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/** Entitet för tabellen pet. */
@Entity
@Table(name = "pet")
public class Pet {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)   // AUTO_INCREMENT i MySQL
    @Column(name = "pet_id")
    private Integer id;

    @Column(name = "name", nullable = false, length = 50)
    private String name;

    // Många djur kan ha samma art (främmande nyckel pet.species_id)
    @ManyToOne
    @JoinColumn(name = "species_id", nullable = false)
    private Species species;

    // Många djur kan ha samma ägare (främmande nyckel pet.owner_id)
    @ManyToOne
    @JoinColumn(name = "owner_id", nullable = false)
    private Owner owner;

    protected Pet() {
        // krävs av JPA
    }

    public Integer getId() { return id; }
    public String getName() { return name; }
    public Species getSpecies() { return species; }
    public Owner getOwner() { return owner; }
}
