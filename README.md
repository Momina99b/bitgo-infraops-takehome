# InfraOps Take-Home

This repo contains a Terraform deployment for the provided scalable web service on AWS. The app was already given as a container image, so I focused on the infrastructure around it: routing, scaling, reliability, observability, and IAM.

The container image used is:

```text
ghcr.io/therealdwright/scalable-web-service:v1
```

## Running Endpoint

HTTPS endpoint:

```text
https://d300ukz0fl5dni.cloudfront.net
```

I also tested the direct ALB endpoint during deployment:

```text
http://infraops-takehome-alb-740570169.us-east-1.elb.amazonaws.com
```

The CloudFront endpoint returned `HTTP/2 200`, and the ALB endpoint returned `HTTP/1.1 200`.

The app exposes:

```text
/        hello world JSON response
/health  health check endpoint
/metrics Prometheus-format metrics
```

## Architecture

The request path is:

```text
Client
  ↓ HTTPS
CloudFront
  ↓ HTTP
Application Load Balancer
  ↓
ECS Fargate Service
  ↓
Provided web service container
```

The service runs on ECS Fargate behind an Application Load Balancer. CloudFront sits in front of the ALB to provide a public HTTPS endpoint without needing to set up a custom domain and certificate.

I chose ECS Fargate because it fit the scope of the assignment well. The main goal was to show the infrastructure around the app, not to spend most of the time managing EC2 instances or setting up a Kubernetes cluster. Fargate still let me show horizontal scaling, load balancing, health checks, IAM roles, and CloudWatch observability.

## What Scales

The ECS service starts with 2 running tasks and can scale up to 6 tasks.

Autoscaling is handled by ECS Service Auto Scaling using target tracking on average CPU utilization. The target is set to 50% CPU. When CPU usage rises above the target, ECS increases the desired task count. When load drops, it scales the service back down.

I used CPU utilization because it is simple to understand, easy to observe, and good enough for this small test service. The provided app also exposes Prometheus metrics at `/metrics`, so in a more complete version I would consider using request rate, latency, or in-flight requests as scaling signals.

## Reliability

The service runs with a minimum of 2 ECS tasks across 2 public subnets in different availability zones. The ALB performs health checks against the app's `/health` endpoint and only routes traffic to healthy targets.

I verified that the service was running with:

```text
desired: 2
running: 2
pending: 0
status: ACTIVE
```

I also made repeated requests to the CloudFront endpoint and saw responses from two different internal hostnames:

```text
ip-10-0-1-30.ec2.internal
ip-10-0-0-186.ec2.internal
```

This shows that traffic is being served by more than one task. If one task fails, the ALB should stop routing to it and ECS should replace it.

## Observability

The container logs are sent to CloudWatch Logs under:

```text
/ecs/infraops-takehome
```

I also added a CloudWatch alarm for unhealthy ALB targets. This gives a basic signal for whether the load balancer is seeing unhealthy tasks.

The app also exposes Prometheus-format metrics at `/metrics`, including request count, latency, in-flight requests, memory usage, and CPU time. I did not set up a full Prometheus/Grafana stack because of the time budget, but the endpoint is available for future metric scraping.

With more time, I would add a fuller dashboard with request count, target response time, ECS CPU/memory, running task count, ALB 5xx errors, and selected application metrics from `/metrics`.

## IAM

The ECS task execution role uses the standard ECS task execution permissions needed to pull the container image and send logs to CloudWatch.

The application task role does not have extra AWS permissions because the app does not need to call AWS APIs. This keeps the app role narrow and avoids putting long-lived credentials inside the container.

## Security Notes

The public entry point is CloudFront over HTTPS. The ALB security group allows HTTP traffic, and the ECS task security group only accepts application traffic from the ALB security group on port 8080.

For this time-boxed version, the ECS tasks run in public subnets with public IPs. They are still not directly open to the internet because their security group only allows inbound traffic from the ALB.

In a more production-ready version, I would move the ECS tasks into private subnets and use NAT or VPC endpoints for outbound access.

## Cost Trade-Offs

I kept the deployment small:

- 2 minimum Fargate tasks
- 256 CPU units and 512 MB memory per task
- maximum of 6 tasks
- short CloudWatch log retention
- CloudFront limited to a lower-cost price class

This should be enough to demonstrate the architecture without leaving unnecessary resources running.

## What I Would Add With Another Week

If I had more time, I would add:

- Private subnets for ECS tasks
- VPC endpoints or NAT for outbound access
- A more complete CloudWatch dashboard
- Alarms for ALB 5xx errors, high latency, and ECS CPU/memory
- Prometheus or Grafana integration using the app's `/metrics` endpoint
- A small load test script with before/after scaling notes
- CI/CD for Terraform plan/apply
- AWS WAF in front of CloudFront
- HTTPS from CloudFront to the ALB using a custom domain and ACM certificate
