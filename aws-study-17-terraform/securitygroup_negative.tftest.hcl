# --------------------------------------------------
# Security Group Negative Tests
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

# ALB Security Groupの異常系テスト
run "alb_security_group_http_port_mismatch_is_detected" {
  command = plan

  # 実際のHTTPポート80と異なる443番を指定して不一致を検出
  assert {
    condition = (
      one([
        for rule in aws_security_group.alb_sg.ingress :
        rule if rule.from_port == 80
      ]).to_port == 443
    )
    error_message = "The ALB security group should not use port 443 for HTTP traffic."
  }
}

run "alb_security_group_cidr_mismatch_is_detected" {
  command = plan

  # 実際の送信元CIDRと異なる値を指定して不一致を検出
  assert {
    condition = (
      contains(
        one([
          for rule in aws_security_group.alb_sg.ingress :
          rule if rule.from_port == 80
        ]).cidr_blocks,
        "10.0.0.0/16"
      )
    )
    error_message = "The ALB security group should not use the incorrect CIDR block."
  }
}

# EC2 Security Groupの異常系テスト
run "ec2_security_group_ssh_port_mismatch_is_detected" {
  command = plan

  # 実際のSSHポート22と異なる3389番を指定して不一致を検出
  assert {
    condition = (
      one([
        for rule in aws_security_group.ec2_sg.ingress :
        rule if rule.from_port == 22
      ]).to_port == 3389
    )
    error_message = "The EC2 security group should not use port 3389 for SSH traffic."
  }
}

run "ec2_security_group_ssh_cidr_mismatch_is_detected" {
  command = plan

  # 実際のSSH接続元と異なるCIDRを指定して不一致を検出
  assert {
    condition = (
      contains(
        one([
          for rule in aws_security_group.ec2_sg.ingress :
          rule if rule.from_port == 22
        ]).cidr_blocks,
        "0.0.0.0/0"
      )
    )
    error_message = "The EC2 security group should not allow SSH traffic from the Internet."
  }
}

run "ec2_security_group_http_port_mismatch_is_detected" {
  command = plan

  # 実際のHTTPポート80と異なる8080番を指定して不一致を検出
  assert {
    condition = (
      one([
        for rule in aws_security_group.ec2_sg.ingress :
        rule if rule.from_port == 80
      ]).to_port == 8080
    )
    error_message = "The EC2 security group should not use port 8080 for HTTP traffic."
  }
}

# RDS Security Groupの異常系テスト
run "rds_security_group_mysql_port_mismatch_is_detected" {
  command = plan

  # 実際のMySQLポート3306と異なる5432番を指定して不一致を検出
  assert {
    condition = (
      one([
        for rule in aws_security_group.rds_sg.ingress :
        rule if rule.from_port == 3306
      ]).to_port == 5432
    )
    error_message = "The RDS security group should not use port 5432 for MySQL traffic."
  }
}