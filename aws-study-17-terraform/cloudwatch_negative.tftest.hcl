# --------------------------------------------------
# CloudWatch Negative Tests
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

# CloudWatch Alarmの基本設定の異常系テスト
run "cloudwatch_alarm_configuration_mismatch_is_detected" {
  command = plan

  assert {
    # 意図的に誤ったアラーム名と比較する
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.alarm_name
      == "wrong-cpu-alarm"
    )
    error_message = "The CloudWatch alarm must not use an incorrect alarm name."
  }

  assert {
    # 意図的に誤った説明文と比較する
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.alarm_description
      == "Incorrect alarm description."
    )
    error_message = "The CloudWatch alarm must not use an incorrect description."
  }
}

# CloudWatch Alarmのメトリクス設定の異常系テスト
run "cloudwatch_metric_configuration_mismatch_is_detected" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.namespace == "AWS/RDS"
    )
    error_message = "The CloudWatch alarm must not use an incorrect namespace."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.metric_name == "NetworkIn"
    )
    error_message = "The CloudWatch alarm must not use an incorrect metric name."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.statistic == "Maximum"
    )
    error_message = "The CloudWatch alarm must not use an incorrect statistic."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.period == 60
    )
    error_message = "The CloudWatch alarm must not use an incorrect period."
  }
}

# CloudWatch Alarmのしきい値と評価設定の異常系テスト
run "cloudwatch_alarm_evaluation_configuration_mismatch_is_detected" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.comparison_operator
      == "LessThanThreshold"
    )
    error_message = "The CloudWatch alarm must not use an incorrect comparison operator."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.threshold == 90
    )
    error_message = "The CloudWatch alarm must not use an incorrect threshold."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.evaluation_periods == 5
    )
    error_message = "The CloudWatch alarm must not use an incorrect evaluation periods value."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.datapoints_to_alarm == 3
    )
    error_message = "The CloudWatch alarm must not use an incorrect datapoints to alarm value."
  }
}

# CloudWatch Alarmの動作設定の異常系テスト
run "cloudwatch_alarm_behavior_mismatch_is_detected" {
  command = plan

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.treat_missing_data
      == "breaching"
    )
    error_message = "The CloudWatch alarm must not use an incorrect missing data treatment."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.actions_enabled == true
    )
    error_message = "The CloudWatch alarm actions must not be enabled."
  }
}

# CloudWatch AlarmとEC2インスタンスの関連付けの異常系テスト
run "cloudwatch_alarm_instance_dimension_mismatch_is_detected" {
  command = plan

  assert {
    # 意図的に誤ったEC2インスタンスIDと比較する
    condition = (
      aws_cloudwatch_metric_alarm.ec2_cpu_high.dimensions["InstanceId"]
      == "i-0000000000000000"
    )
    error_message = "The CloudWatch alarm must not reference an incorrect EC2 instance ID."
  }
}