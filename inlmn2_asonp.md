# Inlämning 2 – Peter Arvidsson (asonp)

Repositoryt innehåller hela projektet: databasen (SQL), Java-koden (JDBC och JPA) och Docker-konfigurationen.
Den här filen samlar svaren på alla uppgifter, resultat, felmeddelanden och SQL-loggar.
All kod finns också utskriven i bilagorna sist i filen, så att inget annat behöver öppnas vid rättningen.

## Projektets struktur

```
inlamning2/
├── inlmn2_asonp.md            ← den här filen: svar, resultat och all kod
├── docker-compose.yaml        MySQL i Docker, port 3308
├── pom.xml                    Maven: mysql-connector-j och hibernate-core
├── .gitignore
├── database/
│   ├── inlmn2_asonp.sql       ← SQL för hela inlämningen (uppgift 2–6 och 9)
│   ├── 01_create_vetclinic.sql   arbetsfiler, se nedan
│   ├── 02_insert_data.sql
│   ├── 03_break_rules.sql
│   ├── 04_transaction.sql
│   └── 05_species.sql
└── src/main/java/inl2/
    ├── DatabaseConfig.java    adress och inloggning från miljövariabler
    ├── PetJdbc.java           uppgift 7 (JDBC) och uppgift 8
    ├── PetJpa.java            uppgift 7 (JPA/Hibernate)
    ├── PetRepository.java     JPA-frågorna
    ├── Pet.java               entiteter
    ├── Species.java
    └── Owner.java
```

**`database/inlmn2_asonp.sql` är den fil som gäller.** Den innehåller alla SQL-satser i uppgiftsordning
och kan köras uppifrån och ned. Den skapar om databasen `vetclinic` från början varje gång.

Filerna `01`–`05` är mina arbetsfiler. Jag körde dem en i taget medan jag gjorde uppgifterna,
och de är sedan samlade i `inlmn2_asonp.sql`. `03_break_rules.sql` innehåller satserna som bryter mot
reglerna i uppgift 5, och den kördes en sats i taget för att få fram felmeddelandena.

## Köra projektet

1. Starta MySQL: `docker compose up -d` i projektets rotmapp.
2. Kör `database/inlmn2_asonp.sql` mot `localhost:3308` (användare `root`), till exempel i IntelliJ:s Database-fönster.
3. Lägg in miljövariablerna i körkonfigurationerna för `PetJdbc` och `PetJpa`
   (**Run → Edit Configurations → Environment variables**):
   ```
   MYSQL_URL=jdbc:mysql://localhost:3308/vetclinic;MYSQL_USER=root;MYSQL_PASS=<lösenord>
   ```
4. Kör `PetJdbc` och `PetJpa`.

Java 27 och Maven används. Beroendena hämtas automatiskt från `pom.xml`.

## Miljö

MySQL körs i en egen container för inlämning 2, startad med Docker Compose (`docker-compose.yaml`).
Den har en egen volym och lyssnar på port 3308, så att den hålls skild från inlämning 1 (port 3307).

```yaml
name: inl2
services:
  db:
    image: mysql:latest
    container_name: inl2-mysql
    environment:
      MYSQL_ROOT_PASSWORD: secret
    ports:
      - "3308:3306"
    volumes:
      - mysql-data:/var/lib/mysql

volumes:
  mysql-data:
    name: inl2_mysql-data
```

```powershell
docker compose up -d
docker compose logs -f db
```

I IntelliJ skapades en datakälla under **Data Sources and Drivers**: MySQL, `localhost`, port `3308`, användare `root`.

---

## Del A: Normalisera

### Uppgift 1 – Upprepning av data och problemet vid uppdatering

I kalkylbladet står Anna Bergs namn och telefonnummer `070-111 11 11` på tre rader, en per besök.
Rex (Hund) står på två rader, och Erik Holm med Bella står också två gånger.
Uppgifter om ägaren och djuret upprepas alltså för varje besök.

Det ger en **uppdateringsanomali**. Om Anna byter telefonnummer måste numret ändras på alla tre raderna.
Missas en rad har databasen två olika nummer för samma person, och man vet inte vilket som stämmer.

Samma upprepning ger två andra problem:

- **Insättningsanomali:** en ny ägare eller ett nytt djur kan inte registreras förrän det finns ett besök.
- **Borttagningsanomali:** tas Sara Linds enda besök bort försvinner också all information om Sara och Pelle.

Lösningen är att dela upp datan i tre tabeller, så att varje ägare, djur och besök lagras en gång:

| Tabell | Kolumner | Relation |
|---|---|---|
| `owner` | `owner_id`, `name`, `phone` | – |
| `pet` | `pet_id`, `name`, `species`, `owner_id` | en ägare har många djur |
| `visit` | `visit_id`, `pet_id`, `visit_date`, `diagnosis`, `fee` | ett djur har många besök |

`visit` pekar bara på djuret. Ägaren nås via `pet`, så ägaren lagras inte en gång till i besöket.

**Normalformer**

