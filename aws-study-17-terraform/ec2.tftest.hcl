# --------------------------------------------------
# EC2 Normal Tests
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

# 正常系：EC2のインスタンスタイプが設計値と一致する
run "ec2_instance_type_is_valid" {
  command = plan

  assert {
    condition     = aws_instance.study_ec2.instance_type == "t2.micro"
    error_message = "The EC2 instance type does not match the expected value."
  }
}

# 正常系：EC2のAMI IDが設計値と一致する
run "ec2_ami_is_valid" {
  command = plan

  assert {
    condition     = aws_instance.study_ec2.ami == "ami-09cd9fdbf26acc6b4"
    error_message = "The EC2 AMI does not match the expected value."
  }
}

# 正常系：EC2が設計したパブリックサブネット1aに配置される
run "ec2_subnet_is_valid" {
  command = plan

  override_resource {
    target = aws_subnet.public_subnet_1a

    override_during = plan

    values = {
      id = "subnet-0123456789abcdef0"
    }
  }

  assert {
    condition     = aws_instance.study_ec2.subnet_id == aws_subnet.public_subnet_1a.id
    error_message = "The EC2 instance is not associated with the expected subnet."
  }
}

# 正常系：EC2に設計したセキュリティグループが関連付けられている
run "ec2_security_group_is_valid" {
  command = plan

  # テスト中だけセキュリティグループIDを固定する
  override_resource {
    target          = aws_security_group.ec2_sg
    override_during = plan

    values = {
      id = "sg-0123456789abcdef0"
    }
  }

  assert {
    condition = contains(
      aws_instance.study_ec2.vpc_security_group_ids,
      aws_security_group.ec2_sg.id
    )

    error_message = "The EC2 instance is not associated with the expected security group."
  }
}
