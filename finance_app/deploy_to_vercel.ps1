# Deploy Flutter Web App to Vercel
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "   Deploying MoneyWise Web App to Vercel" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

Set-Location D:\Finance\finance_app

Write-Host "`n[1/2] Building Flutter Web Release..." -ForegroundColor Yellow
flutter build web --release

if ($LASTEXITCODE -ne 0) {
    Write-Host "`n[ERROR] Flutter web build failed. Please check errors above." -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host "`n[2/2] Deploying build\web to Vercel..." -ForegroundColor Green
Write-Host "Note: If this is your first time, Vercel will ask you to log in in your browser." -ForegroundColor Gray
npx vercel deploy --prod build\web

Write-Host "`n[DONE] Deployment complete!" -ForegroundColor Cyan
