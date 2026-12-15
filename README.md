# MonBudget — gestion des dépenses personnelles (Ruby on Rails)

PWA de suivi des dépenses et revenus en FCFA, réalisée d'après le cahier des charges
« Sujet 10 » et les maquettes INF 245. Back-end **Ruby on Rails 8**, base **PostgreSQL**,
interface mobile d'abord (360 px), installable sur Android.

## Prérequis

- Ruby 3.2 ou plus (testé pour 3.3)
- PostgreSQL 14 ou plus, démarré
- Bundler (`gem install bundler`)

## Installation

```bash
cd monbudget
bundle install
# si votre PostgreSQL n'utilise pas postgres/postgres sur localhost :
export DB_USERNAME=... DB_PASSWORD=... DB_HOST=...
bin/rails db:create db:migrate db:seed
bin/rails server
```

Ouvrir http://localhost:3000 (le splash redirige vers la connexion).

Comptes créés par `db:seed` :

| Rôle | Identifiant | Mot de passe |
|---|---|---|
| Administrateur | admin@monbudget.cm | Admin2026 |
| Démo (avec données) | demo@monbudget.cm ou 690000000 | Demo2026 |

Changez ces mots de passe avant toute mise en ligne.

**Tester sur un téléphone** (même Wi-Fi) : `bin/rails server -b 0.0.0.0`, puis
`http://IP-DU-PC:3000`. L'installation PWA et le service worker exigent HTTPS
(ou localhost) : pour tester l'installation, utilisez un tunnel HTTPS (ngrok, cloudflared)
ou le déploiement.

**Mot de passe oublié en développement** : l'email est écrit dans `tmp/mails/`
et le lien s'affiche aussi à l'écran de connexion.

## Tests

```bash
bin/rails db:test:prepare
bin/rails test
```

Les tests reprennent les critères d'acceptation du MVP (mot de passe de 6 caractères refusé
avec le bon message, solde 50 000 → 45 000, montant 0 / catégorie absente bloqués,
correction 50 000 → 5 000, confirmation de suppression) et les règles RG1 à RG7.

## Correspondance avec le cahier des charges

| Réf. | Où dans l'application |
|---|---|
| EF1 Compte | Connexion / Inscription (email **ou** téléphone), Mot de passe oublié, Déconnexion (Profil) |
| EF2 / EF3 Dépense / Revenu | Bouton **+** : montant, catégorie (ou source), date (aujourd'hui), description, moyen de paiement |
| EF4 Modifier / supprimer | Détail d'une opération ; suppression avec confirmation |
| EF5 Catégories par défaut | Copiées à l'inscription (liste gérée par l'admin) |
| EF6 Solde | Accueil : solde + revenus / dépenses du mois |
| EF7 Catégories perso | Profil → Mes catégories |
| EF8 Total par catégorie | Accueil (top 4) et Statistiques → Catégories principales (triées) |
| EF9 Recherche / filtres | Transactions : recherche, type, période, catégorie, moyen de paiement, montant min/max |
| EF10 Récurrentes | Profil → Opérations récurrentes ; créées automatiquement à la date prévue |
| EF11 Budget et alertes | Budget : plafond par catégorie, alerte 80 % puis 100 % (cloche + bandeau) |
| EF12 Épargne | Budget → 🎯 : objectif chiffré, date, barre de progression, montant à épargner par mois |
| EF13 Hors ligne | Service worker (pages déjà vues en cache) + file d'attente des saisies hors ligne, synchronisée au retour du réseau |
| EF14 Administration | `/admin` : comptes (recherche, blocage, lien de réinitialisation), catégories par défaut. **Aucun accès aux opérations.** |
| EF15 Portefeuilles | Profil → Portefeuilles : Espèces, Orange Money, MTN MoMo, Banque, soldes et transferts |
| EF16 Comparaison des mois | Statistiques → « Ce mois vs mois dernier » |
| EF17 Export | Transactions → ⤓ : CSV (Excel) ou version imprimable à enregistrer en PDF |

Règles de gestion : RG1 et RG2 (validations du modèle `Operation`), RG3 (solde calculé à
la volée, jamais stocké), RG4 (date future refusée), RG5 (table `budget_alerts` unique par
seuil et par mois), RG6 (réaffectation obligatoire avant suppression d'une catégorie
utilisée), RG7 (toutes les requêtes passent par `current_user`).

Exigences non fonctionnelles : ENF4 (bcrypt, 8 caractères avec lettres et chiffres),
ENF5 (`force_ssl` en production), ENF6 (code PIN à 4 chiffres demandé après 10 min
d'inactivité ; l'empreinte digitale n'est pas gérée), ENF7 (+ → catégorie → Enregistrer),
ENF9 (mise en page à partir de 360 px, manifest + icônes).

## Écarts assumés

- **Stack** : le cahier des charges prévoit React + Node.js (JWT). Cette version utilise
  Rails avec des sessions sécurisées par cookie, à la demande. Le modèle de données et les
  règles sont les mêmes.
- **Graphiques** : classés WON'T dans le cahier, mais présents sur les maquettes. Les
  statistiques affichent un anneau et des barres en CSS pur, **en plus** de la liste
  des totaux par catégorie (EF8).
- **Connexion Google / Apple** (maquette) : non incluse, car hors cahier des charges.
- **Export PDF** : passe par l'impression du navigateur (« Enregistrer en PDF »), sans
  bibliothèque PDF supplémentaire.

## Production

Variables : `DATABASE_URL`, `SECRET_KEY_BASE` (`bin/rails secret`), `APP_HOST`,
`SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `MAIL_FROM`.

```bash
RAILS_ENV=production bin/rails assets:precompile db:migrate db:seed
```

Tâche quotidienne (cron) pour générer les opérations récurrentes, même pour les
utilisateurs qui n'ouvrent pas l'application :

```bash
bin/rails monbudget:recurring
```

Sauvegarde nocturne (ENF3), par exemple :
`pg_dump $DATABASE_URL > backup_$(date +%F).sql`, avec suppression des fichiers de plus de 30 jours.

## Structure

```
app/models        User, Operation, Category, Wallet, Budget, BudgetAlert,
                  SavingsGoal, RecurringOperation, Transfer, Notification
app/controllers   un contrôleur par écran, plus admin/
app/views         écrans (ERB) d'après les maquettes
app/views/pwa     manifest.json et service worker
app/assets        application.css, application.js (sans dépendance)
db/migrate        schéma complet
test/             tests des critères d'acceptation
```
