terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "service" {
  source  = "terraform-aws-modules/ecs/aws//modules/service"
  version = "7.9.0"

  name        = "example"
  cluster_arn = "arn:aws:ecs:us-east-1:123456789012:cluster/example"

  vpc_id     = "vpc-0123456789abcdef0"
  subnet_ids = ["subnet-0123456789abcdef0"]

  container_definitions = {
    app = {
      image     = "public.ecr.aws/nginx/nginx:latest"
      essential = true
      portMappings = [{
        name          = "http"
        containerPort = 80
        protocol      = "tcp"
      }]
    }
  }

  # Creates an aws_ecs_task_set
  deployment_controller = {
    type = "EXTERNAL"
  }

  ignore_task_definition_changes = true

  load_balancer = {
    app = {
      container_name   = "app"
      container_port   = 80
      target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/example/0123456789abcdef"
    }
  }
}
