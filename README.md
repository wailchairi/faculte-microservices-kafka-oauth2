# Gestion de Faculté : Microservices, Kafka et OAuth2 / JWT

Mini-projet du module **Architecture orientée services et APIs** (Master DevOps et Cloud Computing, Université Abdelmalek Essaadi, Faculté Polydisciplinaire à Larache, 2026/2027).

Projet Spring Boot (Java 21) composé de trois microservices indépendants. Les API sont protégées par OAuth2 / JWT (signature RS256, clé publique distribuée par JWKS). Les services Filière et Étudiant ne s'appellent jamais en REST : ils se synchronisent par événements avec Apache Kafka (mode KRaft).

## Architecture

| Service | Port | Rôle | Stockage |
|---|---|---|---|
| `auth-service` | 9000 | Login, refresh, signature RS256, JWKS | Utilisateurs en mémoire |
| `filiere-service` | 8081 | CRUD Filière, publication des événements Kafka | MySQL `filiere_db` |
| `etudiant-service` | 8082 | CRUD Étudiant, consommation Kafka, projection locale des filières | MySQL `etudiant_db` |
| Kafka (KRaft) | 9092 | Journal d'événements | Topic `faculte.filieres.v1` |

Flux : `filiere-service` publie `CREATED`, `UPDATED` ou `DELETED` après chaque commit SQL. `etudiant-service` les lit et tient à jour la table `filieres_snapshot` (un `DELETED` met `active = false`). `GET /api/etudiants/{id}` renvoie l'étudiant avec sa filière imbriquée (`id`, `code`, `libelle`, `active`).

## Structure du dépôt

```text
auth-service/        service d'authentification (clés RSA dans keys/, non versionnées)
filiere-service/     CRUD Filière + producteur Kafka
etudiant-service/    CRUD Étudiant + consommateur Kafka
sql/                 init-databases.sql
postman/             TP3_Postman_Collection.json (tests T01 à T16)
```

## Pré-requis

- JDK 21 (ou plus récent) et IntelliJ IDEA, ou Maven 3.9+
- MySQL 8.x sur le port 3306
- Apache Kafka 3.9.1 (archive binaire `kafka_2.13-3.9.1.tgz`) extrait dans `C:\kafka`
- Postman

Les ports 3306, 9000, 9092, 9093, 8081 et 8082 doivent être libres.

## Démarrage

### 1. Générer les clés RSA

La clé privée n'est pas dans le dépôt. Depuis le dossier `auth-service` :

```bash
cd auth-service
java src/main/java/ma/uae/faculte/auth/util/RsaKeyGenerator.java
```

Les fichiers `keys/private.pem` et `keys/public.pem` sont créés. Ne jamais publier `private.pem`.

### 2. Créer les bases MySQL

Exécuter `sql/init-databases.sql` (MySQL Workbench ou client en ligne de commande). Il crée `filiere_db`, `etudiant_db` et l'utilisateur `faculte` / `faculte123`.

### 3. Configurer et démarrer Kafka (KRaft)

Dans `C:\kafka\config\kraft\server.properties`, vérifier ces lignes :

```properties
listeners=PLAINTEXT://localhost:9092,CONTROLLER://localhost:9093
advertised.listeners=PLAINTEXT://localhost:9092
log.dirs=C:/kafka-data/kraft-logs
```

Au tout premier lancement seulement, formater le stockage :

```cmd
cd /d C:\kafka
bin\windows\kafka-storage.bat random-uuid
bin\windows\kafka-storage.bat format -t VOTRE_UUID -c config\kraft\server.properties
```

Démarrer le broker et laisser la fenêtre ouverte :

```cmd
cd /d C:\kafka
set KAFKA_HEAP_OPTS=-Xmx1G -Xms1G
bin\windows\kafka-server-start.bat config\kraft\server.properties
```

Dans une autre fenêtre, créer le topic :

```cmd
cd /d C:\kafka
set KAFKA_HEAP_OPTS=-Xmx512M -Xms512M
bin\windows\kafka-topics.bat --bootstrap-server localhost:9092 --create --if-not-exists --topic faculte.filieres.v1 --partitions 1 --replication-factor 1
```

Remarques pour Windows :
- Le message « 'wmic' n'est pas reconnu » est évité avec `KAFKA_HEAP_OPTS`.
- Ne pas supprimer un topic : sous Windows, cela arrête le broker.
- Le topic ne doit contenir que des messages JSON du projet (pas de messages de test texte).

### 4. Lancer les applications

Dans IntelliJ (ou avec `mvn spring-boot:run` dans chaque dossier), démarrer dans cet ordre :

1. `AuthApplication` (9000)
2. `FiliereApplication` (8081)
3. `EtudiantApplication` (8082)

## Comptes de démonstration

| Utilisateur | Mot de passe | Rôles |
|---|---|---|
| `admin` | `admin123` | ADMIN, USER |
| `user` | `user123` | USER |

Ces identifiants et les clés RSA sont uniquement destinés à la démonstration.

## Sécurité

- Access token : 15 minutes. Refresh token : 7 jours.
- Claims : `sub`, `iss`, `aud` (`faculte-api`), `exp`, `roles`, `type` (`access` ou `refresh`).
- Les API vérifient la signature avec le JWKS, ainsi que `iss`, `aud` et `type = access` : un refresh token est refusé sur les API métier.

| Action | Sans token | USER | ADMIN |
|---|---|---|---|
| `POST /api/auth/login`, `/refresh`, `GET /.well-known/jwks.json` | 200 | 200 | 200 |
| `GET /api/filieres/{id}`, `GET /api/etudiants/{id}` | 401 | 200 | 200 |
| `GET /api/filieres`, `GET /api/etudiants` (liste) | 401 | 403 | 200 |
| `POST`, `PUT`, `DELETE` | 401 | 403 | 200 / 201 / 204 |

## Tests

- Swagger Filière : http://localhost:8081/swagger-ui/index.html
- Swagger Étudiant : http://localhost:8082/swagger-ui/index.html (bouton **Authorize**, coller seulement l'`accessToken`)
- Postman : importer `postman/TP3_Postman_Collection.json` (16 tests, T01 à T16).

Conseils pour Postman :
- Lancer d'abord **T01** (admin) et **T01b** (user) pour remplir les variables de tokens.
- Les access tokens expirent après 15 minutes : en cas de 401 inattendu, refaire le login.
- Respecter l'ordre de la collection : certains tests dépendent des précédents (T11 supprime la filière avant T12).

## Limites connues

- Kafka en PLAINTEXT, un seul broker, une partition : adapté au poste de développement uniquement.
- Refresh tokens sans rotation ni révocation, utilisateurs en mémoire.
- Pas de Transactional Outbox ni de dead-letter topic : un événement peut être perdu si Kafka tombe juste après le commit.
