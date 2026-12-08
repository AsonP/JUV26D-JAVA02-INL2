package inl2;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

/**
 * Samlar inställningarna för databasanslutningen på ett ställe.
 * Adress, användarnamn och lösenord hårdkodas inte, utan läses från miljövariablerna
 * MYSQL_URL, MYSQL_USER och MYSQL_PASS. I IntelliJ sätts de under
 * Run → Edit Configurations → Environment variables, till exempel:
 * MYSQL_URL=jdbc:mysql://localhost:3308/vetclinic;MYSQL_USER=root;MYSQL_PASS=secret
 */
final class DatabaseConfig {

    private DatabaseConfig() {
        // bara statiska metoder
    }

    /** Ny JDBC-anslutning. Den som anropar stänger den med try-with-resources. */
    static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(url(), user(), password());
    }

    static String url() {
        return requiredEnv("MYSQL_URL");
    }

    static String user() {
        return requiredEnv("MYSQL_USER");
    }

    static String password() {
        return requiredEnv("MYSQL_PASS");
    }

    private static String requiredEnv(String name) {
        String value = System.getenv(name);
        if (value == null || value.isBlank()) {
            throw new IllegalStateException("Miljövariabeln " + name
                    + " saknas. Lägg till den under Environment variables i körkonfigurationen.");
        }
        return value;
    }
}