- **Första normalformen:** varje cell har ett värde och det finns inga upprepade grupper.
- **Andra normalformen:** alla tabeller har en primärnyckel i en kolumn, så inget attribut kan bero på bara en del av nyckeln.
- **Tredje normalformen:** varje kolumn beskriver bara sin egen tabells nyckel. Ägarens namn och telefon ligger i `owner`, inte i `pet` eller `visit`.

**Varför ingen kopplingstabell?** En ägare kan ha många djur, men varje djur har en ägare.
Det är en ett-till-många-relation, och den löses med den främmande nyckeln `owner_id` i `pet`.
En kopplingstabell, till exempel `pet_owner (owner_id, pet_id)`, behövs först om ett djur kan ha flera ägare,
alltså en många-till-många-relation. Det finns inte i utgångsdatan.

### Uppgift 2 – Skapa databasen och tabellerna

Se uppgift 2 i `database/inlmn2_asonp.sql`. Databasen tas bort om den finns (`DROP DATABASE IF EXISTS vetclinic`) och skapas om.
Alla tre tabeller har en primärnyckel med `AUTO_INCREMENT`. Främmande nycklar:

- `pet.owner_id` → `owner.owner_id` (`fk_pet_owner`)
- `visit.pet_id` → `pet.pet_id` (`fk_visit_pet`)

### Uppgift 3 – Lägg in datan

Varje ägare, djur och besök läggs in med en `INSERT` per rad.
De främmande nycklarna slås upp med subqueries, till exempel
`(SELECT owner_id FROM owner WHERE phone = '070-111 11 11')`, i stället för hårdkodade id-nummer.
Jag lade även till mig själv (Peter Arvidsson) och min katt Sixten med ett besök.

| Tabell | `SELECT COUNT(*)` |
|---|---|
| `owner` | 4 |
| `pet` | 5 |
| `visit` | 7 |

Originaldatan ger 3 ägare, 4 djur och 6 besök. Den egna raden i varje tabell ger 4, 5 och 7.

Som kontroll återskapas kalkylbladet med en `JOIN` över de tre tabellerna:

| owner_name | owner_phone | pet_name | species | visit_date | diagnosis | fee |
|---|---|---|---|---|---|---|
| Anna Berg | 070-111 11 11 | Misse | Katt | 2026-02-14 | Öroninflammation | 600.00 |
| Anna Berg | 070-111 11 11 | Rex | Hund | 2026-01-10 | Vaccination | 450.00 |
| Anna Berg | 070-111 11 11 | Rex | Hund | 2026-03-02 | Klokklippning | 150.00 |
| Erik Holm | 070-222 22 22 | Bella | Hund | 2026-01-20 | Hälta | 800.00 |
| Erik Holm | 070-222 22 22 | Bella | Hund | 2026-04-05 | Kontroll | 300.00 |
| Peter Arvidsson | 070-444 44 44 | Sixten | Katt | 2026-11-20 | Vaccination | 450.00 |
| Sara Lind | 070-333 33 33 | Pelle | Kanin | 2026-02-28 | Tandkontroll | 350.00 |

---

## Del B: Skydda datat

### Uppgift 4 – NOT NULL, UNIQUE och CHECK

Reglerna lades in direkt i `CREATE TABLE` i uppgift 2. De har egna namn, så att felmeddelandena blir lätta att läsa:

| Regel | Definition |
|---|---|
| `pet.name` får inte vara tomt | `name VARCHAR(50) NOT NULL` |
| `owner.phone` måste vara unikt | `CONSTRAINT uq_owner_phone UNIQUE (phone)` |
| `visit.fee` får inte vara negativ | `CONSTRAINT chk_visit_fee CHECK (fee >= 0)` |

### Uppgift 5 – Försök bryta mot reglerna

Satserna står bortkommenterade under uppgift 5 i SQL-filen. De kördes en i taget i IntelliJ,
efter uppgift 4 och före uppgift 9. Felmeddelandena är kopierade från IntelliJ.

**5a – FOREIGN KEY:** ett djur med en ägare som inte finns.

```sql
INSERT INTO pet (name, species, owner_id) VALUES ('Fantom', 'Hund', 999);
```

```
[23000][1452] Cannot add or update a child row: a foreign key constraint fails
(`vetclinic`.`pet`, CONSTRAINT `fk_pet_owner` FOREIGN KEY (`owner_id`) REFERENCES `owner` (`owner_id`))
```

Det finns ingen ägare med `owner_id = 999`, så databasen vägrar skapa ett djur som pekar dit.

**5b – CHECK:** ett besök med negativ avgift.

```sql
INSERT INTO visit (pet_id, visit_date, diagnosis, fee)
VALUES ((SELECT pet_id FROM pet WHERE name = 'Rex'), '2026-05-01', 'Kontroll', -100);
```

```
[HY000][3819] Check constraint 'chk_visit_fee' is violated.
```

**5c – UNIQUE:** en ny ägare med ett telefonnummer som redan finns.

```sql
INSERT INTO owner (name, phone) VALUES ('Kopia Berg', '070-111 11 11');
```

