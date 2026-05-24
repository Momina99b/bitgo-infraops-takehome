variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix for resources"
  type        = string
  default     = "infraops-takehome"
}

variable "container_image" {
  description = "Container image for the BitGo web service"
  type        = string
  default     = "ghcr.io/therealdwright/scalable-web-service:v1"
}

variable "container_port" {
  description = "Port exposed by the container"
  type        = number
  default     = 8080
}

variable "min_task_count" {
  description = "Minimum number of ECS tasks"
  type        = number
  default     = 2
}

variable "max_task_count" {
  description = "Maximum number of ECS tasks"
  type        = number
  default     = 6
}