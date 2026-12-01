# --------------------------------------------------
# Outputs Normal Tests
# --------------------------------------------------

# AWSプロバイダーをモック化する
mock_provider "aws" {

  # VPC IDをplan時点で確定させる
  mock_resource "aws_vpc" {
    defaults = {
      id = "vpc-0123456789abcdef0"
    }
    override_during = plan
  }

  # ALBのDNS名とARNをplan時点で確定させる
  mock_resource "aws_lb" {
    defaults = {
      dns_name = "mock-alb-123456.ap-northeast-1.elb.amazonaws.com"

      arn = "arn:aws:elasticloadbalancing:ap-northeast-1:123456789012:loadbalancer/app/mock-alb/1234567890abcdef"
    }
    override_during = plan
  }

  # EC2インスタンスIDをplan時点で確定させる
  mock_resource "aws_instance" {
    defaults = {
      id = "i-0123456789abcdef0"
    }
    override_during = plan
  }

  # RDSエンドポイントをplan時点で確定させる
  mock_resource "aws_db_instance" {
    defaults = {
      address = "terraform-test-rds.mock.ap-northeast-1.rds.amazonaws.com"
    }
    override_during = plan
  }

  # WAF Web ACL ARNをplan時点で確定させる
  mock_resource "aws_wafv2_web_acl" {
    defaults = {
      arn = "arn:aws:wafv2:ap-northeast-1:123456789012:regional/webacl/mock-web-acl/12345678-1234-1234-1234-123456789012"
    }
    override_during = plan
  }

  # Availability Zoneをテスト用に設定する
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

# VPC IDのOutputを確認する正常系テスト
run "vpc_id_output_is_valid" {
  command = plan

  assert {
    condition = (
      output.vpc_id == "vpc-0123456789abcdef0"
    )
    error_message = "The VPC ID output must match the configured VPC ID."
  }
}

# ALB DNS名のOutputを確認する正常系テスト
run "alb_dns_name_output_is_valid" {
  command = plan

  assert {
    condition = (
      output.alb_dns_name
      == "mock-alb-123456.ap-northeast-1.elb.amazonaws.com"
    )
    error_message = "The ALB DNS name output must match the configured ALB DNS name."
  }
}

# EC2インスタンスIDのOutputを確認する正常系テスト
run "ec2_instance_id_output_is_valid" {
  command = plan

  assert {
    condition = (
      output.ec2_instance_id == "i-0123456789abcdef0"
    )
    error_message = "The EC2 instance ID output must match the configured EC2 instance ID."
  }
}

# RDSエンドポイントのOutputを確認する正常系テスト
run "rds_endpoint_output_is_valid" {
  command = plan

  assert {
    condition = (
      output.rds_endpoint
      == "terraform-test-rds.mock.ap-northeast-1.rds.amazonaws.com"
    )
    error_message = "The RDS endpoint output must match the configured RDS endpoint."
  }
}

# CloudWatch Alarm名のOutputを確認する正常系テスト
run "cloudwatch_alarm_name_output_is_valid" {
  command = plan

  assert {
    condition = (
      output.cloudwatch_alarm_name == "${var.project_name}-cpu-high"
    )
    error_message = "The CloudWatch alarm name output must match the configured alarm name."
  }
}

# WAF Web ACL ARNのOutputを確認する正常系テスト
run "waf_web_acl_arn_output_is_valid" {
  command = plan

  assert {
    condition = (
      output.waf_web_acl_arn
      == "arn:aws:wafv2:ap-northeast-1:123456789012:regional/webacl/mock-web-acl/12345678-1234-1234-1234-123456789012"
    )
    error_message = "The WAF Web ACL ARN output must match the configured Web ACL ARN."
  }
}