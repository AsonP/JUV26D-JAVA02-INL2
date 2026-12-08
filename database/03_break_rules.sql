-- =====================================================
-- Inlämning 2 – Del B uppg. 5
-- Medvetna försök att bryta mot reglerna. Alla ska ge fel.
-- Kör en sats i taget (eller med mysql --force) så att skriptet inte stannar.
-- =====================================================
USE vetclinic;

-- 1) FOREIGN KEY: djur med en ägare som inte finns
INSERT INTO pet (name, species, owner_id) VALUES ('Fantom', 'Hund', 999);

-- 2) CHECK: negativ avgift
INSERT INTO visit (pet_id, visit_date, diagnosis, fee)
VALUES ((SELECT pet_id FROM pet WHERE name = 'Rex'), '2026-05-01', 'Kontroll', -100);

-- 3) UNIQUE: ny ägare med ett telefonnummer som redan finns
INSERT INTO owner (name, phone) VALUES ('Kopia Berg', '070-111 11 11');

-- (extra) NOT NULL: djur utan namn
INSERT INTO pet (name, species, owner_id) VALUES (NULL, 'Katt', 1);

-- (extra) FOREIGN KEY åt andra hållet: ta bort en ägare som har djur
DELETE FROM owner WHERE phone = '070-111 11 11';
