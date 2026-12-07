# --------------------------------------------------
# VPC Negative Tests
# --------------------------------------------------

# AWSプロバイダーをモック化し、実際のAWSリソース作成を避ける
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

# 異常系：VPCのCIDRブロックに誤った期待値を設定する
run "vpc_cidr_mismatch_is_detected" {
  command = plan

  assert {
    # 意図的に誤った期待値を指定する
    condition     = aws_vpc.study_vpc.cidr_block == "10.2.0.0/16"
    error_message = "The VPC CIDR block does not match the expected value of 10.2.0.0/16."
  }
}

# 異常系：パブリックサブネット1aのCIDRに誤った期待値を設定する
run "public_subnet_cidr_mismatch_is_detected" {
  command = plan

  assert {
    # 実際の設計値は10.1.1.0/24だが、意図的に異なる値を指定する
    condition     = aws_subnet.public_subnet_1a.cidr_block == "10.9.1.0/24"
    error_message = "The CIDR block of public subnet 1a does not match the expected value of 10.9.1.0/24."
  }
}

# 異常系：プライベートサブネット1aのAZに誤った期待値を設定する
run "private_subnet_az_mismatch_is_detected" {
  command = plan

  assert {
    condition     = aws_subnet.private_subnet_1a.availability_zone == "ap-northeast-1d"
    error_message = "The availability zone of private subnet 1a does not match the expected value of ap-northeast-1d."
  }
}