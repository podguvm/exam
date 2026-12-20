output "alb_dns_name" {
  description = "Public DNS name of the ALB"
  value       = aws_lb.app.dns_name
}

output "app_url" {
  description = "Public URL of the app"
  value       = "http://${var.app_subdomain}.${var.hosted_zone_name}"
}

output "asg_name" {
  description = "Auto Scaling Group name"
  value       = aws_autoscaling_group.app.name
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "ecr_repository_uri" {
  description = "ECR repository URI used by the app"
  value       = var.ecr_repository_uri
}