```
[23000][1062] Duplicate entry '070-111 11 11' for key 'owner.uq_owner_phone'
```

Uppgiften kräver två regler. Jag testade även de två andra:

**5d – NOT NULL:** ett djur utan namn.

```sql
INSERT INTO pet (name, species, owner_id) VALUES (NULL, 'Katt', 1);
```

```
[23000][1048] Column 'name' cannot be null
```

**5e – FOREIGN KEY åt andra hållet:** ta bort en ägare som har djur.

```sql
DELETE FROM owner WHERE phone = '070-111 11 11';
```

```
[23000][1451] Cannot delete or update a parent row: a foreign key constraint fails
(`vetclinic`.`pet`, CONSTRAINT `fk_pet_owner` FOREIGN KEY (`owner_id`) REFERENCES `owner` (`owner_id`))
```

Anna Berg äger Rex och Misse. Togs hon bort skulle djuren peka på en ägare som inte finns,
så den främmande nyckeln skyddar även mot borttagning, inte bara mot insättning.

I alla fallen stoppas satsen helt och ingen rad ändras. Felaktig data kan alltså inte komma in i databasen,
oavsett vilket program eller vilken användare som försöker.

### Uppgift 6 – Transaktion

Transaktionen lägger till den nya ägaren Lisa Berg och flyttar Misse till henne:

```sql
START TRANSACTION;

INSERT INTO owner (name, phone) VALUES ('Lisa Berg', '070-555 55 55');

UPDATE pet
SET owner_id = LAST_INSERT_ID()
WHERE name = 'Misse';

COMMIT;
```

`LAST_INSERT_ID()` ger id:t som den nya ägaren just fick, så man behöver inte slå upp det.

| | Djur | Ägare |
|---|---|---|
| Före | Misse | Anna Berg |
| Efter | Misse | Lisa Berg (070-555 55 55) |

Transaktionen gör att de två ändringarna hör ihop. Antingen sparas båda vid `COMMIT`, eller ingen av dem.
Skulle `UPDATE` misslyckas kan man göra `ROLLBACK`, och då finns ingen ny ägare utan djur kvar i databasen.

---

## Del C: Java mot databasen

Java-koden ligger i Maven-projektet, i paketet `inl2`. Hela koden finns i **Bilaga A** sist i filen.

| Fil | Innehåll |
|---|---|
| `PetJdbc.java` | Uppgift 7 (JDBC) och uppgift 8 (`findPetsByName`) |
| `PetJpa.java` | Uppgift 7 (JPA/Hibernate): konfiguration och utskrift |
| `PetRepository.java` | JPA-frågorna mot `pet` |
| `Pet.java`, `Species.java`, `Owner.java` | Entiteter för tabellerna `pet`, `species` och `owner` |
| `DatabaseConfig.java` | Adress och inloggning från miljövariabler, gemensamt för JDBC och JPA |

Beroenden i `pom.xml`: `com.mysql:mysql-connector-j` och `org.hibernate.orm:hibernate-core` (7.4.15.Final).

### Uppgift 7 – Lista alla djur med JDBC och med JPA/Hibernate

**Konfiguration och SQL-loggning i JPA.** Jag använder ingen `persistence.xml`. Konfigurationen byggs i koden
med `PersistenceConfiguration` från JPA 3.2, och där slås SQL-loggningen på:

```java
PersistenceConfiguration config = new PersistenceConfiguration("vetclinic")
        .managedClass(Pet.class)
        .managedClass(Species.class)
        .managedClass(Owner.class)
        .property("jakarta.persistence.jdbc.url", DatabaseConfig.url())
        .property("jakarta.persistence.jdbc.user", DatabaseConfig.user())
        .property("jakarta.persistence.jdbc.password", DatabaseConfig.password())
        .property("jakarta.persistence.schema-generation.database.action", "none")
        .property("hibernate.show_sql", "true")
        .property("hibernate.format_sql", "true")
        .property("hibernate.highlight_sql", "false");
```

`schema-generation.database.action = none` gör att Hibernate aldrig skapar, ändrar eller tar bort tabeller.
Frågorna ligger i `PetRepository`, där varje metod öppnar en egen `EntityManager` med try-with-resources.

#### JDBC

Med JDBC skriver man SQL-frågan själv. Jag lät `PetJdbc` skriva ut frågan innan den körs, så att den går att jämföra med Hibernates logg:

```sql
SELECT p.pet_id, p.name, s.name AS species, o.name AS owner
FROM pet p
JOIN species s ON s.species_id = p.species_id
JOIN owner   o ON o.owner_id   = p.owner_id
ORDER BY p.pet_id
```

Det blir **en** fråga mot databasen.

#### JPA/Hibernate, variant 1: `SELECT p FROM Pet p`

Entiteten `Pet` har två `@ManyToOne`-relationer, `species` och `owner`. Hibernate genererade först den här frågan:

```sql
select
    p1_0.pet_id,
    p1_0.name,
    p1_0.owner_id,
    p1_0.species_id
from
    pet p1_0
order by
    p1_0.pet_id
```

