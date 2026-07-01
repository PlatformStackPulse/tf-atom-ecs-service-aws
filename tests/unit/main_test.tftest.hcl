# Unit Tests for tf-atom-ecs-service-aws
#
# These tests use a mock AWS provider — no real AWS calls are made.
# Run with:      terraform test -test-directory=tests/unit
# Run verbose:   terraform test -test-directory=tests/unit -verbose
# Run specific:  terraform test -test-directory=tests/unit -run "creates_when_enabled"
#
# NOTE: Assertions target plan-KNOWN values only (the tf-label id string,
# resource count, and input pass-throughs). Computed attributes such as the
# service arn/id are UNKNOWN under a mock provider and must not be asserted on.

mock_provider "aws" {}

variables {
  # tf-label context (produces id "eg-test-thing")
  namespace = "eg"
  stage     = "test"
  name      = "thing"

  # Module-required inputs (non-empty ARNs)
  cluster_arn         = "arn:aws:ecs:us-east-1:123456789012:cluster/eg-test-thing"
  task_definition_arn = "arn:aws:ecs:us-east-1:123456789012:task-definition/eg-test-thing:1"
}

# ---------------------------------------------------------------------------
# Test: module creates the ECS service when enabled (default)
# ---------------------------------------------------------------------------
run "creates_when_enabled" {
  command = plan

  assert {
    condition     = length(aws_ecs_service.this) == 1
    error_message = "Exactly one ECS service should be created when enabled."
  }

  assert {
    condition     = aws_ecs_service.this[0].name == "eg-test-thing"
    error_message = "ECS service name must equal the tf-label id 'eg-test-thing'."
  }

  assert {
    condition     = aws_ecs_service.this[0].desired_count == 1
    error_message = "desired_count should default to 1."
  }

  assert {
    condition     = aws_ecs_service.this[0].launch_type == "FARGATE"
    error_message = "launch_type should default to FARGATE when no capacity_provider_strategy is set."
  }
}

# ---------------------------------------------------------------------------
# Test: input pass-throughs are honoured
# ---------------------------------------------------------------------------
run "passthrough_inputs" {
  command = plan

  variables {
    desired_count = 3
    launch_type   = "EC2"
  }

  assert {
    condition     = aws_ecs_service.this[0].desired_count == 3
    error_message = "desired_count input should pass through to the ECS service."
  }

  assert {
    condition     = aws_ecs_service.this[0].launch_type == "EC2"
    error_message = "launch_type input should pass through to the ECS service."
  }
}

# ---------------------------------------------------------------------------
# Test: no resources when disabled
# ---------------------------------------------------------------------------
run "disabled_creates_nothing" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(aws_ecs_service.this) == 0
    error_message = "No ECS service should be created when enabled = false."
  }

  assert {
    condition     = output.id == null
    error_message = "id output must be null when the module is disabled."
  }

  assert {
    condition     = output.name == null
    error_message = "name output must be null when the module is disabled."
  }
}
