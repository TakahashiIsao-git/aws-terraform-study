# --------------------------------------------------
# WAF Normal Tests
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

# WAF Web ACLの基本設定の正常系テスト
run "waf_web_acl_configuration_is_valid" {
  command = plan

  assert {
    # Web ACLの名前が想定どおりであることを確認
    condition     = aws_wafv2_web_acl.study_web_acl.name == "${var.project_name}-webacl-v2"
    error_message = "The WAF Web ACL name is incorrect."
  }

  assert {
    # ALBに関連付けるため、スコープがREGIONALであることを確認
    condition     = aws_wafv2_web_acl.study_web_acl.scope == "REGIONAL"
    error_message = "The WAF Web ACL scope must be REGIONAL."
  }
}

# デフォルトアクションの設定の正常系テスト
run "waf_default_action_is_valid" {
  command = plan

  assert {
    # デフォルトアクションが1つ設定されていることを確認
    condition     = length(aws_wafv2_web_acl.study_web_acl.default_action) == 1
    error_message = "The WAF Web ACL must have one default action."
  }

  assert {
    # デフォルトアクションがallowであることを確認
    condition     = length(aws_wafv2_web_acl.study_web_acl.default_action[0].allow) == 1
    error_message = "The WAF Web ACL default action must be allow."
  }

  assert {
    # blockがデフォルトアクションとして設定されていないことを確認
    condition     = length(aws_wafv2_web_acl.study_web_acl.default_action[0].block) == 0
    error_message = "The WAF Web ACL default action must not be block."
  }
}

# Web ACL全体のCloudWatchメトリクス設定の正常系テスト
run "waf_visibility_configuration_is_valid" {
  command = plan

  assert {
    # visibility_configが1つ設定されていることを確認
    condition     = length(aws_wafv2_web_acl.study_web_acl.visibility_config) == 1
    error_message = "The WAF Web ACL must have one visibility configuration."
  }

  assert {
    # メトリクス名が想定どおりであることを確認
    condition     = aws_wafv2_web_acl.study_web_acl.visibility_config[0].metric_name == "${var.project_name}-webacl"
    error_message = "The WAF Web ACL metric name is incorrect."
  }

  assert {
    # CloudWatchメトリクスが有効であることを確認
    condition     = aws_wafv2_web_acl.study_web_acl.visibility_config[0].cloudwatch_metrics_enabled == true
    error_message = "CloudWatch metrics must be enabled for the WAF Web ACL."
  }

  assert {
    # サンプルリクエストが有効であることを確認
    condition     = aws_wafv2_web_acl.study_web_acl.visibility_config[0].sampled_requests_enabled == true
    error_message = "Sampled requests must be enabled for the WAF Web ACL."
  }
}

# AWS Managed Rulesの設定の正常系テスト
run "waf_managed_rule_configuration_is_valid" {
  command = plan

  assert {
    # WAFルールが1つ設定されていることを確認
    condition     = length(aws_wafv2_web_acl.study_web_acl.rule) == 1
    error_message = "The WAF Web ACL must have one rule."
  }

  assert {
    # AWS Managed Rulesのルール名を確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).name == "AWSManagedRulesCommonRuleSet"

    error_message = "The WAF managed rule name is incorrect."
  }

  assert {
    # ルールの優先順位が0であることを確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).priority == 0

    error_message = "The WAF managed rule priority must be 0."
  }

  assert {
    # override_actionがnoneであることを確認
    condition = length(one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).override_action[0].none) == 1

    error_message = "The WAF managed rule override action must be none."
  }

  assert {
    # Managed Rule Groupの名前を確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).statement[0].managed_rule_group_statement[0].name == "AWSManagedRulesCommonRuleSet"

    error_message = "The WAF managed rule group name is incorrect."
  }

  assert {
    # Managed Rule Groupの提供元がAWSであることを確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).statement[0].managed_rule_group_statement[0].vendor_name == "AWS"

    error_message = "The WAF managed rule vendor must be AWS."
  }
}


# WAFルール単位のCloudWatchメトリクス設定の正常系テスト
run "waf_rule_visibility_configuration_is_valid" {
  command = plan

  assert {
    # ルール単位のvisibility_configが1つ設定されていることを確認
    condition = length(one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config) == 1

    error_message = "The WAF rule must have one visibility configuration."
  }

  assert {
    # ルール単位のメトリクス名を確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config[0].metric_name == "${var.project_name}-webacl"

    error_message = "The WAF rule metric name is incorrect."
  }

  assert {
    # ルール単位のCloudWatchメトリクスが有効であることを確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config[0].cloudwatch_metrics_enabled == true

    error_message = "CloudWatch metrics must be enabled for the WAF rule."
  }

  assert {
    # ルール単位のサンプルリクエストが有効であることを確認
    condition = one([
      for rule in aws_wafv2_web_acl.study_web_acl.rule :
      rule
      if rule.name == "AWSManagedRulesCommonRuleSet"
    ]).visibility_config[0].sampled_requests_enabled == true

    error_message = "Sampled requests must be enabled for the WAF rule."
  }
}

# WAFとALBの関連付け設定の正常系テスト
run "waf_association_configuration_is_valid" {
  command = plan

  assert {
    # WAF Associationの対象がALBのARNであることを確認
    condition = (
      aws_wafv2_web_acl_association.study_waf_association.resource_arn
      == aws_lb.study_alb.arn
    )

    error_message = "The WAF association must reference the ALB ARN."
  }

  assert {
    # WAF Associationが正しいWeb ACLのARNを参照していることを確認
    condition = (
      aws_wafv2_web_acl_association.study_waf_association.web_acl_arn
      == aws_wafv2_web_acl.study_web_acl.arn
    )

    error_message = "The WAF association must reference the configured WAF Web ACL ARN."
  }
}