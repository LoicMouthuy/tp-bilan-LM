# TP Bilan

Loïc Mouthuy

BTS SIO

<aside>

# Sommaire

</aside>

<aside>

# Environnement de base

</aside>

![image.png](image/6c346428-211c-4d5e-a373-e7715e33ecf3.png)

<aside>

# Script pour Docker

</aside>

Voici un script permettant l’installation de docker et docker-compose en même temp :

```clojure
#!/bin/bash

set -e  
#Permet d'arrêter le script immédiatement si une commande échoue

apt-get update && apt-get install -y curl 
#Met à jour la machine et installe curl

curl -fsSL https://get.docker.com | sh 
#Télécharge le script d'installation de Docker
#-f échoue en cas d'erreur HTTP,-s silencieux,-S affiche les erreurs,-L suit les redirections
#Il ajoute le dépôt Docker et installe docker-ce, docker-ce-cli, containerd et le plugin docker-compose-plugin

systemctl enable --now docker
#Active Docker au démarrage et le lance tout de suite

docker --version && docker compose version
#Vérifie que Docker et Docker Compose sont bien installés
```

Pour utiliser ce script il faudra évidemment donner les droits d’exécution au fichier

Le script permet donc d’afficher les versions de Docker et Docker Compose ce qui permet de s’assurer qu’il sont bien installer sur la machine :

![image.png](image/image.png)

**Attention** : avec ce script, Compose s’utilise avec la commande “docker compose” et non “docker-compose”

<aside>

# Wordpress et Zabbix

</aside>

<aside>

## Installation via Docker Compose

</aside>

Pour simplifier la tâche, nous allons crée un fichier “docker-compose.yml” qui va lancer les deux applications, chacune avec sa base de données. Pour ce faire on va crée un dossier tp-docker :

![image.png](image/image%201.png)

Puis on va crée un fichier intitulé “docker-compose.yml” contenant ceci :

```clojure
services:
  # Section qui liste tous les conteneurs à lancer

  # ========== WORDPRESS ==========

  wordpress-db:
    # Conteneur de la base de données de WordPress
    image: mariadb:11
    # Image Docker utilisée : MariaDB version 11 (téléchargée depuis Docker Hub)
    restart: unless-stopped
    # Relance le conteneur automatiquement après un crash ou un redémarrage de la VM,
    # sauf si je l'ai arrêté moi-même
    environment:
      # Variables d'environnement qui configurent MariaDB au premier démarrage
      MARIADB_DATABASE: wordpress
      # Crée une base de données nommée "wordpress"
      MARIADB_USER: user
      # Crée un utilisateur "user"
      MARIADB_PASSWORD: Sio%2026
      # Mot de passe de l'utilisateur "user"
      MARIADB_ROOT_PASSWORD: Sio%2026
      # Mot de passe de l'administrateur (root) de MariaDB
    volumes:
      - wordpress-db-data:/var/lib/mysql
      # Stocke les fichiers de la base (/var/lib/mysql dans le conteneur)
      # dans le volume "wordpress-db-data" pour ne pas perdre les données

  wordpress:
    # Conteneur de WordPress (serveur web Apache + PHP + WordPress)
    image: wordpress:latest
    # Dernière version de l'image officielle WordPress
    restart: unless-stopped
    # Même règle de redémarrage automatique
    depends_on:
      - wordpress-db
      # Démarre wordpress-db avant ce conteneur
      # (attention : ça attend le démarrage du conteneur, pas que la base soit prête)
    ports:
      - "8080:80"
      # Mapping de ports : port 8080 de la VM -> port 80 du conteneur
      # Format "port_hôte:port_conteneur". On accède à WordPress via http://IP_VM:8080
    environment:
      # Indique à WordPress comment se connecter à sa base
      WORDPRESS_DB_HOST: wordpress-db
      # Adresse de la base : le nom du service suffit, Docker Compose fait la résolution de nom
      WORDPRESS_DB_NAME: wordpress
      # Nom de la base (doit correspondre à MARIADB_DATABASE)
      WORDPRESS_DB_USER: user
      # Utilisateur de la base (doit correspondre à MARIADB_USER)
      WORDPRESS_DB_PASSWORD: Sio%2026
      # Mot de passe (doit correspondre à MARIADB_PASSWORD)
    volumes:
      - wordpress-data:/var/www/html
      # Conserve les fichiers de WordPress (thèmes, extensions, images envoyées)
      # dans le volume "wordpress-data"

  # ========== ZABBIX ==========

  zabbix-db:
    # Conteneur de la base de données de Zabbix
    image: mariadb:10.11
    # MariaDB 10.11 (version LTS), supportée par Zabbix 7.0
    restart: unless-stopped
    command: --character-set-server=utf8mb4 --collation-server=utf8mb4_bin
    # Options passées au démarrage de MariaDB : encodage UTF-8 complet
    # et comparaison sensible à la casse, exigés par Zabbix
    environment:
      MARIADB_DATABASE: zabbix
      # Crée une base "zabbix"
      MARIADB_USER: user
      # Crée un utilisateur "user" (c'est un autre conteneur que celui de WordPress,
      # donc pas de conflit avec l'utilisateur du même nom)
      MARIADB_PASSWORD: Sio%2026
      # Mot de passe de cet utilisateur
      MARIADB_ROOT_PASSWORD: Sio%2026
      # Mot de passe root de MariaDB
    volumes:
      - zabbix-db-data:/var/lib/mysql
      # Stocke les données de la base Zabbix dans le volume "zabbix-db-data"
      # (MariaDB utilise le même dossier que MySQL)

  zabbix-server:
    # Le cerveau de Zabbix : il collecte les données des machines surveillées
    image: zabbix/zabbix-server-mysql:7.0-alpine-latest
    # Image du serveur Zabbix 7.0, version allégée (Alpine Linux)
    # Le "mysql" dans le nom désigne le protocole : elle fonctionne aussi avec MariaDB
    restart: unless-stopped
    depends_on:
      - zabbix-db
      # Démarre la base avant le serveur
    ports:
      - "10051:10051"
      # Port 10051 de la VM -> port 10051 du conteneur
      # C'est le port sur lequel les agents Zabbix envoient leurs données
    environment:
      DB_SERVER_HOST: zabbix-db
      # Adresse de la base de données (le nom du service)
      MYSQL_DATABASE: zabbix
      # Nom de la base à utiliser
      MYSQL_USER: user
      # Utilisateur de la base
      MYSQL_PASSWORD: Sio%2026
      # Mot de passe de l'utilisateur
      MYSQL_ROOT_PASSWORD: Sio%2026
      # Mot de passe root, utilisé au premier démarrage pour créer les tables
      # (les variables restent en MYSQL_* : ce sont les noms attendus par l'image Zabbix)

  zabbix-web:
    # L'interface web de Zabbix (serveur Nginx + PHP)
    image: zabbix/zabbix-web-nginx-mysql:7.0-alpine-latest
    # Image de l'interface web Zabbix 7.0, version Alpine
    restart: unless-stopped
    depends_on:
      - zabbix-server
      # Démarre le serveur Zabbix avant l'interface
    ports:
      - "8081:8080"
      # Port 8081 de la VM -> port 8080 du conteneur
      # On accède à Zabbix via http://IP_VM:8081
    environment:
      ZBX_SERVER_HOST: zabbix-server
      # Adresse du serveur Zabbix auquel l'interface se connecte
      DB_SERVER_HOST: zabbix-db
      # Adresse de la base de données
      MYSQL_DATABASE: zabbix
      MYSQL_USER: user
      MYSQL_PASSWORD: Sio%2026
      # Identifiants de connexion à la base (les mêmes que pour le serveur)
      PHP_TZ: Europe/Paris
      # Fuseau horaire, pour avoir les bonnes heures dans l'interface

volumes:
  # Déclaration des volumes nommés utilisés plus haut
  wordpress-db-data:
  # Données de la base WordPress
  wordpress-data:
  # Fichiers de WordPress
  zabbix-db-data:
  # Données de la base Zabbix
```

