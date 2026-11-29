variable "expected_account_id" {
  type        = string
  default     = null
  description = "Optional expected AWS account ID; the module refuses to apply against any other account (self-guarding, I1)."
}

variable "org" {
  type        = string
  description = "Organization short name (naming prefix, build.mdc §8)."
}

variable "env" {
  type        = string
  description = "Environment name (dev|staging|prod)."
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod (build.mdc §8)."
  }
}

variable "engine" {
  type        = string
  description = "RDS engine (for example postgres or mysql)."
  validation {
    condition     = contains(["aurora", "aurora-mysql", "aurora-postgresql", "mariadb", "mssql-ee", "mssql-se", "mssql-ex", "mssql-web", "mysql", "oracle-ee", "oracle-se2", "oracle-se", "oracle-se1", "postgres"], var.engine)
    error_message = "engine is not an AWS RDS engine."
  }
}

variable "engine_version" {
  type        = string
  description = "RDS engine version."
}

variable "instance_class" {
  type        = string
  description = "RDS instance class."
}

variable "allocated_storage" {
  type        = number
  description = "Allocated GP2 storage in gibibytes."
  validation {
    condition     = var.allocated_storage >= 5 && var.allocated_storage <= 16384
    error_message = "allocated_storage must be between 5 and 16384 GiB."
  }
}

variable "db_name" {
  type        = string
  description = "Database name."
}

variable "username" {
  type        = string
  description = "Master username."
}

variable "password" {
  type        = string
  sensitive   = true
  description = "Master password (supplied from secrets; never committed)."
  validation {
    condition     = length(var.password) >= 8 && length(var.password) <= 41
    error_message = "password length must satisfy RDS constraints (8-41 characters)."
  }
}

variable "db_subnet_group_name" {
  type        = string
  description = "DB subnet group for the instance."
}

variable "vpc_security_group_ids" {
  type        = list(string)
  description = "VPC security groups for the instance."
}

variable "kms_key_id" {
  type        = string
  default     = null
  description = "Optional customer-managed KMS key for storage encryption; the AWS managed key is used when null."
}

variable "multi_az" {
  type        = bool
  default     = true
  description = "Deploy in multiple availability zones."
}

variable "backup_retention_period" {
  type        = number
  default     = 7
  description = "Automated backup retention window in days."
  validation {
    condition     = var.backup_retention_period >= 0 && var.backup_retention_period <= 35
    error_message = "backup_retention_period must be between 0 and 35 days."
  }
}

variable "publicly_accessible" {
  type        = bool
  default     = false
  description = "Keep false to deny public access."
  validation {
    condition     = var.publicly_accessible == false
    error_message = "publicly_accessible must be false (CC6.7)."
  }
}

variable "deletion_protection" {
  type        = bool
  default     = true
  description = "Prevent accidental deletion."
}

variable "skip_final_snapshot" {
  type        = bool
  default     = false
  description = "Keep false so deletion creates a final snapshot."
}

variable "mandatory_tags" {
  type        = map(string)
  default     = {}
  description = "Mandatory tags merged onto the RDS instance."
}
