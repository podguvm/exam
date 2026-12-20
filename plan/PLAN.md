# План виконання екзамену

**Репозиторій застосунку:** https://github.com/macnaer/ToDoAI (React + Vite, статичний SPA)
**Регіон:** `eu-north-1` · **Домен:** `podguvm.pp.ua` → `todo.podguvm.pp.ua`
**AWS Account:** `077670310539` · **Користувач:** `Val`

> **Статус: усі фази виконано ✅ (20.12.2026) — сайт `http://todo.podguvm.pp.ua` → 200.** Деталі — `README.md`, `docs/VERIFICATION.md`.

## Архітектура

```
 Internet ──► Route53 (Alias A: todo.podguvm.pp.ua)
                 │
                 ▼
   ALB (public, :80) ──► Target Group (health check /) ──► ASG: EC2 ×1..3 (t3.micro)
                 │                                              │ user-data:
                 │                                              │  docker pull ECR
                 ▼                                              │  docker run -p 80:80
   VPC 10.0.0.0/16: 2 public subnets (2 AZ), IGW, SGs

   ECR «todoai» ◄── образ зібрано на окремому build-EC2 (user-data / SSM)
```

## Фази

### Фаза 0 — Підготовка ✅
- [x] Синхронізація годинника (`fix-time.bat`, NTP time.windows.com)
- [x] Terraform v1.17.3 + gh CLI v2.108.0 встановлено
- [x] Клоновано ToDoAI та цей репозиторій
- [x] `terraform validate` — Success

### Фаза 1 — IAM ✅
- [x] Ключі належать IAM-користувачу `Val`
- [x] Додано політики: `IAMFullAccess`, `AmazonRoute53FullAccess`, `AmazonSSMFullAccess`

### Фаза 2 — Кроки 1–2: Docker image → ECR 🟡
- [x] Репозиторій ECR `todoai`: `077670310539.dkr.ecr.eu-north-1.amazonaws.com/todoai`
- [x] Роль `todoai-build-role` (ECR PowerUser + SSM), профіль `todoai-build-profile`, SG `sg-098a7666ddb7833c4`
- [x] Build-EC2 `i-0556480680f829bb0` запущено з user-data збіркою
- [x] **Образ у ECR** — `BUILD_OK` після виправлення диска 2 GB → 16 GB (інстанс `i-04238c05b880ccdac`, терміновано)
- [x] Верифікація: `aws ecr list-images --repository-name todoai` → `latest`

### Фаза 3 — Крок 3: Terraform (VPC + EC2 ASG + ALB + autoscaling) 🟡
- [x] Конфіги написано + `terraform validate` Success, `ecr_repository_uri` у tfvars
- [x] `terraform plan` → перегляд користувачем → `terraform apply` (20 added, 0 changed, 0 destroyed)
- [x] Ресурси: VPC, 2 pub subnets, IGW, SG, Launch Template (16 GB gp3, user-data), ALB, TG, ASG (1/2/3), target-tracking policy (CPU 70%)

### Фаза 4 — Крок 4: Route53 🟡
- [x] Hosted zone `podguvm.pp.ua` = `Z0283126HX0AHO8UXMZX` (NS видано користувачу)
- [x] Делегація NS у панелі pp.ua (виконано користувачем)
- [x] Alias A-запис `todo.podguvm.pp.ua` → ALB (створено при apply)

### Фаза 5 — Верифікація ✅
- [x] Див. `docs/VERIFICATION.md` — усі пункти ✅, `curl http://todo.podguvm.pp.ua` → 200

### Фаза 6 — Документи → GitHub 🟡
- [x] Усі документи/конфіги/скрипти написано
- [x] Оновлено статуси (README, PLAN, VERIFICATION)
- [ ] Commit + push у `github.com/podguvm/exam` (авторизація: GCM-діалог)
