# 🧹 Інструкція з очищення ресурсів (після екзамену)

Ресурси платять гроші, поки працюють. Після здачі екзамену — виконайте по порядку.

> **Статус (20.12.2026): очищення ВИКОНАНО** (див. «Журнал» внизу).

## 1. Terraform (VPC, ALB, ASG, EC2, IAM, Route53-запис)

```powershell
cd "D:\ITStep\20.12.2026 exam\exam\infra"
terraform destroy -auto-approve
```

Це видалить: VPC, підмережі, SG, ALB, Target Group, ASG, Launch Template,
EC2-інстанси, IAM-роль/профіль, **Alias-запис Route53**.

> Запис `todo.podguvm.pp.ua` видалиться разом із apply-стейтом. Hosted zone
> `podguvm.pp.ua` НЕ видаляється (data source, не ресурс) — видаляйте вручну,
> якщо більше не потрібен: Route53 → Hosted zones → podguvm.pp.ua → Delete
> (коштує $0.50/міс).

## 2. Build-EC2 (якщо ще працює)

```powershell
aws ec2 terminate-instances --instance-ids <BUILD_INSTANCE_ID> --region eu-north-1
aws ec2 delete-key-pair --key-name todoai-build-key --region eu-north-1
```

## 3. Роль/профіль build-EC2 (створювалась через CLI)

```powershell
aws iam remove-role-from-instance-profile --instance-profile-name todoai-build-profile --role-name todoai-build-role
aws iam delete-instance-profile --instance-profile-name todoai-build-profile
aws iam detach-role-policy --role-name todoai-build-role --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser
aws iam detach-role-policy --role-name todoai-build-role --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam delete-role --role-name todoai-build-role
```

## 4. ECR-репозиторій (образи)

```powershell
aws ecr delete-repository --repository-name todoai --region eu-north-1 --force
```

## 5. Тимчасові SG (створювались поза Terraform)

```powershell
aws ec2 delete-security-group --group-id sg-098a7666ddb7833c4 --region eu-north-1   # build SG
```

## 6. Політики, додані користувачу Val (для Terraform/діагностики)

```powershell
aws iam detach-user-policy --user-name Val --policy-arn arn:aws:iam::aws:policy/ElasticLoadBalancingFullAccess
aws iam detach-user-policy --user-name Val --policy-arn arn:aws:iam::aws:policy/AutoScalingFullAccess
aws iam delete-user-policy --user-name Val --policy-name ec2-instance-connect-ssh
```

## 7. Локальні файли

```powershell
# Ключі AWS — видалити з диску (після екзамену)
Remove-Item C:\Users\8a21s\.aws\credentials, C:\Users\8a21s\.aws\config
```

## Журнал очищення 20.12.2026 (виконано)

- ✅ `terraform destroy -auto-approve` — 20 ресурсів видалено
- ✅ build-EC2 `i-04238c05b880ccdac` терміновано (ще до cleanup)
- ✅ key pair `todoai-build-key` видалено
- ✅ build-SG `sg-098a7666ddb7833c4` видалено
- ✅ ECR `todoai` видалено (з образом)
- ✅ роль `todoai-build-role` + профіль `todoai-build-profile` видалено
- ✅ тимчасові політики `Val` знято (ELB, ASG, inline EIC)
- ⬜ Hosted zone `podguvm.pp.ua` — **лишилась** ($0.50/міс); видалити у консолі, якщо не потрібна
- ⬜ локальні `~\.aws\credentials` — **лишились** (видалити вручну після екзамену)
- ✅ GitHub `podguvm/exam` — **не чіпав** (усе запушено)

## Орієнтовна вартість, доки працює (~день):

| Ресурс | Ціна |
|---|---|
| ALB | ≈ $0.0225/год (~$0.54/день) |
| 2× t3.micro | ≈ $0.021/год (~$0.50/день) |
| Route53 hosted zone | $0.50/міс (якщо лишиться) |
