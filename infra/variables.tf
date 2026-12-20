variable "region" {
  type        = string
  default     = "eu-north-1"
  description = "AWS region"
}

variable "app_name" {
  type        = string
  default     = "todoai"
  description = "Name prefix for all resources"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "CIDR block for the new VPC"
}

variable "instance_type" {
  type        = string
  default     = "t3.micro"
  description = "EC2 instance type for app servers"
}

variable "ecr_repository_uri" {
  type        = string
  description = "ECR repository URI (e.g. 123456789012.dkr.ecr.eu-north-1.amazonaws.com/todoai)"
}

variable "hosted_zone_name" {
  type        = string
  default     = "podguvm.pp.ua"
  description = "Route53 hosted zone (domain) for the app"
}

variable "app_subdomain" {
  type        = string
  default     = "todo"
  description = "Subdomain for the app (todo.podguvm.pp.ua)"
}
