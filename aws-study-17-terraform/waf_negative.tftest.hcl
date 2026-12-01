# --------------------------------------------------
# WAF Negative Tests
# --------------------------------------------------

# AWSプロバイダーをモック化する
mock_provider "aws" {

  # ALBのARNをplan時点で確定させる
  mock_resource "aws_lb" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:ap-northeast-1:123456789012:loadbalancer/app/mock-alb/1234567890abcdef"
    }

    override_during = plan
  }

  # WAF Web ACLのARNをplan時点で確定させる
  mock_resource "aws_wafv2_web_acl" {
    defaults = {
      arn = "arn:aws:wafv2:ap-northeast-1:123456789012:regional/webacl/mock-web-acl/12345678-1234-1234-1234-123456789012"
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

# WAF Web ACLの基本設定の不一致を検出する異常系テスト
run "waf_web_acl_name_mismatch_is_detected" {
  command = plan

  assert {
    # 実際のWeb ACL名に対して誤った期待値を指定
    condition     = aws_wafv2_web_acl.study_web_acl.name == "wrong-webacl"
    error_message = "The WAF Web ACL name unexpectedly matches the incorrect expected value."
  }
}

# WAF Web ACLのスコープの不一致を検出する異常系テスト
run "waf_web_acl_scope_mismatch_is_detected" {
  command = plan

  assert {
    # 実際のREGIONALに対して誤ったCLOUDFRONTを期待
    condition     = aws_wafv2_web_acl.study_web_acl.scope == "CLOUDFRONT"
    error_message = "The WAF Web ACL scope unexpectedly matches the incorrect expected value."
  }
}

# デフォルトアクションの不一致を検出する異常系テスト
run "waf_default_action_mismatch_is_detected" {
  command = plan

  assert {
    # 実際のallowに対してblockが設定されていることを誤って期待
    condition     = length(aws_wafv2_web_acl.study_web_acl.default_action[0].block) == 1
    error_message = "The WAF Web ACL default action unexpectedly matches the incorrect expected action."
  }
}

# Web ACL全体のCloudWatchメトリクス設定の不一致を検出する異常系テスト
run "waf_visibility_configuration_mismatch_is_detected" {
  command = plan

  assert {
    # 実際のメトリクス名に対して誤った名前を指定
    condition     = aws_wafv2_web_acl.study_web_acl.visibility_config[0].metric_name == "wrong-metric"
    error_message = "The WAF Web ACL metric name unexpectedly matches the incorrect expected value."
  }

  assert {
    # 実際のtrueに対してfalseを誤って期待
    condition     = aws_wafv2_web_acl.study_web_acl.visibility_config[0].cloudwatch_metrics_enabled == false
    error_message = "CloudWatch metrics unexpectedly match the incorrect disabled setting."
  }

  assert {
    # 実際のtrueに対してfalseを誤って期待
    condition     = aws_wafv2_web_acl.study_web_acl.visibility_config[0].sampled_requests_enabled == false
    error_message = "Sampled requests unexpectedly match the incorrect disabled setting."
  }
}

# AWS Managed Rulesの設定の不一致を検出する異常系テスト
run "waf_managed_rule_configuration_mismatch_is_detected" {
  command = plan

  assert {
    # 実際のルール名に対して誤った名前を指定
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).name == "WrongRuleSet"

    error_message = "The WAF managed rule name unexpectedly matches the incorrect expected value."
  }

  assert {
    # 実際の優先順位0に対して1を誤って期待
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).priority == 1

    error_message = "The WAF managed rule priority unexpectedly matches the incorrect expected value."
  }

  assert {
    # 実際のnoneに対してblockを誤って期待
    condition = length(one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).override_action[0].count) == 1

    error_message = "The WAF managed rule override action unexpectedly matches the incorrect expected action."
  }

  assert {
    # 実際のManaged Rule Group名に対して誤った名前を指定
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).statement[0].managed_rule_group_statement[0].name == "WrongRuleGroup"

    error_message = "The WAF managed rule group name unexpectedly matches the incorrect expected value."
  }

  assert {
    # 実際のAWSに対して誤ったベンダー名を指定
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).statement[0].managed_rule_group_statement[0].vendor_name == "Example"

    error_message = "The WAF managed rule vendor unexpectedly matches the incorrect expected value."
  }
}

# WAFルール単位のCloudWatchメトリクス設定の不一致を検出する異常系テスト
run "waf_rule_visibility_configuration_mismatch_is_detected" {
  command = plan

  assert {
    # 実際のメトリクス名に対して誤った名前を指定
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config[0].metric_name == "wrong-rule-metric"

    error_message = "The WAF rule metric name unexpectedly matches the incorrect expected value."
  }

  assert {
    # 実際のtrueに対してfalseを誤って期待
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config[0].cloudwatch_metrics_enabled == false

    error_message = "CloudWatch metrics unexpectedly match the incorrect disabled setting for the WAF rule."
  }

  assert {
    # 実際のtrueに対してfalseを誤って期待
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config[0].sampled_requests_enabled == false

    error_message = "Sampled requests unexpectedly match the incorrect disabled setting for the WAF rule."
  }
}

# WAFとALBの関連付け設定の異常系テスト
run "waf_association_configuration_mismatch_is_detected" {
  command = plan

  assert {
    # 誤ったALBのARNと一致しないことを確認
    condition = (
      aws_wafv2_web_acl_association.study_waf_association.resource_arn
      == "arn:aws:elasticloadbalancing:ap-northeast-1:123456789012:loadbalancer/app/wrong-alb/0000000000000000"
    )

    error_message = "The WAF association unexpectedly references the incorrect ALB ARN."
  }

  assert {
    # 誤ったWeb ACLのARNと一致しないことを確認
    condition = (
      aws_wafv2_web_acl_association.study_waf_association.web_acl_arn
      == "arn:aws:wafv2:ap-northeast-1:123456789012:regional/webacl/wrong-web-acl/00000000-0000-0000-0000-000000000000"
    )

    error_message = "The WAF association unexpectedly references the incorrect Web ACL ARN."
  }
}