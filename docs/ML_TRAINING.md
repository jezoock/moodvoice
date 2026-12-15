# Entraînement & Export ONNX du modèle Speech Emotion Recognition (SER)

Ce guide explique comment entraîner votre propre modèle de reconnaissance émotionnelle vocale (SER) sur des datasets publics (**RAVDESS**, **CREMA-D**, ou un corpus maison FR/EN) et le déployer dans MoodVoice **sans recompiler** (via hot-swap `MOODVOICE_ONNX_MODEL_PATH`) ou en le remplaçant comme modèle embarqué par défaut.

---

## 1. Contrat de features Rust ↔ Python (zéro skew train/inférence)

Le moteur Rust pur [`TractEmotionDetector`](../crates/mv-core/src/emotion.rs) et l'extracteur [`MfccExtractor`](../crates/mv-core/src/mfcc.rs) attendent strictement le contrat suivant :

| Étape | Paramètre exact |
| --- | --- |
| **Audio d'entrée** | PCM mono normalisé `[-1.0, 1.0]`, rééchantillonné à **16 kHz** |
| **Pré-emphase** | $y[n] = x[n] - 0.97 \cdot x[n-1]$ |
| **Fenêtrage** | Trames de **25 ms**, pas de **10 ms**, fenêtre de Hanning, FFT taille puissance de 2 suivante (`512` à 16 kHz) |
| **Banc de filtres Mel** | **40 filtres** triangulaires entre `300 Hz` et `min(8000 Hz, sr / 2)` |
| **MFCC** | **13 coefficients** via DCT-II sur $\ln(\max(E_m, 10^{-10}))$ |
| **Pooling temporel (26D)** | 13 moyennes $\tanh(\mu_i / 25.0)$ suivies de 13 écarts-types $\tanh(\sigma_i / 15.0)$ → tenseur `float32[1, 26]` |
| **Sortie Softmax (10 classes)** | `float32[1, 10]` dans l'ordre exact de `mv_shared::Emotion::ALL` |

Ordre exact des 10 classes (`0..9`) :
```text
0: calm        (readiness 9)
1: content     (readiness 8)
2: focused     (readiness 8)
3: energized   (readiness 9)
4: mixed       (readiness 6)
5: tired       (readiness 5)
6: anxious     (readiness 4)
7: stressed    (readiness 3)
8: sad         (readiness 3)
9: overwhelmed (readiness 2)
```

Le script [`scripts/train_ser_onnx.py`](../scripts/train_ser_onnx.py) réimplémente exactement cette chaîne acoustique (avec accélération `numpy` si présent, sinon Python 3 stdlib) et exporte un graphe ONNX **IR v7 / Opset 13** compatible nativement avec `tract-onnx` sur Linux, macOS, Windows, iOS, Android et serveur Axum.

---

## 2. Test rapide (zéro dépendance) — Smoke Test synthétique

Pour valider toute la boucle (extraction MFCC → entraînement MLP → export `.onnx` → chargement réel par Rust `tract-onnx`) sans télécharger de dataset ni installer PyTorch :

```bash
# 1. Entraîne un modèle sur 120 clips acoustiques synthétiques (10 émotions) et exporte le .onnx
python3 scripts/train_ser_onnx.py --synthetic-smoke-test --out /tmp/moodvoice_smoke.onnx

# 2. Vérifie que le moteur Rust `tract-onnx` charge et exécute ce modèle en < 10 ms
MOODVOICE_ONNX_MODEL_PATH=/tmp/moodvoice_smoke.onnx cargo test -p mv-core emotion::tests
```

---

## 3. Entraînement sur des datasets réels (RAVDESS, CREMA-D, corpus FR)

### 3.1 Installer les dépendances accélérées (PyTorch + NumPy + SoundFile)

```bash
python3 -m venv .venv-ml
source .venv-ml/bin/activate
pip install -r scripts/requirements-ml.txt
```

### 3.2 Datasets publics recommandés

