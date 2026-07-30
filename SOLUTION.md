# Lab Solution: M4.04 — Terraform State Management & Operations

**Name:** Hafiz Abdul Quddus
**Date:** 30-07-2026
**Region:** `us-east-1`
**Terraform version used:** `1.15.7`
**AWS provider:** `hashicorp/aws v5.100.0`

---

## 1. Lab Objective

This lab was completed to practise the main Terraform state-management operations:

- Inspecting Terraform state
- Importing an existing AWS resource
- Detecting and correcting state drift
- Renaming a resource address without unnecessary recreation
- Removing a resource from state without deleting the real AWS resource
- Pulling and pushing state
- Forcing resource replacement
- Observing Terraform state locking
- Troubleshooting state/configuration mismatches

---

## 2. Important Naming Adjustment

Amazon S3 bucket names must be globally unique. The original lab names were already in use, so I added the suffix `-hafiz`.

| Lab name                     | Name used                          |
| ---------------------------- | ---------------------------------- |
| `state-ops-managed-bucket` | `state-ops-managed-bucket-hafiz` |
| `state-ops-example1`       | `state-ops-example1-hafiz`       |
| `state-ops-example2`       | `state-ops-example2-hafiz`       |
| `state-ops-unmanaged`      | `state-ops-unmanaged-hafiz`      |

---

# Step 1 — Set Up the Lab Environment

I created the Terraform configuration in the lab repository and configured the AWS provider for `us-east-1`.

Initial configuration:

```hcl
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_s3_bucket" "managed" {
  bucket = "state-ops-managed-bucket-hafiz"

  tags = {
    Name      = "Managed Bucket"
    ManagedBy = "Terraform"
  }
}

resource "aws_s3_bucket" "example1" {
  bucket = "state-ops-example1-hafiz"

  tags = {
    Name = "Example 1"
  }
}

resource "aws_s3_bucket" "example2" {
  bucket = "state-ops-example2-hafiz"

  tags = {
    Name = "Example 2"
  }
}
```

I initialized the project:

```bash
terraform init
```

Terraform successfully initialized the backend and AWS provider.

![Terraform initialization](screenshots/01-terraform-init.png)

I then created the three S3 buckets:

```bash
terraform apply -auto-approve
```

Result:

```text
Apply complete! Resources: 3 added, 0 changed, 0 destroyed.
```

![Terraform-managed buckets created](screenshots/02-terraform-bucket-created.png)

---

# Step 2 — Explore Terraform State

I listed all resources currently tracked by Terraform:

```bash
terraform state list
```

Output:

```text
aws_s3_bucket.example1
aws_s3_bucket.example2
aws_s3_bucket.managed
```

I inspected the managed bucket:

```bash
terraform state show aws_s3_bucket.managed
```

This displayed its state attributes, including:

- ARN
- Bucket name
- Region
- Tags
- Encryption configuration
- Versioning configuration
- Resource ID

I also displayed the complete state in JSON:

```bash
terraform show -json | jq '.'
```

![Terraform state exploration](screenshots/03-state-exploration.png)

### What I learned

Terraform state maps a configuration address such as:

```text
aws_s3_bucket.managed
```

to a real AWS resource such as:

```text
state-ops-managed-bucket-hafiz
```

---

# Step 3 — Create a Resource Outside Terraform

I manually created an S3 bucket using the AWS CLI:

```bash
aws s3api create-bucket \
  --bucket state-ops-unmanaged-hafiz \
  --region us-east-1
```

I tagged the bucket:

```bash
aws s3api put-bucket-tagging \
  --bucket state-ops-unmanaged-hafiz \
  --tagging 'TagSet=[{Key=Name,Value=Unmanaged Bucket}]'
```

I verified that it existed:

```bash
aws s3 ls | grep state-ops-unmanaged
```

Output confirmed:

```text
state-ops-unmanaged-hafiz
```

![Unmanaged S3 bucket created](screenshots/04-unmanaged-resource-created.png)

At this point, the bucket existed in AWS but was not managed by Terraform.

---

# Step 4 — Import the Existing Resource

I added the following resource block to `main.tf`:

