# ✅ Чек-лист верифікації (кроки 1–4 завдання)

Статус: **роботу призупинено на ~60%** — продовження див. `README.md`. Регіон: `eu-north-1`, акаунт: `077670310539`.

## Крок 1 — Створити Docker image

| Перевірка | Команда | Статус |
|---|---|---|
| Build-EC2 запущено з user-data | `aws ec2 describe-instances --instance-ids i-0556480680f829bb0` | ✅ running |
| Збірка завершилась успішно | консоль: маркер `BUILD_OK` | ⬜ невідомо (діагностика в README) |
| Образ у локальному Docker на інстансі | `docker images` на build-EC2 | ⬜ |

## Крок 2 — Завантажити в Amazon ECR

| Перевірка | Команда | Статус |
|---|---|---|
| Репозиторій існує | `aws ecr describe-repositories --repository-names todoai` | ✅ |
| URI | `077670310539.dkr.ecr.eu-north-1.amazonaws.com/todoai` | ✅ |
| **Образ у репозиторії** | `aws ecr list-images --repository-name todoai` | ⬜ `[]` |

## Крок 3 — ALB + autoscaling через Terraform

| Перевірка | Команда | Статус |
|---|---|---|
| Конфіги валідні | `terraform validate` | ✅ |
| `terraform apply` успішний | `terraform apply` → 0 errors | ⬜ не виконувався |
| Усі ресурси в стейті | `terraform state list` | ⬜ |
| VPC + 2 підмережі в різних AZ | `aws ec2 describe-subnets` | ⬜ |
| ALB active | `aws elbv2 describe-load-balancers` | ⬜ |
| Цілі healthy | `aws elbv2 describe-target-health` | ⬜ |
| ASG min 1 / desired 2 / max 3 | `aws autoscaling describe-auto-scaling-groups` | ⬜ |
| **Autoscaling policy (CPU 70%)** | `aws autoscaling describe-policies --auto-scaling-group-name todoai-asg` | ⬜ |
| EC2 тягнуть образ із ECR | user-data без помилок | ⬜ |

## Крок 4 — Публічний доступ через ALB + Route53

| Перевірка | Команда | Статус |
|---|---|---|
| **Hosted zone у Route53** | `aws route53 get-hosted-zone --id Z0283126HX0AHO8UXMZX` | ✅ |
| **Делегація NS у pp.ua** | `Resolve-DnsName podguvm.pp.ua -Type NS` = 4 NS зони | ⬜ дія користувача |
| Alias A-запис | `aws route53 list-resource-record-sets --hosted-zone-id Z0283126HX0AHO8UXMZX` | ⬜ (при apply) |
| DNS резолвиться | `Resolve-DnsName todo.podguvm.pp.ua` | ⬜ |
| **HTTP 200 по імені** | `curl http://todo.podguvm.pp.ua` | ⬜ |
| Доступ через ALB напряму | `curl http://<alb-dns-name>` | ⬜ |

## Загальне

| Перевірка | Статус |
|---|---|
| Всі 4 кроки виконано | ⬜ ~60% |
| Документи запушено в `podguvm/exam` | ✅ (цей коміт) |
| Cleanup-інструкція надана (`docs/CLEANUP.md`) | ✅ |
