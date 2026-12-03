# AWS private landing zone lab

A small, security-first AWS environment built in Terraform and deployed
by GitHub Actions with no stored credentials.

## What it builds

- VPC (10.0.0.0/16) with a public and a private subnet
- An EC2 instance in the private subnet with **no public IP, no SSH key
  and no inbound security group rules**
- Administration via SSM Session Manager over **VPC interface endpoints**,
  so no traffic reaches the internet
- IAM role and instance profile for the instance; IMDSv2 enforced
- VPC Flow Logs to CloudWatch with explicit retention
- Encrypted root volume; default security group stripped of all rules
- Remote state in S3 with encryption, versioning and native locking

## Pipeline

| Trigger | Job | Role | Permissions |
|---|---|---|---|
| Pull request | plan | `...-terraform-plan` | ReadOnly + state bucket |
| Merge to main | plan, then apply | `...-terraform-apply` | Admin, behind approval |
| Manual dispatch | destroy | `...-terraform-apply` | Admin, behind approval |

Authentication is **OIDC workload identity federation** — no access keys
exist in this repository, in GitHub secrets, or on the runner. The apply
role trusts only `environment:production`, so a pull request from any
branch cannot deploy regardless of what the workflow says.

Apply runs against the saved plan artifact from the plan job, so what
deploys is what was reviewed.

Checks on every pull request: `terraform fmt`, `validate`, Checkov,
`terraform plan`.

## Verified behaviour

- VPC Flow Logs confirm every flow from the instance stays within
  10.0.2.0/24 to the VPC endpoints on port 443. No packets to any
  public address.
- A shell opened via Session Manager cannot reach the internet
  (`curl https://checkip.amazonaws.com` times out) while remaining
  fully administrable.

## Note on OIDC

The IAM trust policy matches GitHub's `sub` claim **including immutable
owner and repository IDs** (`owner@123/repo@456`). The name-only form
shown in most AWS and GitHub documentation does not match repositories
with immutable OIDC claims enabled. Confirmed by decoding the token in a
workflow run rather than assuming.

## Known limitations

- The apply role uses `AdministratorAccess`. Production would scope it to
  the services this stack uses, plus a permission boundary.
- The production environment allows self-review and administrator bypass.
  A real gate would require a different approver and disable the bypass.
- Flow log group is not KMS-encrypted (CKV_AWS_158, suppressed with a
  documented reason). A regulated workload would use a customer-managed key.
- Single availability zone. Production would span at least two.
- VPC endpoint policies are left at the AWS default (allow all). An
  anti-exfiltration design would restrict them to the organization.

## Running it

Deploy: merge to `main`, approve the `production` deployment.
Destroy: Actions → Terraform → Run workflow → `destroy`, approve.
