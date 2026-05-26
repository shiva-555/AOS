# create db subnet group

resource "aws_db_subnet_group" "rds_subnet_group" {

  name = "${var.project_name}-db-subnet-group"

  subnet_ids = [
    var.private_data_subnet_az1_id,
    var.private_data_subnet_az2_id
  ]

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# create mysql rds instance

resource "aws_db_instance" "mysql_rds" {

  identifier = "${var.project_name}-mysql"

  engine         = "mysql"
  engine_version = "8.0"

  instance_class = "db.t3.micro"

  allocated_storage     = 20
  max_allocated_storage = 100

  storage_type = "gp3"

  db_name = var.db_name

  username = var.db_username
  password = var.db_password

  publicly_accessible = false

  multi_az = false

  storage_encrypted = true

  backup_retention_period = 7

  skip_final_snapshot = true

  deletion_protection = false

  vpc_security_group_ids = [
    var.rds_security_group_id
  ]

  db_subnet_group_name = aws_db_subnet_group.rds_subnet_group.name

  tags = {
    Name = "${var.project_name}-rds"
  }
}
