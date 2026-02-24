# Imported bucket
resource "aws_s3_bucket" "imported" {
  bucket = "state-ops-unmanaged-maryamahmadi"

  tags = {
    Name      = "Imported Bucket"
    ManagedBy = "Terraform"
 }
}
