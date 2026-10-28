-- V2 : compte technique de l'application, avec les droits MINIMUM (principe du moindre privilège).
--
-- Pourquoi ? Jusqu'ici, users-service se connectait à la base avec le compte administrateur
-- (celui qui crée les tables). Si une faille permettait à un attaquant d'exécuter du SQL, il aurait
-- pu tout lire, tout supprimer, voire détruire les tables. Avec ce compte limité, les dégâts possibles
-- se réduisent à ce que l'application a vraiment besoin de faire.
--
-- Qui fait quoi :
--   - le compte propriétaire (POSTGRES_USER) exécute les migrations Flyway : il crée et modifie les tables ;
--   - le compte limité (DB_APP_USER) est celui de l'application au quotidien : il lit et écrit des lignes,
--     et rien d'autre. Il ne peut ni créer, ni modifier, ni supprimer une table.
--
-- Les deux marqueurs « app_user » et « app_password » utilisés plus bas (écrits entre accolades, précédées
-- d'un dollar) sont remplacés par Flyway à partir des variables DB_APP_USER et DB_APP_PASSWORD du fichier .env.
-- Le mot de passe ne doit donc contenir aucune apostrophe.

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '${app_user}') THEN
        CREATE ROLE "${app_user}" LOGIN PASSWORD '${app_password}'
            NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
END
$$;

-- Le droit de « voir » le schéma public (sans pouvoir y créer quoi que ce soit : depuis PostgreSQL 15,
-- ce droit n'est plus accordé à tout le monde par défaut).
GRANT USAGE ON SCHEMA public TO "${app_user}";

-- Strictement ce que fait l'application aujourd'hui sur la table users :
--   SELECT : vérifier une connexion, chercher un doublon
--   INSERT : créer un compte
--   UPDATE : désactiver un compte (administration, plus tard)
-- Pas de DELETE : aucune fonction ne supprime de compte pour l'instant.
-- On l'ajoutera dans une migration V3 le jour où on en aura besoin (et pas avant).
GRANT SELECT, INSERT, UPDATE ON TABLE users TO "${app_user}";
