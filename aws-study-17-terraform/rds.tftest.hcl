# --------------------------------------------------
# RDS Normal Tests
# --------------------------------------------------

# AWSプロバイダーをモック化する
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["ap-northeast-1a", "ap-northeast-1c"]
    }
  }
}

# テスト用の入力変数
variables {
  project_name           = "terraform-test"
  vpc_cidr               = "10.1.0.0/16"
  public_subnet_1a_cidr  = "10.1.1.0/24"
  public_subnet_1c_cidr  = "10.1.2.0/24"
  private_subnet_1a_cidr = "10.1.11.0/24"
  private_subnet_1c_cidr = "10.1.12.0/24"

  my_ip               = "203.0.113.10/32"
  instance_type       = "t2.micro"
  key_name            = "test-key-pair"
  db_name             = "testdb"
  db_username         = "testuser"
  db_password         = "TestOnly-NotARealPassword-123!"
  cpu_alarm_threshold = 80
}

# DB Subnet Groupの正常系テスト
run "db_subnet_group_configuration_is_valid" {
  command = plan

  # DB Subnet Groupで使用するPrivate Subnetが2つ指定されていることを確認
  assert {
    condition = length([
      aws_subnet.private_subnet_1a.id,
      aws_subnet.private_subnet_1c.id
    ]) == 2

    error_message = "The DB subnet group must contain two private subnets."
  }
}

# RDSエンジンの正常系テスト
run "rds_engine_configuration_is_valid" {
  command = plan

  # RDSエンジン名 mysqlを確認
  assert {
    condition     = aws_db_instance.study_rds.engine == "mysql"
    error_message = "The RDS engine must be MySQL."
  }

  # RDSエンジンのバージョン8.0を確認
  assert {
    condition     = aws_db_instance.study_rds.engine_version == "8.0"
    error_message = "The RDS engine version must be 8.0."
  }

  # RDSインスタンスクラスdb.t4g.microを確認
  assert {
    condition     = aws_db_instance.study_rds.instance_class == "db.t4g.micro"
    error_message = "The RDS instance class is incorrect."
  }
}

# RDSのストレージとポートの正常系テスト
run "rds_storage_configuration_is_valid" {
  command = plan

  # RDSストレージタイプgp3を確認
  assert {
    condition     = aws_db_instance.study_rds.storage_type == "gp3"
    error_message = "The RDS storage type must be gp3."
  }

  # RDSの初期ストレージ容量20GiBを確認
  assert {
    condition     = aws_db_instance.study_rds.allocated_storage == 20
    error_message = "The allocated storage must be 20 GiB."
  }

  # RDSストレージ自動拡張時の最大容量100GiBを確認
  assert {
    condition     = aws_db_instance.study_rds.max_allocated_storage == 100
    error_message = "The maximum allocated storage must be 100 GiB."
  }

  # RDSポート3306を確認
  assert {
    condition     = aws_db_instance.study_rds.port == 3306
    error_message = "The RDS port must be 3306."
  }
}

# RDSのネットワークとセキュリティの正常系テスト
run "rds_network_configuration_is_valid" {
  command = plan

  # パブリックアクセスの無効を確認
  assert {
    condition     = aws_db_instance.study_rds.publicly_accessible == false
    error_message = "The RDS instance must not be publicly accessible."
  }

  # RDSサブネットグループ名を確認
  assert {
    condition     = aws_db_instance.study_rds.db_subnet_group_name == "terraform-test-db-subnet-group"
    error_message = "The RDS instance must use the expected DB subnet group."
  }

  # RDSセキュリティグループ数を確認
  assert {
    condition     = length(aws_db_instance.study_rds.vpc_security_group_ids) == 1
    error_message = "The RDS instance must have one VPC security group."
  }
}

# RDSのバックアップとメンテナンスの正常系テスト
run "rds_backup_and_maintenance_configuration_is_valid" {
  command = plan

  # 自動バックアップの保持期間7日間を確認
  assert {
    condition     = aws_db_instance.study_rds.backup_retention_period == 7
    error_message = "The backup retention period must be 7 days."
  }

  # 削除時の最終スナップショットは作成しないを確認
  assert {
    condition     = aws_db_instance.study_rds.skip_final_snapshot == true
    error_message = "The final snapshot must be skipped."
  }

  # マイナーバージョンアップデートの自動適用を確認
  assert {
    condition     = aws_db_instance.study_rds.auto_minor_version_upgrade == true
    error_message = "Automatic minor version upgrades must be enabled."
  }

  # 削除保護の無効を確認
  assert {
    condition     = aws_db_instance.study_rds.deletion_protection == false
    error_message = "Deletion protection must be disabled."
  }
}