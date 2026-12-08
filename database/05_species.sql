-- =====================================================
-- Inlämning 2 – Fördjupning: tabellen species
-- Ersätter textkolumnen pet.species med en främmande nyckel pet.species_id
-- Kör skriptet en gång, efter 01 och 02.
-- =====================================================
USE vetclinic;

-- Före: arterna som fri text i pet
SELECT DISTINCT species FROM pet;

-- 1) Ny tabell: varje art finns exakt en gång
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
--    WHERE-villkoret gör att IntelliJ inte varnar för UPDATE utan WHERE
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

-- Visar att regeln fungerar: en art som inte finns ger fel 1452
-- INSERT INTO pet (name, species_id, owner_id) VALUES ('Test', 99, 1);
