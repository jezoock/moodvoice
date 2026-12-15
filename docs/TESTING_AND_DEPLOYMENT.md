# MoodVoice — Guide Complet de Test, Estimation des Coûts & Déploiement

Ce guide rassemble toutes les étapes pour **tester MoodVoice de bout en bout** (du mode navigateur 100 % mocké jusqu'à la stack réelle PostgreSQL + Twilio/MessageBird + APNs/FCM + modèle ONNX personnalisé), **estimer précisément les coûts** de mise en place, et préparer la mise en production.

---

## 1. Vue d'ensemble des niveaux de test

```mermaid
flowchart LR
    M1["Niveau 1 : Web Preview (Mock local)"] --> M2["Niveau 2 : Tauri 2 Desktop (Rust + SQLCipher + ONNX)"]
    M2 --> M3["Niveau 3 : Tauri 2 + API Axum réelle (Mémoire ou Postgres)"]
    M3 --> M4["Niveau 4 : API + Vrais fournisseurs (Twilio / APNs / FCM)"]
```

| Niveau | Frontend | Core local (SQLCipher, Audio, ONNX) | Backend Cloud (Axum + Postgres) | SMS & Push externes | Coût |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **0 — Tests auto** | Vitest + Playwright | Rust unit/integ (`mv-core`) | Axum en mémoire + mocks HTTP | Mocks HTTP locaux | **0 €** |
| **1 — Web Preview** | Vite (`localhost:5173`) | Mock mémoire (`apps/app/src/lib/tauri/client.ts`) | Simulé en mémoire | Simulé | **0 €** |
| **2 — Desktop Edge** | Tauri 2 natif | **Réel** (SQLCipher, `cpal`, `tract-onnx`) | Non requis (100 % local) | Repli SMS/Tel OS | **0 €** |
| **3 — Full Local** | Tauri 2 natif | **Réel** | **Réel** (Axum + Postgres 16 Docker) | Mode Sandbox API | **0 €** |
| **4 — Prod / Staging** | Tauri 2 + Mobile | **Réel** (+ ONNX custom optionnel) | **Réel** (Fly.io + Postgres managé) | **Réel** (Twilio/Bird, APNs, FCM) | Variable (voir §4) |

---

## 2. Prérequis

- **Node.js ≥ 22.12** et **pnpm** (`corepack enable && corepack prepare pnpm@latest --activate`)
- **Rust stable** (`rustup`, `cargo`, `rustc`) — requis à partir du Niveau 2
- **Dépendances système Desktop (Tauri 2)** :
  - **Linux (Ubuntu/Debian)** :
    ```bash
    sudo apt-get update
    sudo apt-get install -y libwebkit2gtk-4.1-dev libgtk-3-dev libayatana-appindicator3-dev librsvg2-dev libssl-dev libasound2-dev pkg-config
    ```
  - **macOS** : Xcode Command Line Tools (`xcode-select --install`)
  - **Windows** : Microsoft Visual Studio C++ Build Tools + WebView2 (préinstallé sur Windows 11)
- **Docker & Docker Compose** — uniquement requis pour le Niveau 3B (PostgreSQL 16 + Redis)

### Installation initiale

```bash
git clone https://github.com/jezoock/moodvoice.git
cd moodvoice
pnpm install
pnpm build:all
```

---

## 3. Étapes de test (avec ou sans mock backend)

### Niveau 0 — Suite de tests automatisés complète

```bash
# Tests unitaires & intégration (Theme + Stencil UI + Svelte + Rust mv-core + Axum API)
pnpm test

# Vérification TypeScript & Svelte 5
pnpm typecheck

# Lint Rust strict
cargo clippy --workspace --all-targets -- -D warnings

# Tests E2E Playwright cross-device (Desktop 1280x800 + Mobile 390x844 tactile)
pnpm --filter @moodvoice/app exec playwright install chromium
pnpm test:e2e
```

---

### Niveau 1 — Test rapide 100 % mocké (Navigateur / Web Preview)

Idéal pour tester l'UX, le design system `dot-stash`, les thèmes Dark/Light Neuromorphic, les 3 tons adaptatifs, la bascule **FR / EN** et tous les écrans Epics 1–7 sans lancer Rust ni serveur :

```bash
pnpm build:theme && pnpm build:ui
pnpm dev:web
```

Ouvre `http://localhost:5173`. La pastille en haut affiche **`Web Preview`** (ou **`Aperçu Web`**) et les données restent en mémoire (réinitialisées au rechargement).

#### Parcours manuel recommandé
1. **Bascule FR / EN** : clique sur **`FR`** dans la barre du haut → toute l'interface, les composants Stencil (`Effacer`, `Inspirez`) et les réponses du coach basculent en français.
2. **Urgence sans connexion (FR22)** : avant le PIN, clique sur la croix rouge (`mv-crisis-dock`) → passage forcé en ton **clinique**, affichage **3114** / **112** (FR), filtre US (**988**) / UK (**116 123**).
3. **Onboarding complet (Epic 1)** : PIN 6 chiffres → 3 slides → choix Edge/Cloud + consentement biométrique BIPA + reçu horodaté UTC → recherche opt-out/in → Cercle de confiance (`Maya`, `+33 6 12 34 56 78`) → avertissements bien-être.
4. **Check-In vocal (Epic 2)** : démarre et arrête `<mv-voice-orb>` → Score de disponibilité (1–10), carte **Quiet Coach**, confirmation d'émotion + note, tableau de bord.
5. **Thèmes, Tendances & Respiration (Epic 3)** : bascule Sombre ↔ Clair, onglet **Tendances** (`<mv-pattern-timeline>`, playlists, `<mv-breathing-pacer>`).
6. **Alertes, Heures calmes & Widgets (Epic 6)** : onglet **Alertes** → simule *Rappel matinal* à `23:15` + NPD (**Retenue**) puis *Contrôle de crise* (**Envoyée · Priorité crise active**). Vérifie que le Widget n'affiche que le score sans label d'émotion.
7. **Données & Effacement RGPD (Epic 5)** : onglet **Données** → **Exporter CSV/JSON/.md**, puis **Demander l'effacement complet…** → saisir `DELETE`.

---

### Niveau 2 — Test natif Desktop Tauri 2 (Vrai Rust + SQLCipher + ONNX, SANS backend)

Exécute le vrai moteur local `mv-core` : base **SQLCipher AES-256**, trousseau OS, capture micro native **`cpal`**, MFCC **`rustfft`**, inférence **`tract-onnx`**, `widget_snapshot.json` et icône **System Tray**.

```bash
pnpm build:theme && pnpm build:ui
pnpm dev:tauri
```

- La pastille affiche **`Tauri 2`**.
- Clique sur **`Vérifier le moteur chiffré`** sur le tableau de bord pour valider SQLCipher AES-256, MFCC (`118×13`) et `tract-onnx`.
- Teste un vrai enregistrement vocal au micro (tampon RAM détruit automatiquement après analyse — NFR10).

---

### Niveau 3 — Test complet SANS mock backend (Vraie API Axum + Sync + Cloud SER)

#### Option 3A — API Axum locale en mémoire (zéro Docker)

Terminal 1 :
```bash
RUST_LOG=info cargo run -p moodvoice-api
```
Vérification :
```bash
curl http://localhost:8085/health
# {"status":"ok","service":"moodvoice-api","version":"0.1.0","storage":"in-memory","ml_model":"embedded moodvoice_ser_v1.onnx"}
```
Terminal 2 :
```bash
pnpm dev:tauri
```

#### Option 3B — API Axum + PostgreSQL 16 + Redis (Docker Compose)

Tout-en-un via le [docker-compose.yml](../docker-compose.yml) racine :
```bash
docker compose up --build
```

Ou PostgreSQL/Redis en Docker + API en natif Cargo :
```bash
docker compose -f services/api/docker-compose.yaml up -d
DATABASE_URL="postgres://moodvoice:moodvoice_dev_password@localhost:5432/moodvoice" \
JWT_SECRET="mon-secret-local-dev-au-moins-32-caracteres" \
REQUIRE_AUTH_FOR_SER="true" \
cargo run -p moodvoice-api
```

Les migrations SQLx (`0001_init.sql` et `0002_push_tokens.sql`) s'appliquent automatiquement au démarrage (`"storage":"postgresql"` sur `/health`).

#### Scénarios backend réels à tester
1. **Compte Cloud & Sync** : onglet **Données** → *Créer un compte Cloud* (`http://localhost:8085`) → vérifie la synchro multi-appareils dans PostgreSQL.
2. **Mode Cloud SER + BIPA Gate** : bascule sur **Cloud (RAM uniquement)** dans **Données**, puis fais un Check-In vocal.
3. **Repli zéro-perte Cloud → Edge** : coupe `moodvoice-api` (`Ctrl+C`) puis fais un Check-In en mode Cloud → l'enregistrement reste en RAM et tu peux basculer en local sans réenregistrer.
4. **Effacement RGPD complet** : relance l'API et lance la suppression `DELETE` → efface le coffre local ET la ligne utilisateur PostgreSQL en cascade (`DELETE /v1/account`).

---

### Niveau 4 — Vrais fournisseurs externes (Twilio, MessageBird, APNs, FCM) & ONNX custom

Copie [services/api/.env.example](../services/api/.env.example) et exporte les variables souhaitées :

- **SMS Crise Twilio + failover MessageBird** :
  ```bash
  export TWILIO_ACCOUNT_SID="ACxxxxxxxx"
  export TWILIO_AUTH_TOKEN="xxxxxxxx"
  export TWILIO_FROM_NUMBER="+33XXXXXXXXX"
  export MESSAGEBIRD_API_KEY="live_xxxxxxxx" # optionnel (failover automatique)
  ```
- **Push Notifications APNs (iOS) & FCM HTTP v1 (Android)** :
  ```bash
  export FCM_PROJECT_ID="moodvoice-prod"
  export FCM_ACCESS_TOKEN="ya29.xxxxxxxx"
  export APNS_BUNDLE_ID="com.moodvoice.app"
  export APNS_SANDBOX="true"
  export APNS_KEY_ID="ABC1234567"
  export APNS_TEAM_ID="DEF8901234"
  export APNS_KEY_PEM="$(cat AuthKey_ABC1234567.p8)"
  ```
  Test d'envoi manuel :
  ```bash
  curl -X POST http://localhost:8085/v1/notifications/dispatch \
    -H "Authorization: Bearer <TON_JWT>" \
    -H "Content-Type: application/json" \
    -d '{"category":"crisis_check_in","title":"Contrôle bienveillant","body":"Allez-vous bien ?","deepLink":"moodvoice://crisis"}'
  ```
- **Hot-swap d'un modèle ONNX entraîné** (voir [docs/ML_TRAINING.md](./ML_TRAINING.md)) :
  ```bash
  MOODVOICE_ONNX_MODEL_PATH=/chemin/vers/mon_ser.onnx cargo run -p moodvoice-api
  ```

---

## 4. Estimation des coûts (tarifs fin 2026)

| Poste | Dev & Tests locaux | Beta privée (20–100 testeurs) | Production (500–2 000 actifs) | Détails |
| :--- | :--- | :--- | :--- | :--- |
| **API Axum (Fly.io `cdg` Paris)** | **0 €** | **0 € à ~4 €/mois** | **~7 à 15 €/mois** | Machine `shared-cpu-1x` 512 Mo ~\$3.69/mois, 1 Go ~\$6.70/mois (crédit Free \$5/mois). |
| **PostgreSQL 16 managé** | **0 €** (Docker) | **0 € à ~4 €/mois** | **~35 à 40 €/mois** | Fly Managed Postgres Developer (\$4/mois) ou Neon/Supabase Free (0 €) ; Basic (\$38/mois avec PITR) en prod. |
| **Domaine + TLS (`moodvoice.app`)** | **0 €** | **~15 €/an** | **~15 €/an** | Certificats TLS Let's Encrypt gratuits. |
| **SMS Crise — Twilio (France)** | **0 €** (sandbox/trial) | **~2 à 5 €/mois** | **~10 à 25 €/mois** | Numéro FR ~\$1.15/mois + **\$0.0798/SMS** sortant France (volume faible : crises confirmées uniquement). |
| **SMS Failover — MessageBird (Bird)** | **0 €** | **~0–10 €** prépayé | **À l'usage** (~0,05–0,07 €/SMS) | Consommé uniquement en cas d'indisponibilité Twilio. |
| **Push FCM (Android) & APNs (iOS)** | **0 €** | **0 €** | **0 €** | Gratuit (APNs inclus dans Apple Developer). |

### Frais fixes / ponctuels de publication

| Poste | Coût estimé | Fréquence |
| :--- | :--- | :--- |
| **Apple Developer Program** (App Store, TestFlight, APNs, *Critical Alerts*, notarization macOS) | **\$99 / an** (~95 €/an) | Annuel |
| **Google Play Console** (Play Store Android) | **\$25** (~23 €) | Paiement unique |
| **Signature Windows Authenticode** (optionnel) | **0 €** (Microsoft Store ~\$19) ou **~10 €/mois** (Azure Trusted Signing) | Optionnel |
| **Entraînement ML SER ONNX (GPU cloud)** | **0 € à ~30 €** | Ponctuel |
| **Relecture juridique RGPD / BIPA** | **~500 € à 2 000 €** | Ponctuel (recommandé avant ouverture publique) |

---

## 5. Déploiement Cloud rapide (Fly.io Paris)

```bash
cd services/api
fly launch --no-deploy --copy-config
fly postgres create --name moodvoice-db --region cdg
fly postgres attach moodvoice-db
fly secrets set \
  JWT_SECRET="$(openssl rand -hex 32)" \
  REQUIRE_AUTH_FOR_SER="true" \
  TWILIO_ACCOUNT_SID="AC..." \
  TWILIO_AUTH_TOKEN="..." \
  TWILIO_FROM_NUMBER="+33..."
cd ../..
fly deploy --config services/api/fly.toml --dockerfile services/api/Dockerfile
```
