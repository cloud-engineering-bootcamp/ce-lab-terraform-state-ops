

# Lab M4.04 - State Management Operations

**Course:** Cloud Engineering Bootcamp - Week 4  
**Module:** Infrastructure as Code with Terraform  
**Lab Type:** Individual  
**Estimated Time:** 60-75 minutes


## 📋 Overview
This lab demonstrates Terraform state management, including inspection, resource import, handling drift, moving resources, and safe removal. Proper state management is crucial for reliable Infrastructure as Code (IaC) workflows.

## 🎯 Learning Objectives

- Use terraform state commands effectively
- Handle state drift and reconciliation
- Import existing AWS resources into state
- Troubleshoot common state issues

## Prerequisites
- Completed Lab M4.03 (Remote State)
- Basic understanding of Terraform state concepts
- Existing AWS resources for import

---

## Operations Practiced

### 1. State Inspection
- `terraform state list` — List all resources in state.
- `terraform state show <resource>` — View details of a specific resource.
- `terraform show -json | jq '.'` — Export state as JSON.

### 2. Resource Import
- Imported an existing S3 bucket (`state-ops-unmanaged-maryamahmadi`) into Terraform state.
- Verified imported resource and tags with `terraform plan`.

### 3. State Drift Handling
- Detected manual changes on resources outside Terraform:
  ```bash
  aws s3api put-bucket-tagging --bucket state-ops-example1-maryamahmadi --tagging 'TagSet=[{Key=Name,Value=Modified Outside},{Key=Manual,Value=Change}]'

---

## Used Terraform to reconcile drift:
terraform refresh
terraform plan
terraform apply -auto-approve


### 4. Resource Movement

Renamed a resource in state without recreating it:
terraform state mv <src> <dst>



### 5. Resource Removal

Removed a resource from state without destroying it:

terraform state rm <resource>


## Key Learnings

Terraform state is the source of truth for managed infrastructure.

Manual changes outside Terraform cause drift.

terraform import brings existing resources under Terraform management.

State operations require care, backups, and planning.



## Safety Tips

Always backup state before manual operations:

terraform state pull > backup.json

Use remote state with versioning for collaboration.

Test state operations in non-production environments first.

Never manually edit .tfstate files.

##  Screenshots
All relevant screenshots are included in the `screenshots/` folder:

- aws-s3-buckets.png
- Terraform Plan or apply.png
- Terraform State List.png


![Terraform State List](screenshots/state-list.png)
![AWS S3 Buckets](screenshots/aws-s3-buckets.png)


## Useful Commands:

Inspection
terraform state list                    # List all resources
terraform state show <resource>         # Show resource details
terraform show                          # Show entire state
terraform show -json | jq               # State as JSON
Modification
terraform state mv <src> <dst>          # Rename resource
terraform state rm <resource>           # Remove resource from state
terraform state pull > backup.json      # Backup state
Import & Replace
terraform import <resource> <id>        # Import existing resource
terraform apply -replace="<resource>"   # Force recreate resource
Troubleshooting
terraform refresh                       # Sync state with reality
terraform force-unlock <lock_id>        # Unlock state if locked


## Common Issues & Solutions

Issue 1: Resource Not Found After Import

Problem: Imported resource exists, but terraform plan wants to create it.

Solution:

Verify resource address matches exactly:

terraform state list

Ensure configuration matches the imported resource name.



Issue 2: State Drift After Manual Changes

Problem: Resource state differs from configuration.

Solution:

Option 1: Update main.tf to match reality.

Option 2: Apply configuration to fix drift:

terraform apply
Issue 3: Cannot Remove Resource

Error: Resource has dependencies.

Solution:

terraform state rm <dependent_resource>
terraform state rm <main_resource>



## 📁 Repository Structure


ce-lab-terraform-state-ops/
├── README.md
├── main.tf                   
├── import.tf                 
├── backend.tf                
├── config/
│   └── s3-bucket-config.txt  
└── screenshots/              

**Cloud Engineering Bootcamp** | Week 4 - Infrastructure as Code



