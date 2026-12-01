# --------------------------------------------------
# RDS Negative Tests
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

# DB Subnet Groupの異常系テスト
run "db_subnet_group_subnet_count_mismatch_is_detected" {
  command = plan

  # DB Subnet Groupで使用するPrivate Subnetが2つ指定されている状態に対し、
  # 誤った期待値1つと比較して不一致を確認
  assert {
    condition = length([
      aws_subnet.private_subnet_1a.id,
      aws_subnet.private_subnet_1c.id
    ]) == 1

    error_message = "The test should detect an incorrect DB subnet count."
  }
}

# DBエンジンの異常系テスト
run "rds_engine_mismatch_is_detected" {
  command = plan
  # 実際のエンジン名mysqlに対し、誤った期待値postgresと比較
  assert {
    condition     = aws_db_instance.study_rds.engine == "postgres"
    error_message = "The test should detect an incorrect RDS engine."
  }
}

run "rds_engine_version_mismatch_is_detected" {
  command = plan
  # 実際のバージョン8.0に対し、誤った期待値5.7と比較
  assert {
    condition     = aws_db_instance.study_rds.engine_version == "5.7"
    error_message = "The test should detect an incorrect RDS engine version."
  }
}

run "rds_instance_class_mismatch_is_detected" {
  command = plan
  # 実際のインスタンスクラスdb.t4g.microに対し、誤った期待値db.t3.microと比較
  assert {
    condition     = aws_db_instance.study_rds.instance_class == "db.t3.micro"
    error_message = "The test should detect an incorrect RDS instance class."
  }
}

# RDSのストレージとポートの異常系テスト
run "rds_storage_type_mismatch_is_detected" {
  command = plan
  # 実際のストレージタイプgp3に対し、誤った期待値gp2と比較
  assert {
    condition     = aws_db_instance.study_rds.storage_type == "gp2"
    error_message = "The test should detect an incorrect RDS storage type."
  }
}

run "rds_storage_size_mismatch_is_detected" {
  command = plan
  # 実際の初期ストレージ容量20GiBに対し、誤った期待値30GiBと比較
  assert {
    condition     = aws_db_instance.study_rds.allocated_storage == 30
    error_message = "The test should detect an incorrect allocated storage size."
  }
}

run "rds_port_mismatch_is_detected" {
  command = plan
  # 実際のポート3306に対し、誤った期待値5432と比較
  assert {
    condition     = aws_db_instance.study_rds.port == 5432
    error_message = "The test should detect an incorrect RDS port."
  }
}

# RDSのネットワークの異常系テスト
run "rds_public_access_mismatch_is_detected" {
  command = plan
  # 実際のパブリックアクセス無効に対し、誤った期待値trueと比較
  assert {
    condition     = aws_db_instance.study_rds.publicly_accessible == true
    error_message = "The test should detect an incorrect public accessibility setting."
  }
}

# RDSのバックアップとメンテナンスの異常系テスト
run "rds_backup_retention_mismatch_is_detected" {
  command = plan
  # 実際のバックアップ保持期間7日に対し、誤った期待値1日と比較
  assert {
    condition     = aws_db_instance.study_rds.backup_retention_period == 1
    error_message = "The test should detect an incorrect backup retention period."
  }
}

run "rds_final_snapshot_mismatch_is_detected" {
  command = plan
  # 実際の最終スナップショットをスキップする設定に対し、誤った期待値falseと比較
  assert {
    condition     = aws_db_instance.study_rds.skip_final_snapshot == false
    error_message = "The test should detect an incorrect final snapshot setting."
  }
}

run "rds_deletion_protection_mismatch_is_detected" {
  command = plan
  # 実際の削除保護無効に対し、誤った期待値trueと比較
  assert {
    condition     = aws_db_instance.study_rds.deletion_protection == true
    error_message = "The test should detect an incorrect deletion protection setting."
  }
}