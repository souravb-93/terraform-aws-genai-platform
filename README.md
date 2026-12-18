# terraform-aws-genai-platform

Terraform modules for a GenAI service on AWS: a **FastAPI container on ECS Fargate**, **RDS
PostgreSQL for pgvector**, **Amazon Bedrock** access scoped to named models, **KMS** and **Secrets
Manager** throughout, and a **GitHub Actions pipeline that deploys with OIDC**, so no AWS access
keys exist anywhere.

```
                       Internet
                          |  HTTPS only (TLS 1.3 policy, :80 redirects)
                   +------v------+   public subnets
                   |     ALB     |
                   +------+------+
   private subnets        |
   +----------------------v----------------------+
   |  ECS Fargate service (ARM64, non-root,       |      VPC endpoints (no internet needed):
   |  read-only root fs, circuit-breaker rollback)|----> Bedrock runtime, Secrets Manager,
   +------+----------------------+----------------+      ECR, CloudWatch Logs, S3
          | 5432                 | task role: InvokeModel on named models only
   +------v--------+      +------v----------+
   | RDS PostgreSQL|      |  Amazon Bedrock |
   | + pgvector    |      +-----------------+
   +---------------+       KMS key encrypts: RDS, its secret, logs, ECR images

 GitHub Actions --OIDC--> deploy role (push one image, update one service) --> ECR / ECS
```

## Modules
| Module | What it builds |
| --- | --- |
| `kms` | One customer-managed key, rotation on, with a CloudWatch Logs statement scoped to this account and region. |
| `network` | VPC over 2 or 3 AZs, public and private subnets, NAT (shared or per AZ), flow logs, the default security group emptied, interface endpoints and an S3 gateway endpoint. |
| `database` | RDS PostgreSQL 16: encrypted, Multi-AZ, private, TLS forced, deletion protection, final snapshot, Performance Insights, enhanced monitoring, log exports. The master password is generated and kept by RDS in Secrets Manager under your key: **it is never in Terraform state or a variable**. |
| `bedrock` | An IAM policy that allows `InvokeModel` on the listed model ids only (wildcards refused by validation) and encrypted model-invocation logging. |
| `ecr` | Immutable tags, scan on push, KMS encryption, lifecycle rules. |
| `service` | ALB with HTTPS only, ECS cluster, task and service, roles split into execution and task, secrets injected from Secrets Manager, CPU autoscaling, deployment circuit breaker with rollback. |
| `github_oidc` | The OIDC provider and one deploy role. Its trust policy must name the repository and a branch or environment (a wildcard fails validation); its permissions are one repository, one service and `PassRole` to ECS only. |

`examples/complete` wires them together; `app/` is a small FastAPI service (health check and one
Bedrock call) so there is something real to deploy.

## Use
```
cd examples/complete
terraform init
terraform apply -var certificate_arn=arn:aws:acm:... \
  -var 'github_subjects=["repo:YOUR_ORG/YOUR_REPO:ref:refs/heads/main"]'
```
1. The service needs an image before it can be healthy. Apply the `ecr` module first
   (`-target=module.ecr`), push any image tagged `bootstrap`, then apply the rest. After that the
   pipeline owns image changes.
2. Run `scripts/enable-pgvector.sql` once as the master user (RDS ships pgvector but leaves it
   off). Terraform cannot do this without network access to the database.
3. Enable access to your chosen models in the Bedrock console. Model access is not an IAM matter.
4. Set the repository variables from `terraform output`: `AWS_DEPLOY_ROLE_ARN`, `AWS_REGION`,
   `ECR_REPOSITORY`, `ECS_CLUSTER`, `ECS_SERVICE`. Then every push to `main` that touches `app/`
   builds, pushes and rolls the service through `.github/workflows/deploy.yml`.

## Decisions worth knowing
- **No long-lived credentials**: the database password is RDS-managed, and deploys use OIDC.
- **Tags are immutable and are the commit hash**, so a running task definition always names an
  exact image, and rollback is "deploy the previous commit".
- **Terraform ignores the task definition and desired count after creation** (`ignore_changes`),
  because the pipeline and autoscaling change them. Terraform owns everything else.
- **The tasks have no inbound path except the load balancer**, and outbound only on 443 and 5432.
- **There is no plain-HTTP mode**: a certificate is required.
- **Costs**: NAT gateways, interface endpoints (each is billed per AZ per hour), Multi-AZ RDS and
  the ALB all cost money while idle. `single_nat_gateway`, `database_multi_az` and
  `enable_interface_endpoints` are the levers; **this has not been priced here**.

## Status: what is and is not verified
- Verified here: `terraform fmt` is clean and `terraform validate` succeeds for every module and
  the example, against AWS provider 6.x, so names, arguments and types are right. The app's
  4 tests pass.
- **Not verified: nothing has been planned or applied against a real AWS account.** I had no AWS
  account to use, so permissions, quotas, Bedrock model access, the RDS engine version
  (`16.4` is a default to check with `aws rds describe-db-engine-versions`), the KMS key
  policy's interaction with each service, and whether `terraform plan` shows what is intended are
  all untested. Expect to fix small things on a first real apply.
- **The deploy workflow has never run.** The image build, `describe-task-definition` round trip
  and the OIDC trust conditions are written from the AWS and GitHub documentation.
- CI runs `fmt`, `validate`, a Checkov scan and the app tests on every push, and all passed on
  GitHub. The first Checkov run reported 271 passed and 7 failed. I fixed one for real (load
  balancer access logs now go to a private, versioned, expiring S3 bucket) and suppressed six with
  a written reason next to each: three are the KMS key-policy `Resource: "*"` idiom, which refers
  to the key itself; port 80 only returns a redirect; the availability-zone lookup is already
  limited to regular zones (it now also excludes Local Zones); and the WAF is an optional
  attachment (`waf_acl_arn`) rather than a hidden cost. The step still reports rather than blocks,
  and a scanner passing is not a security review.
- Not built: remote state and locking (bring your own S3 backend), a WAF rule set (only the
  attachment point), DNS records, alarms and dashboards, a database migration job, and
  per-environment layouts.

MIT licensed.
