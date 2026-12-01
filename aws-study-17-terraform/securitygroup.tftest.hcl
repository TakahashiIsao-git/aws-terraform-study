# --------------------------------------------------
# Security Group Normal Tests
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

# ALB Security Groupの正常系テスト
run "alb_security_group_allows_http" {
  command = plan

  # インターネットからのHTTP通信を許可していることを確認
  assert {
    condition = (
      one([
        for rule in aws_security_group.alb_sg.ingress :
        rule if rule.from_port == 80
      ]).to_port == 80
    )
    error_message = "The ALB security group should allow HTTP traffic on port 80."
  }

  # HTTP通信の送信元がインターネット全体であることを確認
  assert {
    condition = (
      contains(
        one([
          for rule in aws_security_group.alb_sg.ingress :
          rule if rule.from_port == 80
        ]).cidr_blocks,
        "0.0.0.0/0"
      )
    )
    error_message = "The ALB security group should allow HTTP traffic from the Internet."
  }
}

# EC2 Security Groupの正常系テスト
run "ec2_security_group_allows_ssh_and_alb_http" {
  command = plan

  # SSH接続をTCP 22番で許可していることを確認
  assert {
    condition = (
      one([
        for rule in aws_security_group.ec2_sg.ingress :
        rule if rule.from_port == 22
      ]).to_port == 22
    )
    error_message = "The EC2 security group should allow SSH traffic on port 22."
  }

  # SSH接続元が自分のIPアドレスに限定されていることを確認
  assert {
    condition = (
      contains(
        one([
          for rule in aws_security_group.ec2_sg.ingress :
          rule if rule.from_port == 22
        ]).cidr_blocks,
        var.my_ip
      )
    )
    error_message = "The EC2 security group should allow SSH traffic only from the specified IP address."
  }

  # ALBからのHTTP通信をTCP 80番で許可していることを確認
  assert {
    condition = (
      one([
        for rule in aws_security_group.ec2_sg.ingress :
        rule if rule.from_port == 80
      ]).to_port == 80
    )
    error_message = "The EC2 security group should allow HTTP traffic on port 80."
  }

  # HTTP通信元としてSecurity Groupが1つ指定されていることを確認
  assert {
    condition = (
      length(
        one([
          for rule in aws_security_group.ec2_sg.ingress :
          rule if rule.from_port == 80
        ]).security_groups
      ) == 1
    )
    error_message = "The EC2 security group should allow HTTP traffic from one security group."
  }
}

# RDS Security Groupの正常系テスト
run "rds_security_group_allows_mysql_from_ec2" {
  command = plan

  # MySQL接続をTCP 3306番で許可していることを確認
  assert {
    condition = (
      one([
        for rule in aws_security_group.rds_sg.ingress :
        rule if rule.from_port == 3306
      ]).to_port == 3306
    )
    error_message = "The RDS security group should allow MySQL traffic on port 3306."
  }

  # 接続元としてSecurity Groupが1つ指定されていることを確認
  assert {
    condition = (
      length(
        one([
          for rule in aws_security_group.rds_sg.ingress :
          rule if rule.from_port == 3306
        ]).security_groups
      ) == 1
    )
    error_message = "The RDS security group should allow MySQL traffic from one security group."
  }
}

# 3つのSecurity Group共通のアウトバウンド設定を確認
run "security_groups_allow_all_outbound_traffic" {
  command = plan

  # ALBのアウトバウンド通信を確認
  assert {
    condition = (
      one(aws_security_group.alb_sg.egress).protocol == "-1"
    )
    error_message = "The ALB security group should allow all outbound traffic."
  }

  # EC2のアウトバウンド通信を確認
  assert {
    condition = (
      one(aws_security_group.ec2_sg.egress).protocol == "-1"
    )
    error_message = "The EC2 security group should allow all outbound traffic."
  }

  # RDSのアウトバウンド通信を確認
  assert {
    condition = (
      one(aws_security_group.rds_sg.egress).protocol == "-1"
    )
    error_message = "The RDS security group should allow all outbound traffic."
  }
}