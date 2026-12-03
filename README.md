# AWS private landing zone lab

A small, security-first AWS environment built entirely in Terraform and
deployed by GitHub Actions with no stored credentials.

## What it builds

- VPC (10.0.0.0/16) with a public and a private subnet
- An EC2 instance in the private subnet with **no public IP, no SSH key,
  and no inbound security group rules**
- Administrative access via SSM Session Manager over **VPC interface
  endpoints**, so no traffic reaches the internet
- IAM role and instance profile for the instance (no stored credentials)
- VPC Flow Logs to CloudWatch
- Remote state in S3 with encryption, versioning and native locking

## Pipeline

GitHub Actions authenticates to AWS using **OIDC workload identity
federation** — no access keys are stored anywhere. Pull requests run
`fmt`, `validate`, Checkov and `terraform plan`.

## Verified behaviour

VPC Flow Logs confirm every flow from the instance stays within
10.0.2.0/24 to the VPC endpoints on port 443. No packets to any public
address.

## Known limitations

- The GitHub Actions role uses `AdministratorAccess`. Production would
  scope it to the services this stack uses, plus a permission boundary.
- The trust policy allows any branch in this repo. Production would pin
  it to a specific GitHub environment.
- Flow log group is not KMS-encrypted (CKV_AWS_158, suppressed). A
  regulated workload would use a customer-managed key.
- Single AZ. Production would span at least two.

## Note on OIDC

The IAM trust policy matches GitHub's `sub` claim including immutable
owner and repository IDs (`owner@123/repo@456`). The name-only form shown
in most AWS and GitHub documentation does not match repositories with
immutable OIDC claims enabled. Confirmed by decoding the token in a
workflow run rather than assuming.
