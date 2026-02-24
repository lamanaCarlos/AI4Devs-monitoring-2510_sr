#!/usr/bin/env node
/**
 * Pruebas de validación de la configuración Terraform y scripts de user_data.
 * No requiere Terraform instalado. Ejecutar: node tf/validate-tf-config.js
 */
const fs = require("fs");
const path = require("path");

const TF_DIR = path.join(__dirname);
const ROOT = path.join(__dirname, "..");
let failed = 0;

function ok(msg) {
  console.log("  \u2713", msg);
}
function fail(msg) {
  console.log("  \u2717", msg);
  failed++;
}

console.log("--- Validación de configuración Terraform y scripts ---\n");

// 1. Variables requeridas en templatefile (ec2.tf)
const ec2Tf = fs.readFileSync(path.join(TF_DIR, "ec2.tf"), "utf8");
const requiredTemplateVars = ["dd_api_key", "dd_site", "timestamp"];
for (const v of requiredTemplateVars) {
  const hasVar = ec2Tf.includes(v) && (ec2Tf.includes(`${v} =`) || ec2Tf.includes(`${v}=`) || ec2Tf.includes(v + " "));
  if (hasVar) ok(`ec2.tf: variable "${v}" pasada a templatefile(s)`);
  else fail(`ec2.tf: falta "${v}" en templatefile de backend o frontend`);
}

// 2. Scripts user_data usan las mismas variables
const backendSh = fs.readFileSync(path.join(TF_DIR, "scripts", "backend_user_data.sh"), "utf8");
const frontendSh = fs.readFileSync(path.join(TF_DIR, "scripts", "frontend_user_data.sh"), "utf8");
for (const v of ["dd_api_key", "dd_site"]) {
  if (backendSh.includes("${" + v + "}") && frontendSh.includes("${" + v + "}"))
    ok(`scripts: \${${v}} usado en backend y frontend`);
  else fail(`scripts: \${${v}} falta en backend_user_data.sh o frontend_user_data.sh`);
}
if (backendSh.includes("${timestamp}") && frontendSh.includes("${timestamp}"))
  ok("scripts: ${timestamp} usado en ambos");
else fail("scripts: ${timestamp} falta en algún user_data");

// 3. No API key hardcodeada en scripts (la antigua era 76cd5e07...)
if (backendSh.indexOf("76cd5e07") === -1)
  ok("backend_user_data.sh: no contiene API key hardcodeada");
else fail("backend_user_data.sh: contiene API key hardcodeada (usar ${dd_api_key})");
if (frontendSh.indexOf("76cd5e07") === -1)
  ok("frontend_user_data.sh: no contiene API key hardcodeada");
else fail("frontend_user_data.sh: contiene API key hardcodeada (usar ${dd_api_key})");

// 4. main.tf: variables y dashboard
const mainTf = fs.readFileSync(path.join(TF_DIR, "main.tf"), "utf8");
if (mainTf.includes("variable \"datadog_api_key\"") && mainTf.includes("variable \"datadog_app_key\"") && mainTf.includes("variable \"aws_account_id\""))
  ok("main.tf: variables datadog_api_key, datadog_app_key, aws_account_id definidas");
else fail("main.tf: faltan variables requeridas");
if (mainTf.includes("datadog_dashboard") && mainTf.includes("cpuutilization") && mainTf.includes("network_in") && mainTf.includes("network_out"))
  ok("main.tf: dashboard con métricas CPU, network_in, network_out");
else fail("main.tf: dashboard incompleto o métricas faltantes");

// 5. datadog_aws_integration.tf existe y referencia var.aws_account_id
const integrationTfPath = path.join(TF_DIR, "datadog_aws_integration.tf");
if (fs.existsSync(integrationTfPath)) {
  const integrationTf = fs.readFileSync(integrationTfPath, "utf8");
  if (integrationTf.includes("var.aws_account_id")) ok("datadog_aws_integration.tf: usa var.aws_account_id");
  else fail("datadog_aws_integration.tf: no usa var.aws_account_id");
  if (integrationTf.includes("DatadogIntegrationRole")) ok("datadog_aws_integration.tf: role DatadogIntegrationRole definido");
  else fail("datadog_aws_integration.tf: role no encontrado");
} else {
  fail("datadog_aws_integration.tf: archivo no existe");
}

// 6. terraform.tfvars.example con placeholders
const tfvarsExample = path.join(TF_DIR, "terraform.tfvars.example");
if (fs.existsSync(tfvarsExample)) {
  const content = fs.readFileSync(tfvarsExample, "utf8");
  if (content.includes("aws_account_id") && content.includes("datadog_api_key") && content.includes("datadog_app_key"))
    ok("terraform.tfvars.example: contiene variables requeridas");
  else fail("terraform.tfvars.example: faltan variables");
} else {
  fail("terraform.tfvars.example: no existe");
}

// 7. DD_SITE us5 en ec2.tf
if (ec2Tf.includes("us5.datadoghq.com")) ok("ec2.tf: dd_site = us5.datadoghq.com");
else fail("ec2.tf: dd_site debe ser us5.datadoghq.com");

console.log("");
if (failed > 0) {
  console.log("Resultado: " + failed + " comprobación(es) fallida(s).");
  process.exit(1);
}
console.log("Resultado: todas las comprobaciones pasaron.");
process.exit(0);
