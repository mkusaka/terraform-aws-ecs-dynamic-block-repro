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

  autoscaling_policies = {
    predictive = {
      policy_type = "PredictiveScaling"
      predictive_scaling_policy_configuration = {
        metric_specification = [{
          target_value = 50

          predefined_scaling_metric_specification = {
            predefined_metric_type = "ECSServiceAverageCPUUtilization"
          }

          customized_capacity_metric_specification = {
            metric_data_query = [{
              id = "capacity"
              metric_stat = {
                stat = "Sum"
                metric = {
                  namespace   = "AWS/ECS"
                  metric_name = "CPUUtilization"
                  dimension = [{
                    name  = "ServiceName"
                    value = "example"
                  }]
                }
              }
            }]
          }
        }]
      }
    }
  }
}
