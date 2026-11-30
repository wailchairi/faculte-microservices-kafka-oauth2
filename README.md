# Gestion de Faculté — Microservices, Kafka & OAuth2/JWT

Projet Spring Boot (Java 21) composé de trois microservices indépendants avec authentification OAuth2/JWT (RS256 + JWKS) et synchronisation asynchrone via Apache Kafka (KRaft).

## Services

- `auth-service` (port `9000`) : authentification (`/api/auth/login`, `/api/auth/refresh`) et exposition de la clé publique (`/.well-known/jwks.json`)
- `filiere-service` (port `8081`) : CRUD Filières (`filiere_db`) et publication d'événements sur le topic `faculte.filieres.v1`
- `etudiant-service` (port `8082`) : CRUD Étudiants (`etudiant_db`), consommation Kafka et projection locale `filieres_snapshot`

## Démarrage rapide

### 1. Générer les clés RSA
```bash
cd auth-service
java src/main/java/ma/uae/faculte/auth/util/RsaKeyGenerator.java
```

### 2. Créer les bases MySQL
Exécuter `sql/init-databases.sql` sur MySQL (port `3306`).

### 3. Démarrer Kafka (KRaft) et créer le topic
```cmd
cd /d C:\kafka
bin\windows\kafka-server-start.bat config\kraft\server.properties
```
```cmd
cd /d C:\kafka
bin\windows\kafka-topics.bat --bootstrap-server localhost:9092 --create --if-not-exists --topic faculte.filieres.v1 --partitions 1 --replication-factor 1
```

### 4. Lancer les applications
Démarrer dans l'ordre : `AuthApplication` (`9000`), `FiliereApplication` (`8081`), `EtudiantApplication` (`8082`).

### 5. Tester
- Swagger Filière : `http://localhost:8081/swagger-ui/index.html`
- Swagger Étudiant : `http://localhost:8082/swagger-ui/index.html`
- Collection Postman : `postman/TP3_Postman_Collection.json`
