# aws/rds-guardrails

RDS encryption and hardening (backlog E2 / build.mdc §3.1): storage encryption at rest,
private networking, deletion protection, and automated backups.

## Compliance
- SOC 2 — CC6.7; ISO 27001 — A.12; NIST 800-53 — SC-28; HIPAA — 164.312(a)(2)(iv)

## Inputs
- `org`, `env`, `engine`, `engine_version`, `instance_class`, `allocated_storage`, `db_name`, `username`, `password`, `db_subnet_group_name`, `vpc_security_group_ids`
- optional: `kms_key_id`, `multi_az`, `backup_retention_period`, `publicly_accessible`, `deletion_protection`, `skip_final_snapshot`, `mandatory_tags`
