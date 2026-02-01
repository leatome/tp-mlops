# TP MLOps - Monitoring d'une API de Classification de Formes Géométriques

## Objectif du projet

L’objectif de ce projet est de mettre en place une pipeline MLOps complète et fonctionnelle, allant de l’entraînement d’un modèle de machine learning jusqu’à son exposition via une API monitorée.

## Description du projet

Ce projet implémente une pipeline MLOps complète pour la classification de formes géométriques (cercle, rectangle, triangle) avec monitoring en temps réel. L'architecture utilise Docker, MLflow pour le tracking des modèles, FastAPI pour l'API d'inférence, et Prometheus/Grafana pour le monitoring.

## Archi

```
┌─────────────────┐
│   Dataset       │
│  (3000 images)  │
└────────┬────────┘
         │
         v
┌─────────────────┐      ┌──────────────┐
│  Train Service  │─────>│   MLflow     │
│  (TensorFlow)   │      │  (Tracking)  │
└─────────────────┘      └──────┬───────┘
                                │
                                v
                         ┌──────────────┐
                         │ Model Store  │
                         │  (Artifacts) │
                         └──────┬───────┘
                                │
                                v
┌─────────────────┐      ┌──────────────┐
│   API Service   │<─────│    Model     │
│   (FastAPI)     │      │   Registry   │
└────────┬────────┘      └──────────────┘
         │
         │ /metrics
         v
┌─────────────────┐      ┌──────────────┐
│   Prometheus    │─────>│   Grafana    │
│   (Scraping)    │      │  (Dashboard) │
└─────────────────┘      └──────────────┘
```

## Services déployés

| Service        | Port | Description                                |
|----------------|------|--------------------------------------------|
| **MLflow**     | 5000 | Serveur de tracking et registry de modèles |
| **API**        | 8000 | API FastAPI de prédiction avec métriques   |
| **Prometheus** | 9090 | Collecte et stockage des métriques         |
| **Grafana**    | 3000 | Visualisation des métriques (admin/admin)  |

## Technologies utilisées

- **Python 3.10** : Langage principal
- **TensorFlow 2.15** : Framework de deep learning
- **MLflow 2.9.2** : Gestion du cycle de vie des modèles
- **FastAPI** : Framework web pour l'API REST
- **Prometheus** : Monitoring et collecte de métriques
- **Grafana** : Visualisation et dashboards
- **Docker & Docker Compose** : Containerisation et orchestration
- **prometheus_client** : Exposition de métriques custom

## Modèle de Machine Learning

### Architecture du CNN

```python
Model: "sequential"
_________________________________________________________________
Layer (type)                Output Shape              Param #   
=================================================================
flatten (Flatten)           (None, 12288)             0         
dense (Dense)               (None, 300)               3686700   
dense_1 (Dense)             (None, 100)               30100     
dense_2 (Dense)             (None, 3)                 303       
=================================================================
Total params: 3717103 (14.18 MB)
Trainable params: 3717103 (14.18 MB)
```

### Perf

- **Précision d'entraînement** : ~80%
- **Précision de validation** : ~73.67%
- **Epochs** : 10
- **Batch size** : 32
- **Dataset** : 3000 images (1000 par classe)
- **Split** : 80% train / 20% validation

### Classes

- **0** : Cercle (Rouge)
- **1** : Rectangle (Vert)
- **2** : Triangle (Bleu)

## Installation et lancement

### Prérequis

- Docker Desktop installé et démarré
- Docker Compose v3.9+
- PowerShell (Windows) ou Bash (Linux/Mac)
- Ports 3000, 5000, 8000, 9090 disponibles

### Étape 1 : Cloner et préparer

```bash
cd PedraLea/tp-mlop
```

### Étape 2 : Lancer les services

```bash
# Lancer MLflow
docker-compose up -d mlflow

# Entraîner le modèle
docker-compose --profile train up train

# Lancer l'API et le monitoring
docker-compose up -d api prometheus grafana
```

### Étape 3 : Vérifier les services

```bash
# Vérifier que tous les containers tournent
docker ps

# Tester l'API
curl http://localhost:8000/health
```

Résultat attendu : `{"status":"ok"}`

### Étape 4 : Accéder aux Interfaces

- **MLflow UI** : http://localhost:5000
- **API Docs** : http://localhost:8000/docs
- **Prometheus** : http://localhost:9090
- **Grafana** : http://localhost:3000 (admin/admin)

## Utilisation de l'API

### Endpoints dispo

#### 1. Health Check
```bash
GET /health
```

Réponse :
```json
{"status": "ok"}
```

#### 2. Prédiction
```bash
POST /predict
Content-Type: multipart/form-data
Body: file=<image.png>
```

Exemple :
```bash
curl -X POST http://localhost:8000/predict \
  -F "file=@geometrie/sample_images/test0.png"
```

