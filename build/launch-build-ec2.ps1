# =============================================================================
# launch-build-ec2.ps1
# Phase 2: launches the build EC2 instance (Amazon Linux 2023, t3.micro),
# creates its IAM role (ECR push + SSM), and runs the Docker build via SSM.
# Requires: AWS CLI v2, IAM_FullAccess attached to the calling user.
# Usage:   .\launch-build-ec2.ps1
# =============================================================================
$REGION   = 'eu-north-1'
$ROLE     = 'todoai-build-role'
$PROFILE  = 'todoai-build-profile'
$SG_NAME  = 'todoai-build-sg'

Write-Host '== [1/7] Latest Amazon Linux 2023 AMI =='
$AMI = aws ec2 describe-images --region $REGION --owners amazon `
  --filters "Name=name,Values=al2023-ami-*-x86_64" "Name=state,Values=available" `
  --query 'sort_by(Images,&CreationDate)[-1].ImageId' --output text
if ($AMI -notlike 'ami-*') { throw "AMI lookup failed: $AMI" }
Write-Host "AMI = $AMI"

Write-Host '== [2/7] Default VPC + subnet =='
$VPC = aws ec2 describe-vpcs --region $REGION --filters "Name=isDefault,Values=true" --query 'Vpcs[0].VpcId' --output text
$SUBNET = aws ec2 describe-subnets --region $REGION --filters "Name=vpc-id,Values=$VPC" --query 'Subnets[0].SubnetId' --output text
Write-Host "VPC=$VPC SUBNET=$SUBNET"

Write-Host '== [3/7] IAM role for build instance =='
# NOTE: pass JSON via file:// — PowerShell 5.1 mangles inline quotes for native commands
$trust = '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
$trustFile = Join-Path $env:TEMP 'trust.json'
[IO.File]::WriteAllText($trustFile, $trust, [Text.UTF8Encoding]::new($false))
aws iam create-role --role-name $ROLE --assume-role-policy-document "file://$trustFile" --query 'Role.Arn' --output text
aws iam attach-role-policy --role-name $ROLE --policy-arn arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser
aws iam attach-role-policy --role-name $ROLE --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam create-instance-profile --instance-profile-name $PROFILE | Out-Null
aws iam add-role-to-instance-profile --instance-profile-name $PROFILE --role-name $ROLE
Start-Sleep -Seconds 15   # IAM propagation

Write-Host '== [4/7] Security group (egress only, no inbound; SSM works outbound) =='
$SG = aws ec2 create-security-group --region $REGION --group-name $SG_NAME `
  --description 'Build instance - outbound only' --vpc-id $VPC --query 'GroupId' --output text
Write-Host "SG = $SG"

Write-Host '== [5/7] Launch instance =='
$ID = aws ec2 run-instances --region $REGION --image-id $AMI --instance-type t3.micro `
  --subnet-id $SUBNET --security-group-ids $SG `
  --iam-instance-profile "Name=$PROFILE" `
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=todoai-build}]' `
  --query 'Instances[0].InstanceId' --output text
Write-Host "Instance = $ID"

Write-Host '== [6/7] Waiting for SSM online =='
$ping = ''
for ($i = 0; $i -lt 20; $i++) {
  $ping = aws ssm describe-instance-information --region $REGION --filters "Key=InstanceIds,Values=$ID" `
    --query 'InstanceInformationList[0].PingStatus' --output text 2>$null
  if ($ping -eq 'Online') { break }
  Start-Sleep -Seconds 15
}
if ($ping -ne 'Online') { throw "SSM did not come online (last: $ping)" }
Write-Host 'SSM Online'

Write-Host '== [7/7] Running build script via SSM =='
# Multi-line script is passed via a JSON file (PowerShell mangles inline quotes)
# Use [IO.File]::ReadAllText (raw .NET string) + -InputObject to get a clean JSON string
$script = [IO.File]::ReadAllText("$PSScriptRoot\build-on-ec2.sh")
$paramsFile = Join-Path $env:TEMP 'ssm-build-params.json'
$json = ConvertTo-Json -InputObject @{ commands = @($script) } -Compress
[IO.File]::WriteAllText($paramsFile, $json, [Text.UTF8Encoding]::new($false))
$cmdId = aws ssm send-command --region $REGION --document-name AWS-RunShellScript `
  --instance-ids $ID --parameters "file://$paramsFile" --query 'Command.CommandId' --output text
Write-Host "CommandId = $cmdId (waiting up to 10 min)..."
aws ssm wait command-executed --region $REGION --instance-ids $ID --command-id $cmdId

Write-Host '== Build output =='
aws ssm get-command-invocation --region $REGION --instance-ids $ID --command-id $cmdId `
  --query '[Status,StandardOutputContent,StandardErrorContent]' --output json

Write-Host ''
Write-Host "BUILD INSTANCE: $ID  (terminate after verification)"
