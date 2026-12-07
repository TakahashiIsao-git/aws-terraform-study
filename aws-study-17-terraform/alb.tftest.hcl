# --------------------------------------------------
# ALB Normal Tests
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

# 正常系：ALBがインターネット向けに設定されていることを確認
run "alb_is_internet_facing" {
  command = plan

  assert {
    condition     = aws_lb.study_alb.internal == false
    error_message = "The ALB should be internet-facing."
  }
}

# 正常系：ALBがApplication Load Balancerとして設定されていることを確認
run "alb_type_is_valid" {
  command = plan

  assert {
    condition     = aws_lb.study_alb.load_balancer_type == "application"
    error_message = "The ALB type should be application."
  }
}

# 正常系：ALBに2つのサブネットが設定されていることを確認
run "alb_has_two_subnets" {
  command = plan

  assert {
    condition     = length(local.alb_subnet_ids) == 2
    error_message = "The ALB should use two subnets."
  }
}

# 正常系：ターゲットグループがHTTPの80番ポートを使用することを確認
run "alb_target_group_is_valid" {
  command = plan

  assert {
    condition = (
      aws_lb_target_group.study_tg.protocol == "HTTP" &&
      aws_lb_target_group.study_tg.port == 80
    )

    error_message = "The target group should use HTTP on port 80."

  }
}

# 正常系：ヘルスチェックのパスがルートであることを確認
run "alb_health_check_is_valid" {
  command = plan

  assert {
    condition = (
      aws_lb_target_group.study_tg.health_check[0].protocol == "HTTP" &&
      aws_lb_target_group.study_tg.health_check[0].path == "/"
    )

    error_message = "The target group health check should use HTTP on path /."

  }
}

# 正常系：ALBリスナーがHTTPの80番ポートを使用することを確認
run "alb_listener_is_valid" {
  command = plan

  assert {
    condition = (
      aws_lb_listener.http.protocol == "HTTP" &&
      aws_lb_listener.http.port == 80
    )

    error_message = "The ALB listener should use HTTP on port 80."

  }
}