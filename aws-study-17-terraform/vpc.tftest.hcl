# --------------------------------------------------
# VPC Normal Tests
# --------------------------------------------------

# AWSプロバイダーをモック化し、実際のAWSリソース作成を避ける
mock_provider "aws" {
  # テスト用のAZを指定する
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["ap-northeast-1a", "ap-northeast-1c"]
    }
  }
}

# テストで使用する入力変数
# ここで指定した値は、テスト実行時だけ使用する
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

# VPCの設計値を検証する
run "vpc_configuration_is_valid" {
  command = plan

  assert {
    condition     = aws_vpc.study_vpc.cidr_block == "10.1.0.0/16"
    error_message = "The VPC CIDR block does not match the expected value."
  }

  assert {
    condition     = aws_vpc.study_vpc.enable_dns_support == true
    error_message = "VPC DNS support must be enabled."
  }

  assert {
    condition     = aws_vpc.study_vpc.enable_dns_hostnames == true
    error_message = "VPC DNS hostnames must be enabled."
  }
}

# サブネットのCIDRブロックを検証する
run "subnet_cidr_is_valid" {
  command = plan

  assert {
    condition     = aws_subnet.public_subnet_1a.cidr_block == "10.1.1.0/24"
    error_message = "The CIDR block of public subnet 1a does not match the expected value."
  }

  assert {
    condition     = aws_subnet.public_subnet_1c.cidr_block == "10.1.2.0/24"
    error_message = "The CIDR block of public subnet 1c does not match the expected value."
  }

  assert {
    condition     = aws_subnet.private_subnet_1a.cidr_block == "10.1.11.0/24"
    error_message = "The CIDR block of private subnet 1a does not match the expected value."
  }

  assert {
    condition     = aws_subnet.private_subnet_1c.cidr_block == "10.1.12.0/24"
    error_message = "The CIDR block of private subnet 1c does not match the expected value."
  }
}

# サブネットのAZを検証する
run "subnet_availability_zone_is_valid" {
  command = plan

  assert {
    condition     = aws_subnet.public_subnet_1a.availability_zone == "ap-northeast-1a"
    error_message = "The availability zone of public subnet 1a does not match the expected value."
  }

  assert {
    condition     = aws_subnet.public_subnet_1c.availability_zone == "ap-northeast-1c"
    error_message = "The availability zone of public subnet 1c does not match the expected value."
  }

  assert {
    condition     = aws_subnet.private_subnet_1a.availability_zone == "ap-northeast-1a"
    error_message = "The availability zone of private subnet 1a does not match the expected value"
  }

  assert {
    condition     = aws_subnet.private_subnet_1c.availability_zone == "ap-northeast-1c"
    error_message = "The availability zone of private subnet 1c does not match the expected value"
  }
}