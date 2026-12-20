---
name: aws-infra-deploy
description: Deploy a containerized web app to AWS end-to-end: build Docker image on EC2, push to ECR, provision VPC + EC2 Auto Scaling Group + ALB + autoscaling policy + Route53 alias with Terraform, then verify. Use when the user asks to deploy an app to AWS, push an image to ECR, set up an ALB/autoscaling with Terraform, or expose an app via Route53.
---

# AWS Infra Deploy (ECR + EC2 ASG + ALB + Route53)

End-to-end workflow used for the AWS exam task. Adapt names/region to the user's case.

## Prerequisites (verify FIRST — these are the usual blockers)

1. **System clock.** AWS API rejects requests if the local clock drifts >5 min
   (`Signature expired` errors). Check: compare `[DateTime]::UtcNow` with an HTTP
   `Date` header. Fix on Windows: run a batch that does
   `sc config w32time start= auto` → `w32tm /config /syncfromflags:manual
   /manualpeerlist:"time.windows.com" /update` → `net stop/start w32time` →
   `w32tm /resync /force` (requires admin; batch must self-elevate).
   Service name is `w32time`, NOT `w32tm`.
2. **AWS credentials** in `~/.aws/credentials`. Keep that file **ASCII-only** —
   AWS CLI fails with `Unable to parse config file` if it contains Cyrillic.
3. **Probe permissions before building anything.** Many exam/sandbox users have
   partial rights. Test each with a cheap call (create → delete if succeeded):
   - `sts get-caller-identity` (account id + who you are)
   - `ecr get-authorization-token`, `ec2 describe-availability-zones`
   - `route53 list-hosted-zones` (needed for the final alias record!)
   - `iam create-role` + `delete-role` (Terraform needs it for instance profiles)
   - `ec2 create-vpc` + `delete-vpc` (proves EC2 write access)
   Report a permission matrix to the user and ask them to attach the missing
   AWS managed policies (`IAM_FullAccess`, `AmazonRoute53FullAccess`, …) via
   console — restricted users usually cannot fix their own IAM rights.

## Phase A — Docker image → ECR (build on EC2 when no local Docker)

1. `aws ecr create-repository --repository-name <name> --region <region>`
   → note `repository.repositoryUri`.
2. Launch a build instance: Amazon Linux 2023, t3.micro, public IP, default VPC,
   no inbound rules (SSM works over outbound). Instance profile needs
   `AmazonEC2ContainerRegistryPowerUser` + `AmazonSSMManagedInstanceCore`.
   Creating the role requires `iam:CreateRole` + `iam:AttachRolePolicy` +
   `iam:CreateInstanceProfile` + `iam:AddRoleToInstanceProfile`.
3. Run the build via SSM (output visible in real time, unlike user-data):
   `aws ssm send-command --document-name AWS-RunShellScript --instance-ids <id>
   --parameters commands=["..."]`. Script: `dnf install -y docker git` →
   `systemctl enable --now docker` → `git clone <repo>` → `docker build -t x .` →
   `aws ecr get-login-password | docker login --username AWS --password-stdin
   <account>.dkr.ecr.<region>.amazonaws.com` → `docker tag` → `docker push`.
4. Verify: `aws ecr list-images --repository-name <name>`.
5. Terminate the build instance.

## Phase B — Terraform: VPC + EC2 ASG + ALB + autoscaling

Layout: `versions.tf`, `providers.tf`, `variables.tf`, `network.tf`, `compute.tf`,
`alb.tf`, `route53.tf`, `outputs.tf`. Local state; **gitignore `*.tfstate`**.

- **network**: VPC (DNS hostnames on), 2 public subnets across 2 AZs
  (`data.aws_availability_zones`), IGW, public route table `0.0.0.0/0`,
  SG for ALB (ingress 80 from `0.0.0.0/0`), SG for app instances
  (ingress 80 **only from the ALB SG** — never 0.0.0.0/0).
- **compute**: latest AL2023 AMI (`al2023-ami-*-x86_64`, owner `amazon`);
  IAM role with `AmazonEC2ContainerRegistryReadOnly` +
  `AmazonSSMManagedInstanceCore`; launch template with `user_data =
  base64encode(...)` that installs docker, `ecr get-login-password | docker
  login`, `docker pull`, `docker run -d -p 80:80`; IMDSv2 `http_tokens =
  "required"`; ASG min 1 / desired 2 / max 3, `health_check_type = "ELB"`,
  `target_group_arns`; target-tracking policy:
  `policy_type = "TargetTrackingScaling"`,
  `predefined_metric_type = "ASGAverageCPUUtilization"`, `target_value = 70`.
  (Do NOT put `scale_in_cooldown`/`scale_out_cooldown` inside
  `target_tracking_configuration` — unsupported argument.)
- **alb**: internet-facing ALB in the 2 public subnets; target group
  `target_type = instance`, port 80, health check `path = "/"`; listener :80
  → forward. TG name ≤ 32 chars.
- **route53**: `data aws_route53_zone` (existing zone) + `aws_route53_record`
  type A with `alias { name = alb.dns_name, zone_id = alb.zone_id,
  evaluate_target_health = true }`.
- Workflow: `terraform init` → `fmt` → `validate` (no AWS calls) → `plan` →
  show the plan to the user → `apply`.
- User-data pulls the ECR image, so **the image must exist before apply**.

## Phase C — Verification checklist

- `aws ecr list-images` → image present
- `terraform state list` → all resources
- `aws autoscaling describe-policies` → target-tracking policy attached
- `aws elbv2 describe-target-health` → healthy targets
- DNS: `Resolve-DnsName todo.<domain>` resolves to ALB
- `curl http://todo.<domain>` → 200 from the app
- Load test optional: watch ASG scale-out under CPU load

## Phase D — Report + cleanup

Write results into the repo (README report, VERIFICATION checklist), commit and
push. Always give the user a `terraform destroy` + ECR/build-instance cleanup
instructions — exam infra costs real money per hour.
