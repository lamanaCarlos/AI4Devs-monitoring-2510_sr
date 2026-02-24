terraform {
  required_providers {
    datadog = {
      source  = "DataDog/datadog"
      version = "~> 3.0"
    }
  }
}

# Configuración del proveedor de AWS
provider "aws" {
  region = "us-east-1" # Cambia a la región donde están tus instancias EC2
}

# Configuración del proveedor de Datadog
provider "datadog" {
  api_key = var.datadog_api_key
  app_key = var.datadog_app_key
  # Configura la región de Datadog
  api_url = "https://api.us5.datadoghq.com"
}

# Variables de entorno para las claves de Datadog
variable "datadog_api_key" {
  description = "API Key para Datadog"
  type        = string
}

variable "datadog_app_key" {
  description = "App Key para Datadog"
  type        = string
}

# Cuenta AWS (12 dígitos); se usa en la integración AWS-Datadog
variable "aws_account_id" {
  description = "ID de la cuenta AWS (12 dígitos)"
  type        = string
}

# Las políticas IAM para Datadog están en datadog_aws_integration.tf (role asumido por Datadog).

# Obtener las instancias EC2 en ejecución (usado por el dashboard)
data "aws_instances" "all" {
  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

# Crear un dashboard en Datadog
resource "datadog_dashboard" "ec2_dashboard" {
  title       = "EC2 Monitoring Dashboard"
  description = "Dashboard para monitorizar instancias EC2"
  layout_type = "ordered"

  widget {
    timeseries_definition {
      title = "CPU Utilization"
      request {
        q = "avg:aws.ec2.cpuutilization{*} by {instance_id}"
      }
    }
  }

  widget {
    timeseries_definition {
      title = "Network In"
      request {
        q = "avg:aws.ec2.network_in{*} by {instance_id}"
      }
    }
  }

  widget {
    timeseries_definition {
      title = "Network Out"
      request {
        q = "avg:aws.ec2.network_out{*} by {instance_id}"
      }
    }
  }
}
