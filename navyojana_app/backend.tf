# To store the state file into the s3

terraform {
  backend "s3" {
    bucket  = "demobucketforaws-training"
    key     = "navyojana_app.tfstate"
    region  = "eu-north-1"
    profile = "terraform-user"
  }
}
