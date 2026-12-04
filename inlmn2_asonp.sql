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
-- OBS: 5a och 5d använder kolumnen pet.species och måste köras före fördjupningen,
-- (uppgift 9), där kolumnen ersätts av species_id.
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
