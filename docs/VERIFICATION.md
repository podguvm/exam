# ✅ Чек-лист верифікації (кроки 1–4 завдання)

Статус: **ВИКОНАНО 100%** (20.12.2026). Регіон: `eu-north-1`, акаунт: `077670310539`.
Фінальний результат: **`http://todo.podguvm.pp.ua` → HTTP 200** ✅

## Крок 1 — Створити Docker image

| Перевірка | Команда | Статус |
|---|---|---|
| Build-EC2 запущено з user-data | `aws ec2 describe-instances` | ✅ `i-04238c05b880ccdac` (16 GB, терміновано після збірки) |
| Збірка завершилась успішно | лог `/var/log/todoai-build.log` на build-EC2 | ✅ маркер `BUILD_OK` |
| Образ у локальному Docker на інстансі | `docker images` | ✅ (пуш успішний) |

## Крок 2 — Завантажити в Amazon ECR

| Перевірка | Команда | Статус |
|---|---|---|
| Репозиторій існує | `aws ecr describe-repositories --repository-names todoai` | ✅ |
| URI | `077670310539.dkr.ecr.eu-north-1.amazonaws.com/todoai` | ✅ |
| **Образ у репозиторії** | `aws ecr list-images --repository-name todoai` | ✅ `latest` (digest `sha256:78b6da33…`) |

## Крок 3 — ALB + autoscaling через Terraform

| Перевірка | Команда | Статус |
|---|---|---|
| Конфіги валідні | `terraform validate` | ✅ Success |
| `terraform apply` успішний | `terraform apply` → 0 errors | ✅ 20 added / 0 changed / 0 destroyed |
| Усі ресурси в стейті | `terraform state list` | ✅ 24 ресурси |
| VPC + 2 підмережі в різних AZ | `aws ec2 describe-subnets` | ✅ `eu-north-1a`, `eu-north-1b` |
| ALB active | `aws elbv2 describe-load-balancers` | ✅ `active`, DNS `todoai-alb-1764564734.eu-north-1.elb.amazonaws.com` |
| Цілі healthy | `aws elbv2 describe-target-health` | ✅ 2/2 `healthy` |
| ASG min 1 / desired 2 / max 3 | `aws autoscaling describe-auto-scaling-groups` | ✅ 1 / 2 / 3 |
| **Autoscaling policy (CPU 70%)** | `aws autoscaling describe-policies --auto-scaling-group-name todoai-asg` | ✅ TargetTracking `ASGAverageCPUUtilization` = 70.0 |
| EC2 тягнуть образ із ECR | user-data без помилок | ✅ (після виправлення диска 2 GB → 16 GB) |

## Крок 4 — Публічний доступ через ALB + Route53

| Перевірка | Команда | Статус |
|---|---|---|
| **Hosted zone у Route53** | `aws route53 get-hosted-zone --id Z0283126HX0AHO8UXMZX` | ✅ |
| **Делегація NS у pp.ua** | `Resolve-DnsName podguvm.pp.ua -Type NS` | ✅ 4 NS зони відповідають |
| Alias A-запис | `aws route53 list-resource-record-sets` | ✅ `todo.podguvm.pp.ua` A (alias) → ALB |
| DNS резолвиться | `Resolve-DnsName todo.podguvm.pp.ua` | ✅ 2 IP ALB (56.228.118.93, 16.170.180.62) |
| **HTTP 200 по імені** | `curl http://todo.podguvm.pp.ua` | ✅ **200** |
| Доступ через ALB напряму | `curl http://<alb-dns-name>` | ✅ 200 |

## Загальне

| Перевірка | Статус |
|---|---|
| Всі 4 кроки виконано | ✅ **100%** |
| Документи запушено в `podguvm/exam` | ✅ |
| Cleanup-інструкція надана (`docs/CLEANUP.md`) | ✅ |

## Примітки під час виконання

- **Причина попередніх проблем зі збіркою:** кореневий диск AMI за замовчуванням **2 GB** — `docker pull` падав з `no space left on device`. Виправлено: `block_device_mappings` з 16 GB gp3 у launch template (build-EC2 і app-інстанси).
- SSM-агент на інстансах не реєструвався (причина невідома) — для діагностики використано SSH (key pair `todoai-build-key`, SG для додатка тимчасово відкривала :22; після apply правило прибране Terraform).
- Політики користувача `Val`: група `Demo` (EC2/ECR/SSM FullAccess) + `IAMFullAccess`, `AmazonRoute53FullAccess` + додано `ElasticLoadBalancingFullAccess`, `AutoScalingFullAccess` (для Terraform) та inline `ec2-instance-connect-ssh`.
