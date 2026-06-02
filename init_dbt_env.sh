# Charge les variables d'environnement depuis le fichier .env
if [ -f .env ]; then
    export $(grep -v '^#' .env | xargs)
fi

# Vérifie que les variables nécessaires sont définies
if [ -z "$DBT_ACCOUNT" ]; then
    echo "Erreur : Les variables DBT_ACCOUNT ne sont pas définies dans .env"
    exit 1
fi