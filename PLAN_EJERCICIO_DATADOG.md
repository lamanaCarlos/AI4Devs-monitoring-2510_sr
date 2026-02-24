# Plan paso a paso: Integración Datadog + AWS con Terraform

## Contexto del proyecto

- **Aplicación**: LTI (Sistema de Seguimiento de Talento) — frontend React, backend Express, Prisma, PostgreSQL.
- **Infraestructura actual** (carpeta `tf/`): Terraform con AWS (2 EC2: backend y frontend), S3, IAM, security groups. Ya existe proveedor Datadog, una política IAM suelta para Datadog, un dashboard básico y los user_data instalan el agente Datadog con API key hardcodeada.

## Objetivos del ejercicio (según enunciado)

1. Configurar la integración de Datadog con AWS usando Terraform.
2. Instalar el agente Datadog en la instancia EC2.
3. Crear un dashboard en Datadog para visualizar métricas clave de AWS.

---

## Plan detallado

### Fase 0: Preparación y buenas prácticas

| Paso | Acción | Detalles |
|------|--------|----------|
| 0.1 | **Variables y datos mock** | Crear `terraform.tfvars.example` con placeholders para `datadog_api_key`, `datadog_app_key` y `aws_account_id`. Añadir `tf/terraform.tfvars` a `.gitignore` si no está. Nunca commitear claves reales. |
| 0.2 | **Documentar requisitos** | Versión mínima del provider Datadog (p. ej. 3.50+ para `datadog_integration_aws_account`). Región Datadog: `us5` (api_url ya está en `main.tf`). |

### Fase 1: Proveedor Datadog

| Paso | Acción | Detalles |
|------|--------|----------|
| 1.1 | **Comprobar proveedor Datadog** | Ya está en `main.tf` (source `DataDog/datadog`, ~> 3.0). Asegurar que la versión permita `datadog_integration_aws_account` (≥ 3.50). |
| 1.2 | **Variables de Datadog** | Mantener `datadog_api_key` y `datadog_app_key` como variables; alimentarlas desde `terraform.tfvars` o `TF_VAR_*`. Uso de `terraform.tfvars.example` para desarrollo con valores mock. |

### Fase 2: Integración AWS–Datadog (guía oficial)

