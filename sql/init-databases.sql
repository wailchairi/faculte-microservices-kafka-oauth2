-- Script d'initialisation MySQL pour le TP3 (Microservices Filiere & Etudiant)
-- A executer dans MySQL Workbench ou mysql CLI en tant que root

CREATE DATABASE IF NOT EXISTS filiere_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS etudiant_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'faculte'@'localhost' IDENTIFIED BY 'faculte123';
GRANT ALL PRIVILEGES ON filiere_db.* TO 'faculte'@'localhost';
GRANT ALL PRIVILEGES ON etudiant_db.* TO 'faculte'@'localhost';
FLUSH PRIVILEGES;

SHOW DATABASES;