| Dataset | Langue | Format reconnu par `--dataset-format` | Licence / Usage |
| --- | --- | --- | --- |
| **RAVDESS** (Ryerson Audio-Visual Database) | EN | `ravdess` (`03-01-XX-YY-...wav`) | CC BY-NC-SA 4.0 (recherche / prototypage) |
| **CREMA-D** (7 442 clips, 91 locuteurs) | EN | `cremad` (`1001_DFA_ANG_XX.wav`) | Open Database License (ODbL) |
| **Corpus maison / dossiers par émotion** | FR / EN / multilingue | `folders` (`<dossier>/<emotion>/*.wav`) | Votre propre jeu de données (avec consentement BIPA/RGPD) |

#### Mapping par défaut RAVDESS → MoodVoice
- `01` (neutral) → `focused`
- `02` (calm) → `calm`
- `03` (happy) → `energized`
- `04` (sad) → `sad`
- `05` (angry) → `stressed`
- `06` (fearful) → `anxious`
- `07` (disgust) → `overwhelmed`
- `08` (surprised) → `mixed`

#### Mapping par défaut CREMA-D → MoodVoice
- `NEU` → `calm` · `HAP` → `energized` · `SAD` → `sad` · `ANG` → `stressed` · `FEA` → `anxious` · `DIS` → `overwhelmed`

*(Vous pouvez surcharger n'importe quel mapping via `--label-map mon_mapping.json`.)*

### 3.3 Lancer l'entraînement

```bash
# Exemple avec RAVDESS
python3 scripts/train_ser_onnx.py \
  --data-dir ./datasets/ravdess \
  --dataset-format ravdess \
  --hidden-dim 64 \
  --epochs 100 \
  --lr 0.005 \
  --out ./models/moodvoice_ravdess.onnx \
  --save-weights ./models/moodvoice_ravdess_weights.json

# Exemple avec un dossier par émotion (ex: ./datasets/fr_voice/calm/*.wav, .../anxious/*.wav)
python3 scripts/train_ser_onnx.py \
  --data-dir ./datasets/fr_voice \
  --dataset-format folders \
  --hidden-dim 64 \
  --epochs 120 \
  --out ./models/moodvoice_fr_ser.onnx
```

---

## 4. Déployer le modèle entraîné dans MoodVoice

### Option A — Hot-swap à l'exécution (recommandé pour tester & A/B)
Aucune recompilation nécessaire. Pointez simplement la variable d'environnement vers votre fichier `.onnx` :

```bash
# Sur l'app Desktop Tauri :
MOODVOICE_ONNX_MODEL_PATH=/chemin/vers/moodvoice_ravdess.onnx pnpm dev:tauri

# Sur le serveur Cloud Axum :
MOODVOICE_ONNX_MODEL_PATH=/chemin/vers/moodvoice_ravdess.onnx cargo run -p mv-api
```

### Option B — Remplacer le modèle embarqué par défaut (Desktop + iOS + Android)
Remplacez le fichier embarqué par `include_bytes!` puis vérifiez la suite de tests Rust :

```bash
cp ./models/moodvoice_ravdess.onnx crates/mv-core/models/moodvoice_ser_v1.onnx
cargo test -p mv-core
```

---

## 5. Bonnes pratiques avant une bêta publique

1. **Éviter la fuite de locuteurs (speaker leakage)** : pour évaluer honnêtement votre modèle sur RAVDESS/CREMA-D, réservez 15–20 % des **acteurs** entiers pour le jeu de test final (un locuteur ne doit pas apparaître à la fois dans train et test).
2. **Diversité vocale & bruits réels** : ajoutez du bruit de fond léger et des micros variés (casque Bluetooth, micro smartphone, pièce calme) pour que la normalisation `tanh(mean/25)` reste stable.
3. **Consentement & vie privée (BIPA / RGPD)** : n'utilisez jamais les enregistrements utilisateurs sans consentement explicite de recherche (MoodVoice ne conserve aucun fichier audio sur disque — RAM zeroisée en < 55 s, NFR10).
