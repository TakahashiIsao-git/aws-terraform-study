# --------------------------------------------------
# CloudWatch Normal Tests
# --------------------------------------------------

# AWSプロバイダーをモック化する
mock_provider "aws" {

  # EC2インスタンスIDをplan時点で確定させるテスト用モック
  mock_resource "aws_instance" {
    defaults = {
      id = "i-0123456789abcdef0"
    }
    override_during = plan
  }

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

# CloudWatch Alarmの基本設定を確認する正常系テスト
run "cloudwatch_alarm_configuration_is_valid" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.alarm_name
      == "${var.project_name}-cpu-high"
    )
    error_message = "The CloudWatch alarm name must match the project naming convention."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.alarm_description
      == "Alarm when EC2 CPU utilization exceeds the threshold."
    )
    error_message = "The CloudWatch alarm description must be configured correctly."
  }
}

# CloudWatch Alarmのメトリクス設定を確認する正常系テスト
run "cloudwatch_metric_configuration_is_valid" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.namespace == "AWS/EC2"
    )
    error_message = "The CloudWatch alarm namespace must be AWS/EC2."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.metric_name == "CPUUtilization"
    )
    error_message = "The CloudWatch alarm metric name must be CPUUtilization."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.statistic == "Average"
    )
    error_message = "The CloudWatch alarm statistic must be Average."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.period == 300
    )
    error_message = "The CloudWatch alarm period must be 300 seconds."
  }
}

# CloudWatch Alarmのしきい値と評価設定を確認する正常系テスト
run "cloudwatch_alarm_evaluation_configuration_is_valid" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.comparison_operator
      == "GreaterThanThreshold"
    )
    error_message = "The CloudWatch alarm comparison operator must be GreaterThanThreshold."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.threshold
      == var.cpu_alarm_threshold
    )
    error_message = "The CloudWatch alarm threshold must match the configured variable."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.evaluation_periods == 3
    )
    error_message = "The CloudWatch alarm evaluation periods must be 3."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.datapoints_to_alarm == 2
    )
    error_message = "The CloudWatch alarm datapoints to alarm must be 2."
  }
}

# CloudWatch Alarmの動作設定を確認する正常系テスト
run "cloudwatch_alarm_behavior_is_valid" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.treat_missing_data == "missing"
    )
    error_message = "The CloudWatch alarm must treat missing data as missing."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.actions_enabled == false
    )
    error_message = "The CloudWatch alarm actions must be disabled."
  }
}

# CloudWatch AlarmとEC2インスタンスの関連付けを確認する正常系テスト
run "cloudwatch_alarm_instance_dimension_is_valid" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.dimensions["InstanceId"]
      == aws_instance.study_ec2.id
    )
    error_message = "The CloudWatch alarm must reference the configured EC2 instance ID."
  }
}