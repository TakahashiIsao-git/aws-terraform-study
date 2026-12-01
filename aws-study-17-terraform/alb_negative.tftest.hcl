# --------------------------------------------------
# ALB Negative Tests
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

# 異常系：ALBが内部向けであるという誤った期待値を検証
run "alb_internal_mismatch_is_detected" {
  command = plan

  assert {
    condition     = aws_lb.study_alb.internal == true
    error_message = "The ALB internal setting does not match the expected value."
  }
}

# 異常系：ALBのタイプがnetworkであるという誤った期待値を検証
run "alb_type_mismatch_is_detected" {
  command = plan

  assert {
    condition     = aws_lb.study_alb.load_balancer_type == "network"
    error_message = "The ALB type does not match the expected value of network."
  }
}

# ALBに設定するサブネット数が期待値と異なることを確認する
run "alb_subnet_count_mismatch_is_detected" {
  command = plan

  assert {
    condition     = length(local.alb_subnet_ids) == 1
    error_message = "The ALB must be configured with two subnets."
  }
}

# 異常系：ターゲットグループがHTTPSの443番ポートを使用するという誤った期待値を検証
run "alb_target_group_mismatch_is_detected" {
  command = plan

  assert {
    condition = (
      aws_lb_target_group.study_tg.protocol == "HTTPS" &&
      aws_lb_target_group.study_tg.port == 443
    )
    error_message = "The target group protocol or port does not match the expected HTTPS configuration."
  }
}

# 異常系：ヘルスチェックのパスが/healthであるという誤った期待値を検証
run "alb_health_check_mismatch_is_detected" {
  command = plan

  assert {
    condition     = aws_lb_target_group.study_tg.health_check[0].path == "/health"
    error_message = "The ALB health check path does not match the expected value of /health."
  }
}

# 異常系：リスナーがHTTPSの443番ポートを使用するという誤った期待値を検証
run "alb_listener_mismatch_is_detected" {
  command = plan

  assert {
    condition = (
      aws_lb_listener.http.protocol == "HTTPS" &&
      aws_lb_listener.http.port == 443
    )
    error_message = "The ALB listener protocol or port does not match the expected HTTPS configuration."
  }
}