package inl2;

import jakarta.persistence.EntityManagerFactory;
import jakarta.persistence.Persistence;
import jakarta.persistence.PersistenceConfiguration;
import jakarta.persistence.PersistenceException;

import java.util.List;

/**
 * Inlämning 2, del C, uppgift 7: listar alla djur med JPA/Hibernate.
 *
 * Konfigurationen byggs i koden med PersistenceConfiguration (JPA 3.2) i stället för
 * persistence.xml. Adress och inloggning hämtas från miljövariabler via DatabaseConfig.
 *
 * Två varianter körs, så att skillnaden i genererad SQL syns i loggen:
 *   1. SELECT p FROM Pet p                                       – art och ägare hämtas med extra SELECT-satser
 *   2. SELECT p FROM Pet p JOIN FETCH p.species JOIN FETCH p.owner – allt i en SELECT, som JDBC-varianten
 */
public class PetJpa {

    public static void main(String[] args) {
        try {
            PersistenceConfiguration config = new PersistenceConfiguration("vetclinic")
                    .managedClass(Pet.class)
                    .managedClass(Species.class)
                    .managedClass(Owner.class)
                    .property("jakarta.persistence.jdbc.url", DatabaseConfig.url())
                    .property("jakarta.persistence.jdbc.user", DatabaseConfig.user())
                    .property("jakarta.persistence.jdbc.password", DatabaseConfig.password())
                    // Tabellerna finns redan: Hibernate får inte skapa, ändra eller ta bort något
                    .property("jakarta.persistence.schema-generation.database.action", "none")
                    // SQL-loggning (uppgift 7)
                    .property("hibernate.show_sql", "true")
                    .property("hibernate.format_sql", "true")
                    .property("hibernate.highlight_sql", "false");

            try (EntityManagerFactory emf = Persistence.createEntityManagerFactory(config)) {
                var repository = new PetRepository(emf);

                System.out.println("=== Variant 1: SELECT p FROM Pet p ===");
                printPets(repository.findAll());

                System.out.println();
                System.out.println("=== Variant 2: JOIN FETCH ===");
                printPets(repository.findAllWithSpeciesAndOwner());
            }

        } catch (IllegalStateException e) {
            // Miljövariabel saknas
            System.err.println(e.getMessage());
        } catch (PersistenceException e) {
            // Till exempel att databasen inte går att nå eller att en tabell saknas
            System.err.println("JPA-fel: " + e.getMessage());
        }
    }

    private static void printPets(List<Pet> pets) {
        System.out.println("Alla djur (JPA):");
        for (Pet p : pets) {
            System.out.printf("  %-3d %-8s %-7s %s%n",
                    p.getId(),
                    p.getName(),
                    p.getSpecies().getName(),
                    p.getOwner().getName());
        }
    }
}