Därefter kom **åtta** frågor till, en för varje ägare och art som ännu inte var laddad:

```sql
select
    o1_0.owner_id,
    o1_0.name,
    o1_0.phone
from
    owner o1_0
where
    o1_0.owner_id=?
```

```sql
select
    s1_0.species_id,
    s1_0.name
from
    species s1_0
where
    s1_0.species_id=?
```

Frågan mot `owner` kördes 5 gånger och frågan mot `species` 3 gånger. Totalt blev det **9 SQL-frågor** för att lista 5 djur.

#### JPA/Hibernate, variant 2: `JOIN FETCH`

```java
SELECT p FROM Pet p JOIN FETCH p.species JOIN FETCH p.owner ORDER BY p.id
```

gav en enda fråga:

```sql
select
    p1_0.pet_id,
    p1_0.name,
    p1_0.owner_id,
    o1_0.owner_id,
    o1_0.name,
    o1_0.phone,
    p1_0.species_id,
    s1_0.species_id,
    s1_0.name
from
    pet p1_0
join
    species s1_0
        on s1_0.species_id=p1_0.species_id
join
    owner o1_0
        on o1_0.owner_id=p1_0.owner_id
order by
    p1_0.pet_id
```

Alla tre varianter gav samma lista:

```
  1   Rex      Hund    Anna Berg
  2   Misse    Katt    Lisa Berg
  3   Bella    Hund    Erik Holm
  4   Pelle    Kanin   Sara Lind
  5   Sixten   Katt    Peter Arvidsson
```

#### Skillnader

- **Vem skriver SQL:en?** I JDBC skriver jag den själv. I JPA skriver jag en JPQL-fråga mot klassen `Pet`,
  och Hibernate översätter den till SQL utifrån annoteringarna i entiteterna.
- **Antal frågor.** JDBC-varianten och `JOIN FETCH` använder en fråga. Den enkla JPA-varianten använder 9.
  `@ManyToOne` hämtas som standard direkt (eager), och utan `JOIN FETCH` gör Hibernate det med en extra
  `SELECT` per ägare och art. Det kallas **N+1-problemet**: 1 fråga för listan plus en per relaterat objekt.
  Med 5 djur märks det inte, men med 10 000 djur blir det tusentals frågor.
- **Eager eller lazy?** Enligt JPA-specifikationen hämtas `@ManyToOne` direkt (eager), och det är det som ger
  de extra frågorna i variant 1. I produktion sätter man ofta `@ManyToOne(fetch = FetchType.LAZY)`, så att
  relationen bara hämtas när den används, och använder `JOIN FETCH` i de frågor där den behövs.
  I min kod skulle lazy dock ge `LazyInitializationException` i variant 1: `PetRepository` stänger sin
  `EntityManager` innan utskriften anropar `p.getSpecies()`, och då går relationen inte längre att hämta.
  Variant 2 fungerar med båda inställningarna, eftersom `JOIN FETCH` hämtar allt i samma fråga.
- **Varför 8 extra och inte 10?** Hibernate har ett minne för objekt som redan har laddats under sessionen
  (persistenskontexten). Hund och Katt hämtas bara en gång, trots att de förekommer två gånger.
  Därför blev det 3 frågor mot `species`. Alla 5 djur har olika ägare, så det blev 5 frågor mot `owner`.
- **Vilka kolumner?** JDBC-frågan hämtar bara de fyra kolumner som skrivs ut. Hibernate hämtar alla mappade
  kolumner för varje entitet, till exempel `phone`, fast den inte används, och `owner_id` och `species_id` två gånger.
- **Namn.** Hibernate använder genererade alias som `p1_0` och `o1_0` i stället för mina `p`, `s` och `o`.
- **Parametrar.** Hibernates extra frågor använder `?`, alltså prepared statements, precis som i uppgift 8.
- **Resultatet** blir objekt (`Pet` med `getSpecies().getName()`) i JPA, men rader och kolumner i ett
  `ResultSet` i JDBC.

### Uppgift 8 – `findPetsByName(String name)` på ett säkert sätt

```java
private static final String SQL_PETS_BY_NAME = """
        SELECT p.pet_id, p.name, s.name AS species, o.name AS owner
        FROM pet p
        JOIN species s ON s.species_id = p.species_id
        JOIN owner   o ON o.owner_id   = p.owner_id
        WHERE p.name = ?
        ORDER BY p.pet_id""";

static void findPetsByName(Connection conn, String name) throws SQLException {
    try (PreparedStatement ps = conn.prepareStatement(SQL_PETS_BY_NAME)) {
        ps.setString(1, name);
        try (ResultSet rs = ps.executeQuery()) {
            // skriv ut raderna
        }
    }
}
```

Namnet sätts in med `ps.setString(1, name)` och skickas till databasen **skilt från SQL-texten**.
Databasen behandlar det därför alltid som ett värde och aldrig som SQL-kod. SQL-texten innehåller ingen
strängkonkatenering.

Metoden anropades två gånger:

```java
findPetsByName(conn, "Misse");
findPetsByName(conn, "Rex' OR '1'='1");
```

