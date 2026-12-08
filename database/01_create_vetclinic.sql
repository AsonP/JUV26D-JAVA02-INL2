-- =====================================================
-- Inlämning 2 – Del A uppg. 2 + Del B uppg. 4
-- Skapar databasen vetclinic med tabellerna owner, pet, visit
-- Reglerna från uppgift 4 (NOT NULL, UNIQUE, CHECK) ligger direkt i CREATE TABLE
-- =====================================================

DROP DATABASE IF EXISTS vetclinic;
CREATE DATABASE vetclinic CHARACTER SET utf8mb4 COLLATE utf8mb4_swedish_ci;
USE vetclinic;

-- Ägare: en rad per ägare
CREATE TABLE owner (
    owner_id INT AUTO_INCREMENT PRIMARY KEY,
    name     VARCHAR(100) NOT NULL,
    phone    VARCHAR(20)  NOT NULL,
    CONSTRAINT uq_owner_phone UNIQUE (phone)                 -- uppg. 4: owner.phone UNIQUE
);

-- Djur: en rad per djur, pekar på sin ägare
CREATE TABLE pet (
    pet_id   INT AUTO_INCREMENT PRIMARY KEY,
    name     VARCHAR(50) NOT NULL,                           -- uppg. 4: pet.name NOT NULL
    species  VARCHAR(30) NOT NULL,                           -- species får vara text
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
    CONSTRAINT chk_visit_fee CHECK (fee >= 0)                -- uppg. 4: fee >= 0
);

SHOW TABLES;