| Paso | Acción | Detalles |
|------|--------|----------|
| 2.1 | **Recurso de integración en Datadog** | Añadir `datadog_integration_aws_account` en un nuevo archivo (p. ej. `tf/datadog_aws_integration.tf`): `aws_account_id` desde variable, `role_name = "DatadogIntegrationRole"`, región us5 (account ID Datadog para us5: `464622532012`). |
| 2.2 | **IAM role que Datadog asume** | Crear `aws_iam_role` "DatadogIntegrationRole" con política de confianza que permita `sts:AssumeRole` al account de Datadog (us5: `arn:aws:iam::464622532012:root`) con condición `sts:ExternalId` = `datadog_integration_aws_account.datadog_integration.auth_config.aws_auth_config_role.external_id`. |
| 2.3 | **Permisos IAM desde Datadog** | Usar data source `datadog_integration_aws_iam_permissions` y construir una o más políticas IAM (respeta límite ~6KB por política) adjuntas al role, según la [guía AWS Terraform de Datadog](https://docs.datadoghq.com/integrations/guide/aws-terraform-setup). Opcional: adjuntar `SecurityAudit` managed policy. |
| 2.4 | **Limpieza de política antigua** | La actual `aws_iam_policy.datadog_policy` (suelta, no asociada a un role asumido por Datadog) puede eliminarse o reemplazarse por la configuración anterior para evitar duplicados y seguir la guía. |

### Fase 3: Agente Datadog en EC2

| Paso | Acción | Detalles |
|------|--------|----------|
| 3.1 | **Variable para API key del agente** | Añadir variable `datadog_agent_api_key` (o reutilizar `datadog_api_key`) para inyectar en user_data. En desarrollo usar valor mock en `terraform.tfvars.example`. |
| 3.2 | **User_data sin secretos en código** | Modificar `scripts/backend_user_data.sh` y `scripts/frontend_user_data.sh`: eliminar API key hardcodeada; usar `templatefile()` pasando `dd_api_key` y `dd_site` (p. ej. `datadoghq.com` o `us5.datadoghq.com` según sitio). |
| 3.3 | **Sintaxis del install script** | Asegurar que la llamada al script de instalación del agente use las variables inyectadas (DD_API_KEY, DD_SITE, DD_AGENT_MAJOR_VERSION=7) y que el orden de comandos sea correcto (por ejemplo, variables de entorno exportadas antes del `curl \| bash`). |
| 3.4 | **Idempotencia y reemplazo** | Mantener el uso de `timestamp()` en `templatefile` (o similar) para forzar re-ejecución cuando cambie la config, sabiendo que user_data solo corre en el primer arranque; para cambios posteriores haría falta reemplazar la instancia o usar otro mecanismo (Ansible, SSM, etc.). |

### Fase 4: Dashboard en Datadog

| Paso | Acción | Detalles |
|------|--------|----------|
| 4.1 | **Mantener/ampliar dashboard** | El recurso `datadog_dashboard.ec2_dashboard` ya existe en `main.tf`. Ampliarlo con más widgets tipo `timeseries_definition` para métricas relevantes: p. ej. `aws.ec2.disk_read_bytes`, `aws.ec2.disk_write_bytes`, `aws.ec2.status_check_failed`, o métricas por tag `Name`/`env` si se usan. |
| 4.2 | **Queries en español y convenciones** | Comentarios en español en el HCL. En las fórmulas de Datadog usar `:` (dos puntos) para filtros, no `=`. Ejemplo: `avg:aws.ec2.cpuutilization{*} by {instance_id}`. |
| 4.3 | **Datos mock para desarrollo** | Para validar sintaxis y `terraform plan` sin Datadog real, las variables mock en `terraform.tfvars.example` son suficientes; el dashboard se creará en la cuenta de Datadog al hacer `apply` con credenciales válidas. |

### Fase 5: Validación y documentación

| Paso | Acción | Detalles |
|------|--------|----------|
| 5.1 | **terraform validate y plan** | Ejecutar `terraform validate` y `terraform plan` en `tf/` usando `terraform.tfvars.example` copiado a `terraform.tfvars` con valores mock (o TF_VAR_*). Corregir errores de sintaxis o dependencias. |
| 5.2 | **README o docs** | Actualizar README o añadir sección en `docs.md` / README: cómo configurar variables de Datadog, que existe `terraform.tfvars.example`, y pasos mínimos para aplicar (sin pegar claves en el repo). |
| 5.3 | **Registro de prompts** | Mantener `promptsCL.md` con todos los prompts usados en esta conversación. |

---

## Pruebas de funcionamiento

Para comprobar que la configuración Terraform y los scripts son correctos **sin necesidad de tener Terraform instalado**:

```bash
# Desde la raíz del proyecto
npm run test:tf
# o
npm run validate:tf
```

Esto ejecuta `tf/validate-tf-config.js`, que comprueba:

- Variables `dd_api_key`, `dd_site`, `timestamp` pasadas a los templatefile en `ec2.tf`.
- Scripts `backend_user_data.sh` y `frontend_user_data.sh` usan `${dd_api_key}`, `${dd_site}`, `${timestamp}` y no contienen API key hardcodeada.
- `main.tf` define las variables requeridas y el dashboard con métricas CPU, network_in, network_out.
- `datadog_aws_integration.tf` existe, usa `var.aws_account_id` y define el role `DatadogIntegrationRole`.
- `terraform.tfvars.example` contiene las variables necesarias.
- Sitio Datadog us5 en `ec2.tf`.

Si tienes **Terraform** instalado, además puedes ejecutar en `tf/`:

```bash
cd tf
cp terraform.tfvars.example terraform.tfvars   # valores mock
terraform init
terraform validate
terraform plan
```

---

## Orden sugerido de implementación

1. Crear `terraform.tfvars.example` y variables necesarias (`aws_account_id`, revisar `datadog_*`).
2. Añadir/ajustar integración AWS–Datadog en Terraform (nuevo archivo `datadog_aws_integration.tf` según guía).
3. Parametrizar user_data de backend y frontend (templatefile con `dd_api_key`, `dd_site`).
4. Revisar y ampliar el dashboard en `main.tf` (más widgets, comentarios en español).
5. Ejecutar `terraform validate` y `terraform plan`; documentar y actualizar `promptsCL.md`.

---

## Resumen de archivos a tocar

| Archivo | Cambios |
|---------|---------|
| `tf/main.tf` | Ajustar/eliminar política IAM antigua si se migra a integración oficial; ampliar dashboard; comentarios. |
| `tf/datadog_aws_integration.tf` | **Nuevo**: integración `datadog_integration_aws_account`, IAM role, trust policy, políticas desde `datadog_integration_aws_iam_permissions`. |
| `tf/ec2.tf` | Pasar nuevas variables a `templatefile()` para backend y frontend (dd_api_key, dd_site). |
| `tf/scripts/backend_user_data.sh` | Recibir `dd_api_key` y `dd_site` por template; quitar API key fija. |
| `tf/scripts/frontend_user_data.sh` | Igual que backend. |
| `tf/variables.tf` o en `main.tf` | Variable `aws_account_id` (opcional si se usa data `aws_caller_identity`); asegurar variables para agente. |
| `tf/terraform.tfvars.example` | **Nuevo**: valores mock para desarrollo. |
| `.gitignore` | Incluir `tf/terraform.tfvars` si no está. |
| `promptsCL.md` | **Nuevo**: registrar todos los prompts de la conversación. |

---

## Buenas prácticas aplicadas

- **Secretos**: No commitear API keys; usar variables y `terraform.tfvars` (ignorado) o TF_VAR_*.
- **Código declarativo**: Comentarios en español; recursos Terraform agrupados por dominio (integración en un archivo, EC2 en otro).
- **Guía oficial**: Integración AWS–Datadog siguiendo la documentación de Datadog (IAM role + external ID + permisos oficiales).
- **Mock para desarrollo**: `terraform.tfvars.example` con placeholders para poder hacer `plan`/`validate` sin credenciales reales.
- **Idempotencia**: User_data parametrizado y documentado; uso de `timestamp()` para forzar actualización cuando se cambie la plantilla.