```
findPetsByName("Misse"):
  2   Misse    Katt    Lisa Berg

findPetsByName("Rex' OR '1'='1"):
  (inga träffar)
```

Det andra anropet är ett försök till **SQL injection**. Med strängkonkatenering,
`"... WHERE p.name = '" + name + "'"`, hade SQL:en blivit

```sql
WHERE p.name = 'Rex' OR '1'='1'
```

och eftersom `'1'='1'` alltid är sant hade alla djur listats. Med `PreparedStatement` letar databasen i stället
efter ett djur som bokstavligen heter `Rex' OR '1'='1`, och något sådant finns inte.

### Säkerhet och felhantering

Jag har valt en nivå som passar en övningsdatabas på den egna datorn, men som följer samma principer som i produktion.

**1. Inget lösenord i koden.** Adress, användarnamn och lösenord läses från miljövariablerna
`MYSQL_URL`, `MYSQL_USER` och `MYSQL_PASS` i klassen `DatabaseConfig`:

```java
static String url()      { return requiredEnv("MYSQL_URL"); }
static String user()     { return requiredEnv("MYSQL_USER"); }
static String password() { return requiredEnv("MYSQL_PASS"); }
```

I IntelliJ sätts de under **Run → Edit Configurations → Environment variables**:

```
MYSQL_URL=jdbc:mysql://localhost:3308/vetclinic;MYSQL_USER=root;MYSQL_PASS=secret
```

JDBC-klassen hämtar sin anslutning via `DatabaseConfig.getConnection()`, och JPA-konfigurationen
hämtar samma värden med `DatabaseConfig.url()`, `user()` och `password()`.
Lösenordet hamnar därmed aldrig i Java-koden eller i ett repository på GitHub.
Saknas en variabel stoppar programmet med ett tydligt meddelande:

```
Miljövariabeln MYSQL_USER saknas. Lägg till den under Environment variables i körkonfigurationen.
```

**2. SQL injection.** Alla värden från användaren skickas som parametrar (`?`) till `PreparedStatement`, se uppgift 8.
Hibernate gör likadant i sina genererade frågor.

**3. Stäng resurser.** `Connection`, `Statement`, `PreparedStatement` och `ResultSet` öppnas med try-with-resources.
I JPA gäller samma sak för `EntityManagerFactory` och `EntityManager`. Allt stängs automatiskt, även vid fel.
Det förhindrar att anslutningar blir hängande och håller lås i databasen.

**4. Felhantering.** Programmen kraschar inte med en stacktrace, utan fångar felen och skriver ett begripligt meddelande:

| Fel | Hur det fångas | Meddelande |
|---|---|---|
| Miljövariabel saknas | `IllegalStateException` | vilken variabel som saknas |
| Databasen går inte att nå (SQLState `08…`) | `SQLException` | adressen och tips om att kontrollera containern |
| Fel lösenord, fel i SQL m.m. | `SQLException` | felmeddelandet, SQLState och felkod |
| Fel i JPA | `PersistenceException` | felmeddelandet |

**Vad som skulle läggas till i produktion:**

- **Connection pooling**, till exempel HikariCP. I stället för att öppna en ny anslutning för varje anrop
  lånar programmet en färdig anslutning ur en pool och lämnar tillbaka den. Det är snabbare och begränsar
  hur många anslutningar databasen får. Hibernate varnar för detta i loggen
  (`Using built-in connection pool (not intended for production use)`).
- **Egen databasanvändare med begränsade rättigheter** i stället för `root`, till exempel bara
  `SELECT`, `INSERT` och `UPDATE` på `vetclinic`.
- **Lösenordet till containern** i `docker-compose.yml` (`MYSQL_ROOT_PASSWORD: secret`) flyttas till en `.env`-fil
  som inte checkas in.

---

## Del D: Fördjupning

### Uppgift 9 – Tabellen species

Arten låg som fri text i `pet.species`. Den ersattes med en egen tabell och en främmande nyckel i sex steg (se SQL-filen):

1. `CREATE TABLE species` med `UNIQUE` på namnet.
2. `INSERT INTO species (name) SELECT DISTINCT species FROM pet` flyttar över arterna.
3. `ALTER TABLE pet ADD COLUMN species_id`, som får vara tom tills den har fyllts i.
4. `UPDATE pet JOIN species ... SET pet.species_id = species.species_id` matchar texten mot den nya tabellen.
   En kontrollfråga visade att inget djur saknade art (0 rader).
5. `species_id` görs till `NOT NULL` och får den främmande nyckeln `fk_pet_species`.
6. `ALTER TABLE pet DROP COLUMN species` tar bort den gamla textkolumnen.

#### Resultat

| species_id | name |
|---|---|
| 1 | Hund |
| 2 | Kanin |
| 3 | Katt |

| pet_id | pet | species | owner |
|---|---|---|---|
| 1 | Rex | Hund | Anna Berg |
| 2 | Misse | Katt | Lisa Berg |
| 3 | Bella | Hund | Erik Holm |
| 4 | Pelle | Kanin | Sara Lind |
| 5 | Sixten | Katt | Peter Arvidsson |

