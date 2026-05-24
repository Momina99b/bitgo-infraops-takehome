output "alb_url" {
  description = "Direct ALB HTTP endpoint"
  value       = "http://${aws_lb.app.dns_name}"
}

output "cloudfront_https_url" {
  description = "Public HTTPS endpoint"
  value       = "https://${aws_cloudfront_distribution.app.domain_name}"
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for ECS container logs"
  value       = aws_cloudwatch_log_group.app.name
}