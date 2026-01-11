# Інфраструктура Postgres + MinIO (Docker Compose)

## Передумови
- Docker і Docker Compose встановлені на VPS (Ubuntu).
- Порти 5432, 5050, 9000, 9001 вільні або налаштуйте свої в `.env`.

## Швидкий старт
1. Скопіюйте `.env.example` у `.env` та задайте надійні значення.
2. Запустіть сервіси:
   ```bash
   docker compose --project-directory infra up -d
   ```
3. Доступи:
   - Postgres: `localhost:${POSTGRES_PORT}` (користувач/пароль з `.env`).
   - pgAdmin: `http://localhost:${PGADMIN_PORT}`.
   - MinIO S3 API: `http://localhost:${MINIO_PORT}`.
   - MinIO Console: `http://localhost:${MINIO_CONSOLE_PORT}`.
4. Зупинка:
   ```bash
   docker compose --project-directory infra down
   ```

## Постгрес: користувачі та бази
- Створити користувача:
  ```bash
  docker compose --project-directory infra exec postgres \
    psql -U "$POSTGRES_USER" -c "CREATE USER new_user WITH PASSWORD 'strong_pass';"
  ```
- Створити базу та надати права:
  ```bash
  docker compose --project-directory infra exec postgres \
    psql -U "$POSTGRES_USER" -c "CREATE DATABASE appdb OWNER new_user;"
  ```

## MinIO: bucket-и та ключі доступу
1. Налаштувати alias (разово) через mc:
   ```bash
   docker run --rm --network infra_net minio/mc \
     alias set local http://infra_minio:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
   ```
2. Створити bucket:
   ```bash
   docker run --rm --network infra_net minio/mc \
     mb local/my-bucket
   ```
3. Створити користувача (ключі) з політикою readwrite:
   ```bash
   docker run --rm --network infra_net minio/mc \
     admin user add local new_minio_user new_minio_password
   docker run --rm --network infra_net minio/mc \
     admin policy attach local readwrite --user new_minio_user
   ```
   Ключами будуть `new_minio_user` / `new_minio_password`. Для окремих bucket-ів створіть кастомні політики.

## Резервні копії
- Postgres (pg_dumpall):
  ```bash
  cd infra/backup-scripts
  ./backup-postgres.sh ../.env
  ```
  Результат: `backup-scripts/backups/postgres/postgres_YYYYMMDD_HHMMSS.sql`

- MinIO (mc mirror одного bucket-а):
  ```bash
  cd infra/backup-scripts
  ./backup-minio.sh ../.env my-bucket
  ```
  Результат: `backup-scripts/backups/minio/<bucket>/<timestamp>/...`

## Примітки з безпеки
- Не коміть `.env`. Використовуйте надійні паролі/ключі, уникайте заборонених символів у MinIO (мінімум 8 символів).
- Видавайте мінімальні привілеї: окремий користувач/база для кожного проєкту в Postgres; окремі MinIO user + policy для кожного bucket-а.
- Порти за необхідності можна змінити у `.env`, переконайтесь що firewall дозволяє тільки потрібний доступ.