Puis on lance tout avec ces deux commandes :

```clojure
docker compose up -d  # démarre les 5 conteneurs en arrière-plan
docker compose ps  # vérifie qu'ils sont tous "running"
```

“docker compose up -d“ va démarrer tout les conteneurs :

![image.png](image/image%202.png)

“docker compose ps” va permettre de voir si tout les containeurs sont up :

![image.png](image/image%203.png)

<aside>

## Test

</aside>

Maintenant que tout nos containeurs sont en marche, nous allons tester la connectivité à Wordpress et Zabbix depuis notre machine.

Tout d’abord nous essayons Wordpress avec notre adresse IP étant 192.168.20.57 et le port utilisé 8080 :

![image.png](image/image%204.png)

On accède bien à la page d’accueil de Wordpress en utilisant “192.168.20.57:8080”.

Maintenant testons Zabbix avec la même IP et le port 8081 :

![image.png](image/image%205.png)

De même, on accède parfaitement à l’interface web de Zabbix en utilisant “192.168.20.57:8081”

<aside>

# Repository github

</aside>

Maintenant que la production est terminé nous allons la pousser sur notre github. Tout d’abord nous créons le repository GitHub :

![image.png](image/image%206.png)

Puis nous installons git et nous “présentons” :

```clojure
apt-get install -y git    
#installe Git

git config --global user.name "LoicMouthuy"   
#Le nom qui apparaitra sur les commit

git config --global user.email "loic.mouthuy437@gmail.com"  
#L'adresse mail associé aux commit
```

Enfin on envoie tout sur le GitHub :

```clojure
git init
# Transforme le dossier en dépôt git : crée un dossier caché .git
# qui va enregistrer l'historique de tes fichiers

git add .
# Ajoute tous les fichiers du dossier (le "." veut dire "tout") à la zone de préparation.
# C'est la sélection de ce qui sera inclus dans le prochain commit

git commit -m "TP Docker"
# Enregistre une version de tes fichiers dans l'historique (un "commit").
# -m permet d'écrire le message qui décrit ce commit, ici entre guillemets
# C'est là que git utilise le user.name et ton user.email

git branch -M main
# Renomme la branche actuelle en "main" (-M force le renommage).
# GitHub utilise "main" comme branche principale, alors que git init peut créer "master"

git remote add origin https://github.com/LoicMouthuy/tp-bilan-LM.git
# Déclare l'adresse de ton repo GitHub et lui donne le nom "origin"
# (nom habituel du dépôt distant).

git push -u origin main
# Envoie ta branche "main" vers GitHub (origin).
# -u mémorise ce lien : les prochaines fois, un simple "git push" suffira
```

Puis on effectue un “git status” pour vérifier que ca à fonctionner (cela doit afficher qu’il n’y a plus rien à valider) :

![image.png](image/image%207.png)

On peut également vérifier que les fichiers on était ajouter sur GitHub :

![image.png](image/image%208.png)
