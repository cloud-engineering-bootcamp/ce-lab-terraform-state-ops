# Lab M4.04 - State Management Operations

## Operations Practiced

### 1. State Inspection

- `terraform state list` - List all resources
- `terraform state show` - View resource details

![State Commands](screenshots/01-terraform-state-commands.png)

### 2. Resource Import

- Imported existing S3 bucket into state
- Verified configuration matches

![Resource Import](screenshots/02-importing-resource.png)

### 3. State Drift Handling

- Detected manual changes outside Terraform

![Drift Detection](screenshots/03-drift-detection.png)

- Used `terraform refresh` and `apply` to reconcile

![Drift Fixed](screenshots/04-drift-fixed.png)

### 4. Resource Movement

- Renamed resource in state without recreation
- Used `terraform state mv`

![Move Resource](screenshots/05-move-resource.png)

### 5. Resource Removal

- Removed resource from state without destroying
- Used `terraform state rm`

![Remove Resource](screenshots/06-remove-resource.png)

## 6. Replace Resource 

- Replace resource by destroying the old one and create a new one. 
- used `terraform replace`

![Replace Resource](screenshots/07-replace-resource.png)

## Key Learnings

- State is source of truth for Terraform
- Manual changes cause drift
- Import brings existing resources under management
- State operations require care and backups

## Safety Tips

- Always backup state before manual operations
- Use remote state with versioning
- Test state operations in non-production first
- Never manually edit state files
