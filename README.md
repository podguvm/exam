# AWS Exam — ToDoAI Infrastructure

**Завдання:** створити Docker image → завантажити в ECR → Terraform: ALB + autoscaling → публічний доступ через Route53 за іменем.
Джерело застосунку: https://github.com/macnaer/ToDoAI (React + Vite SPA, порт 80)

> **Статус: ВИКОНАНО 100% ✅ (20.12.2026).** `http://todo.podguvm.pp.ua` → HTTP 200.
> Див. `docs/VERIFICATION.md` (чек-лист пройдено) і `docs/CLEANUP.md` (обов'язкове видалення після екзамену!).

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

## Що зроблено в сесії 20.12.2026 (фініш) ✅

1. **Середовище відновлено на новій машині:** AWS CLI v2 (winget), ключі `Val` у `~\.aws\`, `terraform init/validate` Success.
2. **Крок 1–2 (образ у ECR):** виявлено причину невдач — **кореневий диск AMI 2 GB**, `docker pull` падав з `no space left on device`. Терміновано старі build-інстанси, запущено новий (`build\build-userdata.sh`, диск 16 GB) → **`BUILD_OK`**, образ `todoai:latest` у ECR ✅.
3. **Крок 3:** `terraform plan` (20 to add) → `terraform apply` → **20 ресурсів створено** (VPC, 2 subnets, IGW, SG, Launch Template, ALB, TG, ASG 1/2/3, target-tracking CPU 70%, listener :80). У launch template додано `block_device_mappings` 16 GB gp3 + key pair для діагностики.
4. **Крок 4:** alias A-запис `todo.podguvm.pp.ua` → ALB створено; делегація NS у pp.ua вже виконана.
5. **Верифікація:** 2/2 таргети `healthy`, `curl http://todo.podguvm.pp.ua` → **HTTP 200**. Заповнено `docs/VERIFICATION.md`.

### Відомі проблеми (для майбутнього)

- **SSM-агент не реєструвався** на жодному інстансі (причина невідома: роль і `AmazonSSMManagedInstanceCore` на місці). Обхід — SSH через key pair `todoai-build-key`.
- **EC2 Instance Connect** ключ надсилався успішно, але sshd відкидав ключ (невідомо чому).
- `aws ec2 get-console-output` на цій машині не віддає Output для app-інстансів.
- Політики `Val` оновлено: додано `ElasticLoadBalancingFullAccess`, `AutoScalingFullAccess` (потрібні Terraform) + inline `ec2-instance-connect-ssh`. Група `Demo` дає EC2/ECR/SSM FullAccess.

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

ALB ≈ $0.54/день + t3.micro ×2 ≈ $0.50/день + hosted zone $0.50/міс. (build-інстанс терміновано після збірки).
Після екзамену — `docs/CLEANUP.md` (термінувати інстанси, `terraform destroy`, видалити ECR, role/profile, SG).
