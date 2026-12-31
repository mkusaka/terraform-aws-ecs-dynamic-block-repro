# Plan failures in terraform-aws-modules/ecs `service` submodule

Reproductions for dynamic blocks in the `modules/service` submodule of [terraform-aws-modules/terraform-aws-ecs](https://github.com/terraform-aws-modules/terraform-aws-ecs) that fail as soon as an input reaches them. `terraform validate` succeeds for every case. The error only appears during plan.

Tested with module v7.9.0 (latest at the time of writing), AWS provider 6.75.0 and Terraform 1.17.3. The same problems were reported in [#409](https://github.com/terraform-aws-modules/terraform-aws-ecs/issues/409), which was closed as stale without a fix.

## Run

No AWS credentials are needed. Each directory has a test that runs a plan with a mocked AWS provider.

```sh
cd task-set-load-balancer
terraform init
terraform validate # succeeds
terraform test     # fails
```

With AWS credentials, `terraform plan` evaluates the same expressions. The IDs and ARNs in the configuration are placeholders, so do not apply it.

## Cases

| Directory | Input that triggers it | Result |
| --- | --- | --- |
| [task-set-load-balancer](task-set-load-balancer) | `deployment_controller.type = "EXTERNAL"` with `load_balancer` | `Unsupported attribute` at [main.tf#L1430](https://github.com/terraform-aws-modules/terraform-aws-ecs/blob/v7.9.0/modules/service/main.tf#L1430) |
| [task-set-load-balancer-ignore-task-definition](task-set-load-balancer-ignore-task-definition) | Same, with `ignore_task_definition_changes = true` | `Unsupported attribute` at [main.tf#L1513](https://github.com/terraform-aws-modules/terraform-aws-ecs/blob/v7.9.0/modules/service/main.tf#L1513) |
| [predictive-scaling-capacity-metric](predictive-scaling-capacity-metric) | `customized_capacity_metric_specification` with `metric_stat` | `Inconsistent conditional result types` at [main.tf#L1741](https://github.com/terraform-aws-modules/terraform-aws-ecs/blob/v7.9.0/modules/service/main.tf#L1741) |
| [predictive-scaling-load-metric](predictive-scaling-load-metric) | `customized_load_metric_specification` with `metric_stat` | `Inconsistent conditional result types` at [main.tf#L1786](https://github.com/terraform-aws-modules/terraform-aws-ecs/blob/v7.9.0/modules/service/main.tf#L1786) |

The configurations under [control](control) are the closest variants that plan successfully:

- a task set without a load balancer
- a load balancer without a task set
- a predefined predictive scaling metric
- `customized_scaling_metric_specification` with `metric_stat`

## Causes

**Task set load balancer.** The `load_balancer` variable declares `elb_name`, but both `aws_ecs_task_set` resources read `load_balancer_name`:

```diff
-      load_balancer_name = load_balancer.value.load_balancer_name
+      load_balancer_name = load_balancer.value.elb_name
```

**Predictive scaling metrics.** `metric_stat` is a single object, so the two arms of the conditional have different types. The scaling metric block already wraps the object in a list; the capacity and load blocks do not:

```diff
-                    for_each = metric_data_query.value.metric_stat != null ? metric_data_query.value.metric_stat : []
+                    for_each = metric_data_query.value.metric_stat != null ? [metric_data_query.value.metric_stat] : []
```

Fixing only that line reveals a second problem in the same two blocks. `metric` is also a single object, so iterating over it creates one block per attribute (`Too many metric blocks`):

```diff
-                        for_each = metric_stat.value.metric
+                        for_each = [metric_stat.value.metric]
```

With these changes applied to v7.9.0, all four cases plan successfully with the mocked provider.