#### Vilken anomali förhindras?

Med arten som fri text upprepas samma värde på flera rader, och det ger samma problem som i uppgift 1:

- **Uppdateringsanomali:** ett namnbyte, till exempel från "Kanin" till "Tamkanin", måste göras på varje rad.
  Missas en rad finns två namn för samma art. Fri text tillåter också stavningar som "hund", "Hund" och "Hnd",
  som sedan räknas som olika arter i till exempel `GROUP BY`.
- **Insättningsanomali:** en ny art, till exempel "Marsvin", kan inte registreras förrän det finns ett marsvin som patient.
- **Borttagningsanomali:** tas Pelle bort försvinner "Kanin" helt ur databasen.

Med tabellen `species` lagras varje art en gång. Ett namnbyte görs på en rad,
och den främmande nyckeln gör att ett djur bara kan få en art som finns i tabellen.

### Uppgift 10 – När man medvetet kan välja att inte normalisera

Normalisering skyddar mot anomalier, men varje uppdelning kostar en `JOIN` när datan ska läsas.
Man kan medvetet välja att inte normalisera, alltså *denormalisera*, när läsningar är mycket vanligare
än ändringar, eller när man vill spara ett värde som det såg ut vid ett visst tillfälle.

**Exempel 1 – kvitto eller faktura som ögonblicksbild.** När kliniken skriver ut ett kvitto för ett besök
kan ägarens namn och telefonnummer kopieras in i en kvittotabell, trots att de redan finns i `owner`.
Om Anna Berg byter nummer nästa år ska det gamla kvittot fortfarande visa det nummer som gällde då.
Här är upprepningen avsiktlig: kvittot ska *inte* följa med när ägaren ändras.

**Exempel 2 – rapporter och statistik.** En tabell för rapporter kan lagra art, ägarens namn,
datum och avgift på samma rad, ungefär som det ursprungliga kalkylbladet. Rapporten kan då räkna ut
till exempel intäkt per art och månad utan att slå ihop fyra tabeller varje gång. Tabellen fylls på
från de normaliserade tabellerna, till exempel en gång per natt, och ändras aldrig direkt.

Priset är att samma uppgift finns på flera ställen. Man måste därför bestämma vilken tabell som är
den riktiga källan och hur kopian hålls uppdaterad, annars kommer anomalierna från uppgift 1 tillbaka.

---

## Bilaga A: Java-koden

Maven-projekt, paket `inl2`.

Miljövariabler i körkonfigurationen för `PetJdbc` och `PetJpa`:

```
MYSQL_URL=jdbc:mysql://localhost:3308/vetclinic;MYSQL_USER=root;MYSQL_PASS=<lösenord>
```

### pom.xml

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <groupId>se.asonp</groupId>
    <artifactId>juv26d-java02-inl2</artifactId>
    <version>1.0-SNAPSHOT</version>

    <properties>
        <maven.compiler.source>27</maven.compiler.source>
        <maven.compiler.target>27</maven.compiler.target>
        <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
    </properties>

    <dependencies>
        <dependency>
            <groupId>com.mysql</groupId>
            <artifactId>mysql-connector-j</artifactId>
            <version>9.1.0</version>
        </dependency>
        <dependency>
            <groupId>org.hibernate.orm</groupId>
            <artifactId>hibernate-core</artifactId>
            <version>7.4.15.Final</version>
        </dependency>
    </dependencies>

</project>
```

### DatabaseConfig.java

```java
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
```

### PetJdbc.java

```java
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
```

### Pet.java

```java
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
```

### Species.java

```java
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
```

### Owner.java

```java
package inl2;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Entitet för tabellen owner. */
@Entity
@Table(name = "owner")
public class Owner {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "owner_id")
    private Integer id;

    @Column(name = "name", nullable = false, length = 100)
    private String name;

    @Column(name = "phone", nullable = false, unique = true, length = 20)
    private String phone;

    protected Owner() {
        // krävs av JPA
    }

    public Integer getId() { return id; }
    public String getName() { return name; }
    public String getPhone() { return phone; }
}
```

### PetRepository.java

```java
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
```

### PetJpa.java

```java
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
```

---

## Bilaga B: SQL-filen

### database/inlmn2_asonp.sql

```sql
-- =====================================================
-- Inlämning 2 – Veterinärkliniken (vetclinic)
-- Peter Arvidsson (asonp)
--
-- Filen kan köras uppifrån och ned på en tom MySQL-server.
-- Den tar bort och skapar om databasen vetclinic varje gång.
-- Del C (Java) finns i separata .java-filer.
-- Satserna i uppgift 5 bryter medvetet mot reglerna och är därför
-- bortkommenterade. Kör dem en i taget för att se felmeddelandena.
-- =====================================================


-- =====================================================
-- Del A: Normalisera
-- =====================================================

