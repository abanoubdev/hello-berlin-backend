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
      tests/               unit tests, run with a fake AWS (free, offline)
  live/
    prod/
      env.hcl              environment name + region (eu-central-1, Frankfurt)
      vpc/terragrunt.hcl   "use the vpc module with these values in prod"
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

```sh
cd infra/live/prod/vpc
terragrunt plan     # shows what WOULD be created; changes nothing
terragrunt apply    # creates it, after you type "yes"
```

The first run asks to create the S3 bucket `hello-berlin-tfstate-<account id>`
for Terraform's state. Answer yes. Terraform uses it to remember what it has
created; never delete it by hand.

To remove everything from this unit: `terragrunt destroy`.
