# Script de génération de trafic pour tester l'API et alimenter les métriques Prometheus
# Usage: .\load.ps1

$API_URL = "http://localhost:8000"
$IMAGES_DIR = "geometrie\sample_images"
$NUM_REQUESTS = 100
$DELAY_MS = 200

Write-Host "=== Début du test de charge ===" -ForegroundColor Green
Write-Host "URL de l'API: $API_URL"
Write-Host "Nombre de requêtes: $NUM_REQUESTS"
Write-Host "Délai entre requêtes: $DELAY_MS ms"
Write-Host ""

# Récupérer toutes les images PNG
$images = Get-ChildItem -Path $IMAGES_DIR -Filter "*.png" | Select-Object -ExpandProperty FullName

if ($images.Count -eq 0) {
    Write-Host "Aucune image trouvée dans $IMAGES_DIR" -ForegroundColor Red
    exit 1
}

Write-Host "Nombre d'images disponibles: $($images.Count)" -ForegroundColor Cyan
Write-Host ""

$success = 0
$errors = 0
$startTime = Get-Date

for ($i = 1; $i -le $NUM_REQUESTS; $i++) {
    # Sélectionner une image aléatoire
    $randomImage = Get-Random -InputObject $images
    $imageName = Split-Path -Leaf $randomImage
    
    try {
        # Faire une requête de prédiction
        $response = curl.exe -s -X POST "$API_URL/predict" -F "file=@$randomImage" 2>&1
        
        if ($LASTEXITCODE -eq 0) {
            $success++
            $json = $response | ConvertFrom-Json
            Write-Host "[$i/$NUM_REQUESTS] ✓ $imageName -> Class $($json.class_id) (conf: $([math]::Round($json.confidence * 100, 1))%)" -ForegroundColor Green
        } else {
            $errors++
            Write-Host "[$i/$NUM_REQUESTS] ✗ Erreur avec $imageName" -ForegroundColor Red
        }
    } catch {
        $errors++
        Write-Host "[$i/$NUM_REQUESTS] ✗ Exception: $_" -ForegroundColor Red
    }
    
    # Pause entre les requêtes
    Start-Sleep -Milliseconds $DELAY_MS
}

$endTime = Get-Date
$duration = ($endTime - $startTime).TotalSeconds

Write-Host ""
Write-Host "=== Résultats ===" -ForegroundColor Green
Write-Host "Requêtes réussies: $success / $NUM_REQUESTS" -ForegroundColor Green
Write-Host "Erreurs: $errors" -ForegroundColor $(if ($errors -eq 0) { "Green" } else { "Red" })
Write-Host "Durée totale: $([math]::Round($duration, 2)) secondes"
Write-Host "Débit moyen: $([math]::Round($NUM_REQUESTS / $duration, 2)) req/s"
Write-Host ""
Write-Host "Consultez les métriques sur:" -ForegroundColor Cyan
Write-Host "- Prometheus: http://localhost:9090/graph"
Write-Host "- Grafana: http://localhost:3000"
