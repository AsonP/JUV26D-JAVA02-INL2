-- =====================================================
-- Inlämning 2 – Del A uppg. 3
-- Varje ägare, djur och besök läggs in exakt en gång.
-- Främmande nycklar slås upp via subqueries i stället för hårdkodade id:n.
-- =====================================================
USE vetclinic;

-- Ägare (3 st + jag själv)
INSERT INTO owner (name, phone) VALUES
    ('Anna Berg',   '070-111 11 11'),
    ('Erik Holm',   '070-222 22 22'),
    ('Sara Lind',   '070-333 33 33'),
    ('Peter Arvidsson', '070-444 44 44');   -- jag själv

-- Djur (4 st + mitt eget)
INSERT INTO pet (name, species, owner_id) VALUES
    ('Rex',   'Hund',  (SELECT owner_id FROM owner WHERE phone = '070-111 11 11')),
    ('Misse', 'Katt',  (SELECT owner_id FROM owner WHERE phone = '070-111 11 11')),
    ('Bella', 'Hund',  (SELECT owner_id FROM owner WHERE phone = '070-222 22 22')),
    ('Pelle', 'Kanin', (SELECT owner_id FROM owner WHERE phone = '070-333 33 33')),
    ('Sixten','Katt',  (SELECT owner_id FROM owner WHERE phone = '070-444 44 44'));

-- Besök (6 st + ett för mitt djur)
INSERT INTO visit (pet_id, visit_date, diagnosis, fee) VALUES
    ((SELECT pet_id FROM pet WHERE name = 'Rex'),    '2026-01-10', 'Vaccination',      450),
    ((SELECT pet_id FROM pet WHERE name = 'Rex'),    '2026-03-02', 'Klokklippning',    150),
    ((SELECT pet_id FROM pet WHERE name = 'Misse'),  '2026-02-14', 'Öroninflammation', 600),
    ((SELECT pet_id FROM pet WHERE name = 'Bella'),  '2026-01-20', 'Hälta',            800),
    ((SELECT pet_id FROM pet WHERE name = 'Bella'),  '2026-04-05', 'Kontroll',         300),
    ((SELECT pet_id FROM pet WHERE name = 'Pelle'),  '2026-02-28', 'Tandkontroll',     350),
    ((SELECT pet_id FROM pet WHERE name = 'Sixten'), '2026-11-20', 'Vaccination',      450);

-- Antal rader per tabell
SELECT COUNT(*) AS antal_owner FROM owner;
SELECT COUNT(*) AS antal_pet   FROM pet;
SELECT COUNT(*) AS antal_visit FROM visit;

-- Kontroll: återskapa ursprungliga kalkylbladet med JOIN
SELECT o.name AS owner_name, o.phone AS owner_phone, p.name AS pet_name,
       p.species, v.visit_date, v.diagnosis, v.fee
FROM visit v
JOIN pet   p ON p.pet_id   = v.pet_id
JOIN owner o ON o.owner_id = p.owner_id
ORDER BY o.name, p.name, v.visit_date;