```hcl
resource "aws_s3_bucket" "imported" {
  bucket = "state-ops-unmanaged-hafiz"

  tags = {
    Name      = "Imported Bucket"
    ManagedBy = "Terraform"
  }
}
```

I then imported the existing bucket:

```bash
terraform import \
  aws_s3_bucket.imported \
  state-ops-unmanaged-hafiz
```

Terraform reported:

```text
Import successful!
```

I verified it:

```bash
terraform state list | grep imported
```

Output:

```text
aws_s3_bucket.imported
```

I checked the difference between the imported AWS object and the declared configuration:

```bash
terraform plan
```

Terraform proposed an in-place tag update because the manually created bucket originally had:

```text
Name = Unmanaged Bucket
```

while the Terraform configuration required:

```text
Name      = Imported Bucket
ManagedBy = Terraform
```

![Existing bucket imported into Terraform](screenshots/05-import-resources-into-state.png)

### Key result

The existing bucket was brought under Terraform management without recreating it.

---

# Step 5 — Detect and Reconcile State Drift

I intentionally changed the tags of `example1` outside Terraform:

```bash
aws s3api put-bucket-tagging \
  --bucket state-ops-example1-hafiz \
  --tagging 'TagSet=[{Key=Name,Value=Modified Outside},{Key=Manual,Value=Change}]'
```

I detected the drift:

```bash
terraform plan
```

Terraform proposed an in-place update:

```text
Manual = Change -> null
Name   = Modified Outside -> Example 1
```

This showed that the real AWS resource no longer matched the desired Terraform configuration.

I refreshed state:

```bash
terraform refresh
```

I then planned again:

```bash
terraform plan
```

Finally, I reconciled AWS with the declared configuration:

```bash
terraform apply -auto-approve
```

Terraform restored the correct tags and also updated the imported bucket tags.

![Terraform detects and reconciles state drift](screenshots/06-handled-State-Drift.png)

### Important understanding

`terraform refresh` updates Terraform's recorded understanding of the real infrastructure. It does not change `main.tf`. A later `terraform plan` still compares the refreshed state against the desired configuration.

---

# Step 6 — Move a Resource in State

The Terraform resource address was renamed from:

```text
aws_s3_bucket.example1
```

to:

```text
aws_s3_bucket.primary
```

I moved the state entry:

```bash
terraform state mv \
  aws_s3_bucket.example1 \
  aws_s3_bucket.primary
```

Output:

```text
Move "aws_s3_bucket.example1" to "aws_s3_bucket.primary"
Successfully moved 1 object(s).
```

I updated the resource label in `main.tf`.

The safer command is:

```bash
sed -i \
  's/resource "aws_s3_bucket" "example1"/resource "aws_s3_bucket" "primary"/' \
  main.tf
```

The physical bucket name should normally remain unchanged:

```hcl
resource "aws_s3_bucket" "primary" {
  bucket = "state-ops-example1-hafiz"

  tags = {
    Name = "Example 1"
  }
}
```

![Resource moved in Terraform state](screenshots/07-move-resource-in-state.png)

### Issue encountered

The lab instruction used:

```bash
sed -i 's/example1/primary/g' main.tf
```

This command changes every occurrence of `example1`, including the physical S3 bucket name. That produced:

```text
state-ops-primary-hafiz
```

and caused Terraform to plan a destroy/recreate operation.

### Lesson

A Terraform resource address and a physical AWS resource name are different:

```text
Terraform address: aws_s3_bucket.primary
AWS bucket name:   state-ops-example1-hafiz
```

`terraform state mv` changes Terraform's internal mapping. It does not need to rename the AWS bucket.

---

# Step 7 — Remove a Resource from State

I removed `example2` from Terraform state without deleting the actual AWS bucket:

```bash
terraform state rm aws_s3_bucket.example2
```

Output:

```text
Removed aws_s3_bucket.example2
Successfully removed 1 resource instance(s).
```

I verified that it was absent from state:

```bash
terraform state list | grep example2
```

No output was returned.

I verified that the bucket still existed in AWS:

```bash
aws s3 ls | grep state-ops-example2
```

Output confirmed:

```text
state-ops-example2-hafiz
```

