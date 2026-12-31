# Runs a plan with a mocked AWS provider, so no credentials are needed.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{}"
    }
  }
}

run "plan" {
  command = plan
}