-- -----------------------------------------------------
-- Uppgift 2 – Skapa databasen och tabellerna
-- (reglerna i uppgift 4 ligger direkt i CREATE TABLE)
-- -----------------------------------------------------
DROP DATABASE IF EXISTS vetclinic;
CREATE DATABASE vetclinic CHARACTER SET utf8mb4 COLLATE utf8mb4_swedish_ci;
USE vetclinic;

-- Ägare: en rad per ägare
CREATE TABLE owner (
    owner_id INT AUTO_INCREMENT PRIMARY KEY,
    name     VARCHAR(100) NOT NULL,
    phone    VARCHAR(20)  NOT NULL,
    CONSTRAINT uq_owner_phone UNIQUE (phone)                 -- uppgift 4: owner.phone UNIQUE
);

-- Djur: en rad per djur, pekar på sin ägare
CREATE TABLE pet (
    pet_id   INT AUTO_INCREMENT PRIMARY KEY,
    name     VARCHAR(50) NOT NULL,                           -- uppgift 4: pet.name NOT NULL
    species  VARCHAR(30) NOT NULL,                           -- ersätts av species_id i fördjupningen
    owner_id INT NOT NULL,
    CONSTRAINT fk_pet_owner FOREIGN KEY (owner_id) REFERENCES owner(owner_id)
);

-- Besök: en rad per besök, pekar på djuret (ägaren nås via pet)
CREATE TABLE visit (
    visit_id   INT AUTO_INCREMENT PRIMARY KEY,
    pet_id     INT NOT NULL,
    visit_date DATE NOT NULL,
    diagnosis  VARCHAR(100) NOT NULL,
    fee        DECIMAL(8,2) NOT NULL,
    CONSTRAINT fk_visit_pet FOREIGN KEY (pet_id) REFERENCES pet(pet_id),
    CONSTRAINT chk_visit_fee CHECK (fee >= 0)                -- uppgift 4: fee >= 0
);

SHOW TABLES;


-- -----------------------------------------------------
-- Uppgift 3 – Lägg in data, varje ägare, djur och besök en gång
-- Främmande nycklar slås upp med subqueries i stället för hårdkodade id:n.
-- -----------------------------------------------------
INSERT INTO owner (name, phone) VALUES
    ('Anna Berg', '070-111 11 11'),
    ('Erik Holm', '070-222 22 22'),
    ('Sara Lind', '070-333 33 33'),
    ('Peter Arvidsson', '070-444 44 44');   -- jag själv

INSERT INTO pet (name, species, owner_id) VALUES
    ('Rex',    'Hund',  (SELECT owner_id FROM owner WHERE phone = '070-111 11 11')),
    ('Misse',  'Katt',  (SELECT owner_id FROM owner WHERE phone = '070-111 11 11')),
    ('Bella',  'Hund',  (SELECT owner_id FROM owner WHERE phone = '070-222 22 22')),
    ('Pelle',  'Kanin', (SELECT owner_id FROM owner WHERE phone = '070-333 33 33')),
    ('Sixten', 'Katt',  (SELECT owner_id FROM owner WHERE phone = '070-444 44 44'));   -- mitt djur

INSERT INTO visit (pet_id, visit_date, diagnosis, fee) VALUES
    ((SELECT pet_id FROM pet WHERE name = 'Rex'),    '2026-01-10', 'Vaccination',      450),
    ((SELECT pet_id FROM pet WHERE name = 'Rex'),    '2026-03-02', 'Klokklippning',    150),
    ((SELECT pet_id FROM pet WHERE name = 'Misse'),  '2026-02-14', 'Öroninflammation', 600),
    ((SELECT pet_id FROM pet WHERE name = 'Bella'),  '2026-01-20', 'Hälta',            800),
    ((SELECT pet_id FROM pet WHERE name = 'Bella'),  '2026-04-05', 'Kontroll',         300),
    ((SELECT pet_id FROM pet WHERE name = 'Pelle'),  '2026-02-28', 'Tandkontroll',     350),
    ((SELECT pet_id FROM pet WHERE name = 'Sixten'), '2026-11-20', 'Vaccination',      450);

SELECT COUNT(*) AS antal_owner FROM owner;   -- 4
SELECT COUNT(*) AS antal_pet   FROM pet;     -- 5
SELECT COUNT(*) AS antal_visit FROM visit;   -- 7

-- Kontroll: det ursprungliga kalkylbladet återskapas med JOIN
SELECT o.name AS owner_name, o.phone AS owner_phone, p.name AS pet_name,
       p.species, v.visit_date, v.diagnosis, v.fee
FROM visit v
JOIN pet   p ON p.pet_id   = v.pet_id
JOIN owner o ON o.owner_id = p.owner_id
ORDER BY o.name, p.name, v.visit_date;


-- =====================================================
-- Del B: Skydda datat
-- =====================================================

-- -----------------------------------------------------
-- Uppgift 4 – NOT NULL, UNIQUE och CHECK
-- Reglerna lades in direkt i CREATE TABLE i uppgift 2:
--   pet.name      NOT NULL
--   owner.phone   CONSTRAINT uq_owner_phone UNIQUE
--   visit.fee     CONSTRAINT chk_visit_fee CHECK (fee >= 0)
-- Kontroll av att reglerna finns:
-- -----------------------------------------------------
SHOW CREATE TABLE owner;
SHOW CREATE TABLE pet;
SHOW CREATE TABLE visit;


