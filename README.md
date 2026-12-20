# AWS Exam — ToDoAI Infrastructure

**Завдання:** створити Docker image → завантажити в ECR → Terraform: ALB + autoscaling → публічний доступ через Route53 за іменем.
Джерело застосунку: https://github.com/macnaer/ToDoAI (React + Vite SPA, порт 80)

> **Статус: ВИКОНАНО ~60%, роботу призупинено для продовження.** Див. розділ «Що зроблено» і «Продовження».

## Параметри

| | |
|---|---|
| AWS Account | `077670310539` |
| Користувач (ключі в `~\.aws\credentials`) | `Val` — політики: `IAMFullAccess`, `AmazonRoute53FullAccess`, `AmazonSSMFullAccess` |
| Регіон | `eu-north-1` |
| Домен | `podguvm.pp.ua` → застосунок: `http://todo.podguvm.pp.ua` |
| Робоча тека | `C:\Users\mka.STEP.004\exam-workspace\` (ToDoAI + exam) |
| Інструменти | Terraform v1.17.3 (`~\tools\terraform\`), gh CLI v2.108.0 (`~\tools\gh\bin\`), AWS CLI 2.9.17, git |

## Архітектура

```
Internet → Route53 (Alias A: todo.podguvm.pp.ua) → ALB :80 → Target Group (health /)
                                                                    ↓
                                     ASG todoai-asg (1..3 × t3.micro, user-data: docker pull ECR + run :80)
                                     VPC 10.0.0.0/16, 2 pub subnets (2 AZ), IGW, SG (ALB:80 wide, app:80 only from ALB)

ECR «todoai» ← образ збирається на build-EC2 (AL2023, user-data: git clone + docker build + push)
```

## Що зроблено ✅

1. **Фаза 0:** годинник синхронізовано (`Desktop\fix-time.bat`), Terraform + gh CLI встановлено, репо клоновано, `terraform validate` = Success.
2. **Фаза 1:** права `Val` розширено (3 політики додано користувачем у консолі).
3. **Крок 1–2 (частково):**
   - ECR-репозиторій **створено**: `077670310539.dkr.ecr.eu-north-1.amazonaws.com/todoai`
   - Роль `todoai-build-role` (ECR PowerUser + SSM ManagedInstanceCore), профіль `todoai-build-profile`, SG `sg-098a7666ddb7833c4`
   - Build-інстанс **`i-0556480680f829bb0`** (AL2023, t3.micro, публ. IP `13.48.203.16`, запущений 11:13 UTC) з user-data збіркою — **стан збірки НЕВІДОМИЙ** (див. «Блокери»)
   - Старий інстанс `i-0ca80922a2077aa98` — terminating/видалений
4. **Крок 4 (частково):** hosted zone **`podguvm.pp.ua` створено** (`Z0283126HX0AHO8UXMZX`), NS:
   ```
   ns-1774.awsdns-29.co.uk
   ns-1446.awsdns-52.org
   ns-367.awsdns-45.com
   ns-516.awsdns-00.net
   ```
5. **Terraform-конфіги готові** (`infra/`, валідні, `ecr_repository_uri` у tfvars заповнено) — але **ЩЕ НЕ ЗАПУКАЛИСЬ**.
6. **Документи:** task, plan, verification, cleanup, скіл, build-скрипти.

## Що НЕ зроблено / блокери ⏳

| # | Завдання | Дія для продовження |
|---|---|---|
| 1 | **Образ у ECR** | `aws ecr list-images --region eu-north-1 --repository-name todoai` — поки `[]`. Якщо й досі порожньо: з'ясувати стан збірки (див. нижче «Діагностика build-EC2»), при потребі перезапустити інстанс |
| 2 | **Делегація NS у pp.ua** | У панелі pp.ua для `podguvm.pp.ua` вказати 4 NS вище (дія користувача). Перевірка: `Resolve-DnsName podguvm.pp.ua -Type NS` |
| 3 | **Terraform apply** | `cd exam-workspace\exam\infra` → `terraform plan` (показати користувачу) → `terraform apply` |
| 4 | **Alias-запис** | Створюється автоматично з apply (data source зони вже бачить `podguvm.pp.ua`) |
| 5 | **Верифікація** | Заповнити `docs/VERIFICATION.md`; фінальний тест: `curl http://todo.podguvm.pp.ua` → 200 |
| 6 | **Push документів** | Цей коміт; авторизація: `gh auth login` (обрано раніше) або діалог Git Credential Manager |

### Діагностика build-EC2 (для продовження)

Стан: інстанс `i-0556480680f829bb0` running, user-data мав виконати збірку та вивести маркери `BUILD_OK`/`BUILD_FAIL` у консоль.

Відомі проблеми під час роботи:
- **SSM не реєструвався** на жодному інстансі (`describe-instance-information` → `None`), хоча роль має `AmazonSSMManagedInstanceCore` — перевірити агента (причина невідома; можливо, політика для ролі не поширилась вчасно або агент не запущений).
- **`aws ec2 get-console-output`** ламається на символі `→` (charmap) → виправлено через `$env:PYTHONUTF8='1'`, але декод base64 вдався лише частково. Наступного разу: витягувати лише символи `[A-Za-z0-9+/=]` з поля Output перед `FromBase64String`, або використати SSH (створити key pair).
- Ймовірні причини невдачі збірки: помилка `docker build` (npm), недоступність Docker Hub, чи cloud-init ще виконується.

**Швидкий повторний запуск збірки (якщо образу немає):** термінувати `i-0556480680f829bb0` і запустити новий інстанс з тим самим user-data — готовий скрипт у `build\launch-build-ec2.ps1` (виправлений: JSON через `file://`, waiter-цикл, серіалізація параметрів) або вручну:

```powershell
aws ec2 run-instances --region eu-north-1 --image-id ami-082a2016095c22105 `
  --instance-type t3.micro --subnet-id subnet-0536612dc3abe3b42 `
  --security-group-ids sg-098a7666ddb7833c4 `
  --iam-instance-profile Name=todoai-build-profile `
  --user-data file://$env:TEMP\build-userdata.sh `
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=todoai-build}]'
```

## Структура репозиторію

```
README.md                 # цей файл — статус і продовження
task/exam-task.txt        # текст завдання
plan/PLAN.md              # план (фази, чек-лісти)
infra/                    # Terraform: VPC + EC2 ASG + ALB + autoscaling + Route53 (валидний, НЕ застосований)
build/Dockerfile          # Dockerfile застосунку
build/build-on-ec2.sh     # bash-скрипт збірки (виконується на EC2)
build/launch-build-ec2.ps1# запуск build-EC2 + SSM-виклик (виправлений)
skills/aws-infra-deploy/SKILL.md  # перероблений скіл для цього workflow
docs/VERIFICATION.md      # чек-лист верифікації кроків 1–4
docs/CLEANUP.md           # ВИДАЛЕННЯ всіх ресурсів після екзамену (обов'язково!)
```

## Вартість поки працює

ALB ≈ $0.54/день + t3.micro ×2 ≈ $0.50/день + build-EC2 ≈ $0.24/день + hosted zone $0.50/міс.
Після екзамену — `docs/CLEANUP.md` (термінувати інстанси, `terraform destroy`, видалити ECR, role/profile, SG).
