# Фактические доказательства для защиты

Эту папку нужно заполнить после реального запуска проекта на компьютере с Docker. Не добавляйте придуманные логи или скриншоты.

Из корня проекта после `docker compose up --pull always --build -d`:

```powershell
docker compose ps | Out-File docs/evidence/docker-compose-ps.txt
docker compose logs --tail=100 | Out-File docs/evidence/docker-compose-logs.txt
Invoke-RestMethod http://localhost:18081/health | ConvertTo-Json | Out-File docs/evidence/catalog-health.json
Invoke-RestMethod http://localhost:18082/health | ConvertTo-Json | Out-File docs/evidence/member-health.json
Invoke-RestMethod http://localhost:18083/health | ConvertTo-Json | Out-File docs/evidence/loan-health.json
```

Для сценария использования запустите `.\scripts\smoke-test.ps1`, сохраните полный вывод терминала или сделайте скриншот. Отдельно приложите доказательство сохранения: создайте запись, выполните `docker compose down`, затем `docker compose up -d` и снова запросите эту запись.

Рекомендуемые скриншоты:
1. Docker Compose build/up.
2. `docker compose ps` с тремя API-сервисами и PostgreSQL healthy.
3. Ответы health endpoints.
4. Postman или PowerShell: создание книги, читателя и выдачи.
5. Повторный GET после перезапуска контейнеров.
6. Три страницы C4 схемы в draw.io.

Дополнительно сохраните скриншоты Swagger UI для трех адресов: `http://localhost:18081/swagger`, `http://localhost:18082/swagger`, `http://localhost:18083/swagger`. Фактический статус проверьте командой `./scripts/check-swagger.ps1`.
