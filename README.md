# Hello Berlin backend

Backend for the Hello Berlin makeup ordering app: the AWS infrastructure and
the Node.js API the Android app talks to.

```
infra/     AWS infrastructure as code (Terraform + Terragrunt)
service/   Node.js API (hexagonal architecture, built test-first)   <- step 3
docs/      Notes and decisions
```

## Build plan

| Step | What | Status |
|------|------|--------|
| 1 | Terraform/Terragrunt project + minimal VPC | written, not applied |
| 2 | Secrets Manager + smallest RDS MySQL | written, not applied |
| 3 | Node.js service with `/health` endpoint (TDD, hexagonal) | |
| 4 | Deploy the service on ECS Fargate | |
| 5 | Load balancer, domain and HTTPS | |

See [infra/README.md](infra/README.md) for how the infrastructure works and how to run it.
