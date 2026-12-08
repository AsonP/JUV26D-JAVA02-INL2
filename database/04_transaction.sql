-- =====================================================
-- Inlämning 2 – Del B uppg. 6
-- Transaktion: ny ägare + flytta ett djur till den nya ägaren
-- Antingen sker båda ändringarna, eller ingen av dem.
-- =====================================================
USE vetclinic;

-- Före
SELECT p.name AS pet, o.name AS owner FROM pet p JOIN owner o ON o.owner_id = p.owner_id
WHERE p.name = 'Misse';

START TRANSACTION;

INSERT INTO owner (name, phone) VALUES ('Lisa Berg', '070-555 55 55');

-- LAST_INSERT_ID() = id:t som raden ovan just fick
UPDATE pet
SET owner_id = LAST_INSERT_ID()
WHERE name = 'Misse';

COMMIT;

-- Efter
SELECT p.name AS pet, o.name AS owner, o.phone FROM pet p JOIN owner o ON o.owner_id = p.owner_id
WHERE p.name = 'Misse';
