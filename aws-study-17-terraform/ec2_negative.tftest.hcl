# --------------------------------------------------
# EC2 Negative Tests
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

# 異常系：実際のインスタンスタイプの設計値はt2.microだが、意図的に異なる値を指定する
run "ec2_instance_type_mismatch_is_detected" {
  command = plan

  assert {
    condition     = aws_instance.study_ec2.instance_type == "t3.micro"
    error_message = "The EC2 instance type does not match the expected value of t3.micro."
  }
}

# 異常系：EC2のAMIに誤った期待値を設定する
run "ec2_ami_mismatch_is_detected" {
  command = plan

  assert {
    # 実際の設計値とは異なるAMI IDを意図的に指定する
    condition     = aws_instance.study_ec2.ami == "ami-00000000000000000"
    error_message = "The EC2 AMI does not match the expected value of ami-00000000000000000."
  }
}

# 異常系：EC2のサブネットに誤った期待値を設定する
run "ec2_subnet_mismatch_is_detected" {
  command = plan

  # テスト中だけ各サブネットに異なるIDを割り当てる
  override_resource {
    target          = aws_subnet.public_subnet_1a
    override_during = plan

    values = {
      id = "subnet-0123456789abcdef0"
    }
  }

  override_resource {
    target          = aws_subnet.public_subnet_1c
    override_during = plan

    values = {
      id = "subnet-0abcdef1234567890"
    }
  }

  # EC2の配置先もテスト中だけ既知の値にする
  override_resource {
    target          = aws_instance.study_ec2
    override_during = plan

    values = {
      subnet_id = "subnet-0123456789abcdef0"
    }
  }

  assert {
    condition     = aws_instance.study_ec2.subnet_id == aws_subnet.public_subnet_1c.id
    error_message = "The EC2 instance is associated with an unexpected subnet."
  }
}

# 異常系：EC2にALB用セキュリティグループが設定されていないことを確認する
run "ec2_security_group_mismatch_is_detected" {
  command = plan

  # EC2に設定するセキュリティグループ
  override_resource {
    target          = aws_security_group.ec2_sg
    override_during = plan

    values = {
      id = "sg-0123456789abcdef0"
    }
  }

  # 比較対象となるALBのセキュリティグループ
  override_resource {
    target          = aws_security_group.alb_sg
    override_during = plan

    values = {
      id = "sg-0abcdef1234567890"
    }
  }

  # EC2に設定されたセキュリティグループ一覧もテスト用に固定する
  override_resource {
    target          = aws_instance.study_ec2
    override_during = plan

    values = {
      vpc_security_group_ids = ["sg-0123456789abcdef0"]
    }
  }

  assert {
    condition = contains(
      aws_instance.study_ec2.vpc_security_group_ids,
      aws_security_group.alb_sg.id
    )

    error_message = "The EC2 instance is associated with an unexpected security group."
  }
}