# 🧹 Інструкція з очищення ресурсів (після екзамену)

Ресурси платять гроші, поки працюють. Після здачі екзамену — виконайте по порядку.

## 1. Terraform (VPC, ALB, ASG, EC2, IAM, Route53-запис)

```powershell
cd C:\Users\mka.STEP.004\exam-workspace\exam\infra
C:\Users\mka.STEP.004\tools\terraform\terraform.exe destroy -auto-approve
```

Це видалить: VPC, підмережі, SG, ALB, Target Group, ASG, Launch Template,
EC2-інстанси, IAM-роль/профіль, **Alias-запис Route53**.

> Запис `todo.podguvm.pp.ua` видалиться разом із apply-стейтом. Hosted zone
> `podguvm.pp.ua` НЕ видаляється (data source, не ресурс) — видаляйте вручну,
> якщо більше не потрібен: Route53 → Hosted zones → podguvm.pp.ua → Delete.

## 2. Build-EC2 (якщо ще працює)

```powershell
aws ec2 terminate-instances --instance-ids <BUILD_INSTANCE_ID> --region eu-north-1
aws ec2 delete-key-pair --key-name <якщо створювався> --region eu-north-1   # якщо був
```

## 3. Роль/профіль build-EC2 (створювалась через CLI)

```powershell
aws iam delete-instance-profile --instance-profile-name todoai-build-profile
aws iam delete-role-policy --role-name todoai-build-role --policy-name ecr-push
aws iam delete-role-policy --role-name todoai-build-role --policy-name ssm-core
aws iam delete-role --role-name todoai-build-role
```

## 4. ECR-репозиторій (образи)

```powershell
aws ecr delete-repository --repository-name todoai --region eu-north-1 --force
```

## 5. Локальні файли

```powershell
# Ключі AWS — видалити з диску
Remove-Item C:\Users\mka.STEP.004\.aws\credentials
# Робоча тека
Remove-Item -Recurse C:\Users\mka.STEP.004\exam-workspace
```

## Орієнтовна вартість, доки працює (~день):

| Ресурс | Ціна |
|---|---|
| ALB | ≈ $0.0225/год (~$0.54/день) |
| 2× t3.micro | ≈ $0.021/год (~$0.50/день) |
| build-EC2 t3.micro | ≈ $0.01/год (вимкнути після збірки) |
| ECR/S3/CloudWatch | копійки |
| Route53 hosted zone | $0.50/міс (якщо лишиться) |
