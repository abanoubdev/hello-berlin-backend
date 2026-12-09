# Infrastructure

Everything in AWS is described in code here. Nothing is clicked together in
the AWS console, so it can be reviewed, repeated and torn down.

## The two tools

- **Terraform** reads `.tf` files that describe resources ("a VPC with this IP
  range") and creates, changes or deletes real AWS resources to match.
- **Terragrunt** is a thin wrapper around Terraform. It lets us write shared
  settings once (`root.hcl`: state storage, region, tags) instead of
  repeating them in every folder.

## Layout

```
infra/
  root.hcl                 shared settings for every unit
  modules/                 reusable building blocks (plain Terraform)
    vpc/                   the network
    security/              firewalls (security groups)
    database/              RDS MySQL + its password in Secrets Manager
      tests/               each module has unit tests, run with a fake AWS (free, offline)
  live/
    prod/
      env.hcl                   environment name + region (eu-central-1, Frankfurt)
      vpc/terragrunt.hcl        "use the vpc module with these values in prod"
      security/terragrunt.hcl   needs vpc
      database/terragrunt.hcl   needs vpc + security
```

A **module** is the recipe. A **unit** under `live/` is the recipe used once
with real values. Later steps add `live/prod/database`, `live/prod/service`
and so on, each reading outputs from the units it depends on.

## Step 1: the network (VPC)

A VPC is your own private network inside AWS. Ours has:

| Part | Why |
|------|-----|
| VPC `10.0.0.0/16` | The private address range everything lives in. |
| 2 public subnets (`10.0.0.0/24`, `10.0.1.0/24`) | For the load balancer and the server. They can reach the internet through the internet gateway. |
| 2 private subnets (`10.0.100.0/24`, `10.0.101.0/24`) | For the database. No route to the internet at all. |
| Internet gateway | The VPC's door to the internet. |
| 2 availability zones | Two separate data centers in Frankfurt. RDS insists on this, and it keeps us up if one has trouble. |
| Default security group emptied | AWS's default group allows everything between members; we disable it so nothing uses it by accident. |

There is **no NAT gateway**. It is the usual way to let private servers reach
the internet, but it costs about $35/month by itself. Instead the server runs
in a public subnet, and its security group (step 4) only accepts traffic from
the load balancer. The database stays fully private.

Cost of step 1 on its own: **$0** (VPCs, subnets, route tables and internet
gateways are free).

## Step 2: the database and its password

### Security groups (`modules/security`)

A security group is a firewall attached to a resource. We create two:

| Group | Lets in | Lets out |
|-------|---------|----------|
| `app` (the API service, step 4) | nothing yet; the load balancer is allowed in at step 5 | everything (database, AWS APIs, image download) |
| `db` (the database) | MySQL port 3306, **only** from members of `app` | nothing |

The senior's plan said "same security group". Two groups with a rule between
them gives the same result (the service can reach the database) but nothing
else can, not even other things we add to the VPC later.

### RDS MySQL (`modules/database`)

| Setting | Value | Why |
|---------|-------|-----|
| Engine | MySQL 8.4 | Current long-term-support version; small updates applied automatically. |
| Size | `db.t4g.micro` | Smallest available (1 GB RAM). Plenty for one shop; can be resized later with a few minutes of downtime. |
| Disk | 20 GB gp3, encrypted, grows to 50 GB on its own | Cheapest SSD type. |
| Placement | Private subnets, `publicly_accessible = false` | Not reachable from the internet at all. |
| Copies | Single AZ | Minimal cost. `multi_az = true` later doubles cost but survives a data center outage. |
| Backups | Daily, kept 7 days, plus a final snapshot if ever deleted | You can restore to any point in the last 7 days. |
| Deletion protection | On | AWS refuses to delete it until you turn this off first. |

### The password (Secrets Manager)

We never choose or type the database password. With
`manage_master_user_password = true`, AWS generates it, stores it in
Secrets Manager, and rotates it every 7 days. It is never in Git, never in
Terraform's state, never on your laptop. In step 4 the service is given
permission to read that one secret when it starts.

To look at it yourself (e.g. to connect with a database tool later):
AWS console, Secrets Manager, the secret named `rds!db-...`.

The admin user is for setup and migrations. Later, when the service has
tables, we'll give it its own user with only the permissions it needs.

### Cost

About **$15/month**: roughly $12 for the `db.t4g.micro` instance, $2-3 for
20 GB of disk, $0.40 for the secret. (Estimates for Frankfurt; check the
AWS pricing calculator. A new AWS account's free-tier credits may cover it at first.)

## Running it

### One-time setup on your Mac

```sh
brew install terraform terragrunt awscli
aws configure    # or `aws configure sso`; use an IAM user/role, never the root account
aws sts get-caller-identity   # check you are logged in to the right account
```

### Tests (free, no AWS account needed)

```sh
cd infra/modules/vpc
terraform init -backend=false
terraform test
```

### Preview and apply

One unit at a time:

```sh
cd infra/live/prod/vpc
terragrunt plan     # shows what WOULD be created; changes nothing
terragrunt apply    # creates it, after you type "yes"
```

Or everything under `prod/` in the right order (vpc, then security, then database):

```sh
cd infra/live/prod
terragrunt run --all plan
terragrunt run --all apply
```

The database takes about 5 to 10 minutes to create.

The first run asks to create the S3 bucket `hello-berlin-tfstate-<account id>`
for Terraform's state. Answer yes. Terraform uses it to remember what it has
created; never delete it by hand.

To remove a unit: `terragrunt destroy`. The database refuses until you set
`deletion_protection = false` in `live/prod/database/terragrunt.hcl` and apply
that first. That's on purpose.