-- -----------------------------------------------------
-- Uppgift 5 – Försök bryta mot reglerna (felmeddelanden i .md-filen)
-- Bortkommenterade så att filen kan köras i sin helhet.
-- OBS: 5a och 5d använder kolumnen pet.species och måste köras före uppgift 9,
-- där kolumnen ersätts av species_id.
-- -----------------------------------------------------

-- 5a) FOREIGN KEY: djur med en ägare som inte finns
-- INSERT INTO pet (name, species, owner_id) VALUES ('Fantom', 'Hund', 999);

-- 5b) CHECK: negativ avgift
-- INSERT INTO visit (pet_id, visit_date, diagnosis, fee)
-- VALUES ((SELECT pet_id FROM pet WHERE name = 'Rex'), '2026-05-01', 'Kontroll', -100);

-- 5c) UNIQUE: ny ägare med ett telefonnummer som redan finns
-- INSERT INTO owner (name, phone) VALUES ('Kopia Berg', '070-111 11 11');

-- 5d) (extra) NOT NULL: djur utan namn
-- INSERT INTO pet (name, species, owner_id) VALUES (NULL, 'Katt', 1);

-- 5e) (extra) FOREIGN KEY åt andra hållet: ta bort en ägare som har djur
-- DELETE FROM owner WHERE phone = '070-111 11 11';


-- -----------------------------------------------------
-- Uppgift 6 – Transaktion: ny ägare och flytta ett djur till den nya ägaren
-- -----------------------------------------------------
-- Före: Misse ägs av Anna Berg
SELECT p.name AS pet, o.name AS owner
FROM pet p JOIN owner o ON o.owner_id = p.owner_id
WHERE p.name = 'Misse';

START TRANSACTION;

INSERT INTO owner (name, phone) VALUES ('Lisa Berg', '070-555 55 55');

-- LAST_INSERT_ID() ger id:t som den nya ägaren just fick
UPDATE pet
SET owner_id = LAST_INSERT_ID()
WHERE name = 'Misse';

COMMIT;

-- Efter: Misse ägs av Lisa Berg
SELECT p.name AS pet, o.name AS owner, o.phone
FROM pet p JOIN owner o ON o.owner_id = p.owner_id
WHERE p.name = 'Misse';


-- =====================================================
-- Del D: Fördjupning
-- Uppgift 9 – Tabellen species
-- Ersätter textkolumnen pet.species med den främmande nyckeln pet.species_id
-- =====================================================

-- Före: arterna som fri text i pet
SELECT DISTINCT species FROM pet;

-- 1) Ny tabell där varje art finns exakt en gång
CREATE TABLE species (
    species_id INT AUTO_INCREMENT PRIMARY KEY,
    name       VARCHAR(30) NOT NULL,
    CONSTRAINT uq_species_name UNIQUE (name)
);

-- 2) Flytta över befintliga arter från pet (INSERT ... SELECT)
INSERT INTO species (name)
SELECT DISTINCT species FROM pet ORDER BY species;

-- 3) Ny kolumn i pet, tillåter NULL tills den är ifylld
ALTER TABLE pet ADD COLUMN species_id INT NULL AFTER name;

-- 4) Fyll i species_id genom att matcha texten mot species.name (UPDATE med JOIN)
UPDATE pet p
JOIN species s ON s.name = p.species
SET p.species_id = s.species_id
WHERE p.species_id IS NULL;

-- Kontroll: ska ge 0, annars finns djur utan art
SELECT COUNT(*) AS djur_utan_art FROM pet WHERE species_id IS NULL;

-- 5) Gör kolumnen obligatorisk och lägg till främmande nyckel
ALTER TABLE pet
    MODIFY species_id INT NOT NULL,
    ADD CONSTRAINT fk_pet_species FOREIGN KEY (species_id) REFERENCES species(species_id);

-- 6) Ta bort den gamla textkolumnen
ALTER TABLE pet DROP COLUMN species;

-- Efter: arterna hämtas via JOIN
SELECT * FROM species;

SELECT p.pet_id, p.name AS pet, s.name AS species, o.name AS owner
FROM pet p
JOIN species s ON s.species_id = p.species_id
JOIN owner   o ON o.owner_id   = p.owner_id
ORDER BY p.pet_id;

-- Visar att regeln fungerar (bortkommenterad): en art som inte finns ger fel 1452
-- INSERT INTO pet (name, species_id, owner_id) VALUES ('Test', 99, 1);
```

---

## Bilaga C: Övriga projektfiler

### .gitignore

```
# Byggfiler från Maven
target/

# IntelliJ
.idea/
*.iml
out/

# Lokala hemligheter
.env

# Operativsystem
.DS_Store
Thumbs.db
```

`docker-compose.yaml` finns under rubriken *Miljö* i början av filen.