![Resource removed from state but retained in AWS](screenshots/08-remove-resource-from-State.png)

## Important correction to the lab instructions

After `terraform state rm`, the `example2` block was still present in `main.tf`. Therefore:

```bash
terraform plan
```

correctly proposed:

```text
+ aws_s3_bucket.example2 will be created
```

Terraform behaved this way because:

- The resource block still existed in the configuration.
- The matching resource was no longer in state.
- Terraform therefore treated it as a new resource to create.

To make Terraform stop managing `example2`, both conditions must be true:

1. `example2` is absent from Terraform state.
2. The `example2` resource block is absent from `main.tf`.

The actual S3 bucket remains in AWS.

---

# Step 8 — Pull and Push State

I pulled the active Terraform state into a backup file:

```bash
terraform state pull > state-backup.json
```

I inspected the resources:

```bash
cat state-backup.json | jq '.resources'
```

I then pushed the state:

```bash
terraform state push state-backup.json
```

The command completed without output, which indicates success.

![Terraform state pull and push](screenshots/09-push-pull-commands.png)

### Safety warning

`terraform state push` replaces the active state with the supplied state file. It should be used with extreme caution.

Before pushing a state file, I should verify:

```bash
jq -r \
  '.resources[] | "\(.type).\(.name)"' \
  state-backup.json
```

A stale or incomplete backup can cause Terraform to forget existing resources and later attempt to recreate them.

Manual state editing should not be used in production unless there is a carefully reviewed recovery procedure.

---

# Step 9 — Replace a Resource

I forced Terraform to replace the `primary` resource:

```bash
terraform apply -replace="aws_s3_bucket.primary"
```

Terraform planned:

```text
-/+ destroy and then create replacement
```

![Forced replacement plan](screenshots/10-replace-resource.png)

### Result

Terraform destroyed the old primary bucket and created:

```text
state-ops-primary-hafiz
```

The replacement itself succeeded.

However, Terraform also tried to create:

```text
state-ops-example2-hafiz
```

because `example2` had been removed from state while its configuration block remained in `main.tf`.

AWS rejected that operation with:

```text
BucketAlreadyExists
```

### Resolution

To complete the lab safely, either:

**Option A — Keep `example2` unmanaged**

Remove its resource block from `main.tf` and leave the real bucket in AWS.

```bash
terraform state rm aws_s3_bucket.example2
```

Then delete the corresponding block from `main.tf`.

**Option B — Manage it again**

Import it back into state:

```bash
terraform import \
  aws_s3_bucket.example2 \
  state-ops-example2-hafiz
```

### Key lesson

The `-replace` option marks one resource for forced replacement, but Terraform still evaluates the entire configuration.

---

# Step 10 — Handle Locked State

I started an apply in the background:

```bash
terraform apply &
APPLY_PID=$!
```

I then attempted another Terraform operation:

```bash
terraform plan
```

Terraform returned:

```text
Error: Error acquiring the state lock
```

The lock information included:

- Lock ID
- State path
- Operation type
- User
- Terraform version
- Creation time

![Terraform state lock demonstrated](screenshots/11-handle-locked-state.png)

### Why locking matters

Terraform locks the state to prevent two operations from writing to the same state simultaneously.

### Force unlock

The lock can be removed with:

```bash
terraform force-unlock <LOCK_ID>
```

This must only be used after confirming that no active Terraform operation is still using the state.

In my test, the background apply exited, so the later `kill` command reported:

```text
No such process
```

This meant the process had already ended.

---

# Final State Operations Reference

## State inspection

```bash
terraform state list
terraform state show <resource_address>
terraform show
terraform show -json | jq '.'
```

## Import

```bash
terraform import <resource_address> <resource_id>
```

Example:

```bash
terraform import \
  aws_s3_bucket.imported \
  state-ops-unmanaged-hafiz
```

## Move or rename a resource address

```bash
terraform state mv <source> <destination>
```

Example:

```bash
terraform state mv \
  aws_s3_bucket.example1 \
  aws_s3_bucket.primary
```

## Remove a resource from state

```bash
terraform state rm <resource_address>
```

Example:

```bash
terraform state rm aws_s3_bucket.example2
```

