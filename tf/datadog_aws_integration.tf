# ------------------------------------------------------------------------------
# Integración AWS-Datadog (preparada para datos reales; usar terraform.tfvars
# con valores mock en entorno de prueba y sustituir por valores reales después).
# Guía: https://docs.datadoghq.com/integrations/guide/aws-terraform-setup
# Sitio Datadog: us5 (api_url en main.tf)
# ------------------------------------------------------------------------------

# ID del account de Datadog que asume el role (us5 = 464622532012)
locals {
  datadog_aws_account_id_us5 = "464622532012"
}

# Política de confianza: solo Datadog puede asumir este role, con el external_id
data "aws_iam_policy_document" "datadog_aws_integration_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.datadog_aws_account_id_us5}:root"]
    }
    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values = [
        datadog_integration_aws_account.datadog_integration.auth_config[0].aws_auth_config_role[0].external_id
      ]
    }
  }
}

# Permisos IAM recomendados por Datadog (se particionan si superan límite de tamaño)
data "datadog_integration_aws_iam_permissions" "datadog_permissions" {}

locals {
  all_permissions   = data.datadog_integration_aws_iam_permissions.datadog_permissions.iam_permissions
  max_policy_size   = 6144
  target_chunk_size = 5900
  permission_sizes  = [for p in local.all_permissions : length(p) + 3]
  cumulative_sizes  = [for i in range(length(local.permission_sizes)) : sum(slice(local.permission_sizes, 0, i + 1))]
  chunk_assignments = [for s in local.cumulative_sizes : floor(s / local.target_chunk_size)]
  chunk_numbers    = distinct(local.chunk_assignments)
  permission_chunks = [
    for chunk_num in local.chunk_numbers : [
      for i, p in local.all_permissions : p if local.chunk_assignments[i] == chunk_num
    ]
  ]
}

data "aws_iam_policy_document" "datadog_aws_integration" {
  count = length(local.permission_chunks)

  statement {
    actions   = local.permission_chunks[count.index]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "datadog_aws_integration" {
  count = length(local.permission_chunks)

  name   = "DatadogAWSIntegrationPolicy-${count.index + 1}"
  policy = data.aws_iam_policy_document.datadog_aws_integration[count.index].json
}

resource "aws_iam_role" "datadog_aws_integration" {
  name               = "DatadogIntegrationRole"
  description        = "Role para la integración Datadog-AWS (métricas CloudWatch, etc.)"
  assume_role_policy = data.aws_iam_policy_document.datadog_aws_integration_assume_role.json
}

resource "aws_iam_role_policy_attachment" "datadog_aws_integration" {
  count = length(local.permission_chunks)

  role       = aws_iam_role.datadog_aws_integration.name
  policy_arn = aws_iam_policy.datadog_aws_integration[count.index].arn
}

resource "aws_iam_role_policy_attachment" "datadog_aws_integration_security_audit" {
  role       = aws_iam_role.datadog_aws_integration.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

# Registro de la cuenta AWS en Datadog; genera el external_id usado en el assume role
resource "datadog_integration_aws_account" "datadog_integration" {
  account_tags   = []
  aws_account_id = var.aws_account_id
  aws_partition  = "aws"
  aws_regions {
    include_all = true
  }
  # Nombre fijo; debe coincidir con aws_iam_role.datadog_aws_integration.name
  auth_config {
    aws_auth_config_role {
      role_name = "DatadogIntegrationRole"
    }
  }
  resources_config {
    cloud_security_posture_management_collection = false
    extended_collection                          = true
  }
  traces_config {
    xray_services {}
  }
  logs_config {
    lambda_forwarder {}
  }
  metrics_config {
    namespace_filters {}
  }
}
