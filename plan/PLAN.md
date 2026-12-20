# План виконання екзамену

**Репозиторій застосунку:** https://github.com/macnaer/ToDoAI (React + Vite, статичний SPA)
**Регіон:** `eu-north-1` · **Домен:** `podguvm.pp.ua` → `todo.podguvm.pp.ua`
**AWS Account:** `077670310539` · **Користувач:** `Val`

> **Статус на кінець сесії: фази 0–1 ✅, фаза 2 ~60% (образ ще не в ECR), фази 3–4 конфіги готові, apply не виконувався.** Деталі — `README.md`.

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
- [ ] **Образ у ECR** (`ecr list-images` → поки `[]`) — стан збірки з'ясувати, при потребі перезапустити
- [ ] Верифікація: `aws ecr list-images --repository-name todoai`

### Фаза 3 — Крок 3: Terraform (VPC + EC2 ASG + ALB + autoscaling) 🟡
- [x] Конфіги написано + `terraform validate` Success, `ecr_repository_uri` у tfvars
- [ ] `terraform plan` → перегляд користувачем → `terraform apply`
- [ ] Ресурси: VPC, 2 pub subnets, IGW, SG, Launch Template (user-data), ALB, TG, ASG (1/2/3), target-tracking policy (CPU 70%)

### Фаза 4 — Крок 4: Route53 🟡
- [x] Hosted zone `podguvm.pp.ua` = `Z0283126HX0AHO8UXMZX` (NS видано користувачу)
- [ ] Делегація NS у панелі pp.ua (дія користувача)
- [ ] Alias A-запис `todo.podguvm.pp.ua` → ALB (створюється при apply)

### Фаза 5 — Верифікація ⬜
- [ ] Див. `docs/VERIFICATION.md`

### Фаза 6 — Документи → GitHub 🟡
- [x] Усі документи/конфіги/скрипти написано
- [ ] Commit + push у `github.com/podguvm/exam` (авторизація: `gh auth login` або GCM-діалог)