This removes Terraform's state mapping but does not delete the real AWS resource.

## Detect and reconcile drift

```bash
terraform refresh
terraform plan
terraform apply
```

## Pull and push state

```bash
terraform state pull > state-backup.json
terraform state push state-backup.json
```

## Force replacement

```bash
terraform apply -replace="<resource_address>"
```

## Force unlock

```bash
terraform force-unlock <LOCK_ID>
```

---

# Troubleshooting Performed

## 1. S3 bucket names already existed

### Error

```text
BucketAlreadyExists
```

### Cause

S3 bucket names are globally unique.

### Resolution

Added the suffix `-hafiz` to all bucket names.

---

## 2. Terraform resource block entered directly in Bash

### Error examples

```text
Command 'resource' not found
bucket: command not found
```

### Cause

Terraform HCL was pasted into the shell instead of being added to `main.tf`.

### Resolution

Added the resource block inside the Terraform configuration file.

---

## 3. Wrong resource address during state move

### Incorrect command

```bash
terraform state mv \
  aws_s3_bucket.example1-hafiz \
  aws_s3_bucket.primary
```

### Cause

`example1-hafiz` was treated as a Terraform address, but `-hafiz` was part of the physical bucket name.

### Correct command

```bash
terraform state mv \
  aws_s3_bucket.example1 \
  aws_s3_bucket.primary
```

---

## 4. Broad text replacement changed the bucket name

### Problem command

```bash
sed -i 's/example1/primary/g' main.tf
```

### Result

It changed:

```text
state-ops-example1-hafiz
```

to:

```text
state-ops-primary-hafiz
```

Terraform therefore planned resource replacement.

### Safer command

```bash
sed -i \
  's/resource "aws_s3_bucket" "example1"/resource "aws_s3_bucket" "primary"/' \
  main.tf
```

---

## 5. Removed resource was planned for creation again

### Cause

`aws_s3_bucket.example2` was removed from state but remained in `main.tf`.

### Resolution

Either remove the resource block from `main.tf` or import the bucket back into state.

---

## 6. State backup omitted a resource

After pushing a state backup that did not contain `example2`, Terraform forgot the resource and later attempted to create it again.

### Resolution

```bash
terraform import \
  aws_s3_bucket.example2 \
  state-ops-example2-hafiz
```

---

## 7. State push safety check

Terraform can reject a state push when the incoming state has the same serial but different contents.

Example:

```text
cannot overwrite existing state with serial 11
with a different state that has the same serial
```

The correct response is to inspect the current and backup states instead of immediately using `-force`.

---

# Key Learnings

1. Terraform state maps Terraform addresses to real infrastructure.
2. `terraform state list` and `terraform state show` are essential inspection tools.
3. Existing resources can be brought under management with `terraform import`.
4. Manual changes create drift between AWS, state and configuration.
5. `terraform refresh` updates state but does not change the desired configuration.
6. `terraform state mv` renames a state address without recreating the real resource.
7. `terraform state rm` does not delete the AWS resource.
8. A removed resource will be planned for creation if its configuration block still exists.
9. State backups must be checked before using `terraform state push`.
10. `terraform apply -replace` evaluates the complete configuration, not only the specified resource.
11. State locking prevents simultaneous state writes.
12. State operations should always be tested in a non-production environment.

---

# Safety Practices Followed

- Used unique S3 bucket names
- Inspected plans before applying
- Backed up state before advanced operations
- Verified state with `terraform state list`
- Verified AWS resources separately with the AWS CLI
- Avoided manually editing the live `terraform.tfstate`
- Documented configuration/state mismatches
- Used import rather than attempting to recreate existing buckets
- Treated `terraform state push` and `terraform force-unlock` as high-risk commands

---

# Conclusion

The lab successfully demonstrated Terraform state inspection, import, drift detection, reconciliation, state movement, state removal, state backup and restore concepts, resource replacement and state locking.

The most important lesson was that Terraform continuously compares three different things:

```text
main.tf configuration
        ↕
Terraform state
        ↕
Real AWS infrastructure
```

Safe state management requires keeping these three layers understood and intentionally aligned.
