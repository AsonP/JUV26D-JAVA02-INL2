package inl2;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;

/**
 * Inlämning 2, del C.
 * Uppgift 7: listar alla djur med JDBC.
 * Uppgift 8: findPetsByName(String name) med PreparedStatement, utan strängkonkatenering.
 *
 * Säkerhet:
 *  - Inloggningen läses från miljövariabler via DatabaseConfig, inte från koden.
 *  - Alla värden från användaren skickas som parametrar (?) till PreparedStatement.
 *  - Connection, Statement och ResultSet stängs med try-with-resources.
 *  - Fel fångas och visas som begripliga meddelanden i stället för en krasch.
 */
public class PetJdbc {

    // SQL:en skrivs ut innan den körs, så att den kan jämföras med Hibernates logg
    private static final String SQL_ALL_PETS = """
            SELECT p.pet_id, p.name, s.name AS species, o.name AS owner
            FROM pet p
            JOIN species s ON s.species_id = p.species_id
            JOIN owner   o ON o.owner_id   = p.owner_id
            ORDER BY p.pet_id""";

    private static final String SQL_PETS_BY_NAME = """
            SELECT p.pet_id, p.name, s.name AS species, o.name AS owner
            FROM pet p
            JOIN species s ON s.species_id = p.species_id
            JOIN owner   o ON o.owner_id   = p.owner_id
            WHERE p.name = ?
            ORDER BY p.pet_id""";

    public static void main(String[] args) {
        try (Connection conn = DatabaseConfig.getConnection()) {

            // Uppgift 7
            listAllPets(conn);

            // Uppgift 8: vanligt anrop
            findPetsByName(conn, "Misse");

            // Uppgift 8: försök till SQL injection, ska ge 0 träffar
            findPetsByName(conn, "Rex' OR '1'='1");

        } catch (IllegalStateException e) {
            // Miljövariabel saknas
            System.err.println(e.getMessage());
        } catch (SQLException e) {
            if (e.getSQLState() != null && e.getSQLState().startsWith("08")) {
                System.err.println("Kunde inte ansluta till databasen på " + DatabaseConfig.url());
                System.err.println("Kontrollera att containern inl2-mysql är igång (docker ps).");
            } else {
                System.err.println("Databasfel: " + e.getMessage());
            }
            System.err.println("SQLState: " + e.getSQLState() + ", felkod: " + e.getErrorCode());
        }
    }

    /** Uppgift 7: alla djur med art och ägare, en enda SELECT med JOIN. */
    static void listAllPets(Connection conn) throws SQLException {
        System.out.println("JDBC SQL:");
        System.out.println(SQL_ALL_PETS);
        System.out.println();

        try (Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(SQL_ALL_PETS)) {
            System.out.println("Alla djur (JDBC):");
            printRows(rs);
        }
        System.out.println();
    }

    /**
     * Uppgift 8: hittar djur med ett visst namn.
     * Namnet skickas som parameter till PreparedStatement (?), inte som en del av SQL-texten.
     * Databasen behandlar därför alltid värdet som data, aldrig som SQL-kod.
     */
    static void findPetsByName(Connection conn, String name) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(SQL_PETS_BY_NAME)) {
            ps.setString(1, name);

            try (ResultSet rs = ps.executeQuery()) {
                System.out.println("findPetsByName(\"" + name + "\"):");
                int count = printRows(rs);
                if (count == 0) {
                    System.out.println("  (inga träffar)");
                }
            }
        }
        System.out.println();
    }

    /** Skriver ut raderna och returnerar antalet. */
    private static int printRows(ResultSet rs) throws SQLException {
        int count = 0;
        while (rs.next()) {
            System.out.printf("  %-3d %-8s %-7s %s%n",
                    rs.getInt("pet_id"),
                    rs.getString("name"),
                    rs.getString("species"),
                    rs.getString("owner"));
            count++;
        }
        return count;
    }
}