Réponse :
```json
{
  "class_id": 0,
  "confidence": 0.872,
  "probs": [0.872, 0.088, 0.040]
}
```

#### 3. Métriques Prometheus
```bash
GET /metrics
```

Retourne les métriques au format Prometheus :
- `http_requests_total` : nb total de requêtes
- `http_request_duration_seconds` : latence des requêtes
- `prediction_total` : nb de prédictions par classe

## Monitoring avec Prometheus & Grafana

### Conf Prometheus

Le fichier `monitoring/prometheus.yml` configure le scraping de l'API :

```yaml
global:
  scrape_interval: 5s

scrape_configs:
  - job_name: 'api-geometrie'
    metrics_path: '/metrics'
    static_configs:
      - targets: ['api:8000']
```

### Dashboard Grafana

#### Config

1. Accéder à Grafana : http://localhost:3000
2. Connexion : admin / admin
3. Ajouter datasource : Connections -> Data sources -> Prometheus
4. URL : `http://prometheus:9090`
5. Enregistre et test

#### Panels recommandés

| Panel           | Type        | Query PromQL                                        |
|-----------------|-------------|-----------------------------------------------------|
| Total Requêtes  | Stat        | `sum(http_requests_total)`                          |
| Requêtes/sec    | Time Series | `sum(rate(http_requests_total[1m]))`                |
| Status Codes    | Pie Chart   | `sum by (status) (http_requests_total)`             |
| Latence Moyenne | Gauge       | `rate(http_request_duration_seconds_sum[1m]) / rate(http_request_duration_seconds_count[1m `                                            |
| Prédictions     | Bar Chart   | `sum by (class) (prediction_total)`                 |

## Génération de trafic

Pour tester le monitoring avec du trafic réel :

```powershell
# Windows PowerShell
.\load.ps1
```

Le script envoie 100 requêtes aléatoires et affiche :
- Requêtes réussies / échouées
- Prédictions par image
- Débit moyen (req/s)

## Fichiers Importants

```
squelette/
├── docker-compose.yml          # Orchestration des services
├── .env                        # Variables d'environnement
├── services/
│   ├── train/
│   │   ├── Dockerfile
│   │   ├── requirements.txt
│   │   └── train.py            # Script d'entraînement
│   └── api/
│       ├── Dockerfile
│       ├── requirements.txt
│       └── app.py              # API FastAPI
├── monitoring/
│   └── prometheus.yml          # Config Prometheus
├── geometrie/
│   ├── knowledge/              # Dataset d'entraînement
│   └── sample_images/          # Images de test
├── load.ps1                    # Script de génération de trafic
├── RequetesPrometheus.txt      # Requêtes PromQL
└── README.md                   # Ce fichier
```

## 🔍 Requêtes PromQL utiles

Voir `RequetesPrometheus.txt` pour la liste complète.

**Essentielles :**
```promql
# Total de requêtes
sum(http_requests_total)

# Taux de requêtes par seconde
sum(rate(http_requests_total[1m]))

# Taux d'erreur (%)
(sum(rate(http_requests_total{status=~"5.."}[1m])) / sum(rate(http_requests_total[1m]))) * 100

# Distribution des prédictions
sum by (class) (prediction_total)

# Latence p95
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[1m]))
```

## ALED

### Le training échoue avec MLflow 403
**Solution** : MLflow v2.9.2 est déjà configuré, pas besoin de changement.

### L'API ne démarre pas
```bash
# Vérifier les logs
docker-compose logs api

# Vérifier que MLflow est UP
curl http://localhost:5000/health

# Reconstruire l'image
docker-compose build api
docker-compose up -d api
```

### Grafana affiche "No data"
1. Vérifier Prometheus Targets : http://localhost:9090/targets
2. S'assurer que `api-geometrie` est UP
3. Générer du trafic avec `load.ps1`
4. Ajuster le Time range dans Grafana

### Permissions Windows pour load.ps1
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\load.ps1
```

## Commandes utiles

```bash
# Voir les logs d'un service
docker-compose logs -f api

# Redémarrer un service
docker-compose restart api

# Arrêter tous les services
docker-compose down

# Nettoyer les volumes (supprime les données MLflow)
docker-compose down -v

# Rebuild sans cache
docker-compose build --no-cache train
docker-compose build --no-cache api

# Voir l'état des containers
docker ps

# Accéder au shell d'un container
docker exec -it api bash
docker exec -it mlflow bash
```

## Concepts MLOps Démontrés

1. **Versioning des modèles** : MLflow Model Registry
2. **Tracking des expérimentations** : Logs, paramètres, métriques
3. **Containerisation** : Docker pour la reproductibilité
4. **API REST** : Exposition du modèle via FastAPI
5. **Monitoring** : Métriques Prometheus + Dashboards Grafana
6. **Observabilité** : Logs, métriques, traces
7. **CI/CD Ready** : Architecture facilement automatisable
