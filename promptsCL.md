# Prompts usados en esta conversación (CL)

Registro de todos los prompts utilizados durante el desarrollo del ejercicio de integración Datadog + AWS con Terraform.

---

## Prompt 1 (Usuario)

**Fecha / contexto:** Inicio de la conversación.

**Texto:**

```
Eres un experto desarrollador full stack. 
Analiza el proyecto para entender todo el contexto incluido el archivo @README.md 
Genera un plan paso a paso para llevar a cabo todos los objetivos.
Aplica buenas practicas de desarrollo.
Crea y utliza datos mock para el desarrollo correcto.
registra todos los prompts usados en esta conversacion en un archivo promptsCL.md
consultame todas las dudas que tengas.
```


Objetivo:
- Configurar la integración de Datadog con AWS usando Terraform.
- Instalar el agente Datadog en la instancia EC2.
- Crear un dashboard en Datadog para visualizar métricas clave de AWS.

- a) Configurar la integración AWS–Datadog con Terraform siguiendo la guía proporcionada.
- b) Añadir el proveedor Datadog a la configuración de Terraform.
- c) Modificar el script de usuario de la instancia EC2 para instalar y configurar el agente Datadog.
- d) Definir con Terraform un dashboard en Datadog con métricas relevantes de la infraestructura AWS.

---

## Prompt 2 (Usuario)

**Fecha / contexto:** Respuesta a las consultas del asistente.

**Texto:**

```
1º simular la integracion preparadolo para un futuro tener datos reales.
2º la misma api key 
3º confirmo
4º las metricas originales 
5º entorno de prueba y valores mock preparado para ser sustituidos en el futuro por algo real pero en un principio la idea es usar datos mock
```

**Resumen de decisiones:**

- **Integración:** Simular la integración y dejarla preparada para datos reales en el futuro.
- **API key:** Usar la misma variable `datadog_api_key` para el provider y para el agente en EC2.
- **Sitio Datadog:** Confirmado uso de us5 (`us5.datadoghq.com` en agentes y `api.us5.datadoghq.com` en provider).
- **Dashboard:** Mantener las métricas originales (CPU Utilization, Network In, Network Out).
- **Entorno:** Entorno de prueba con valores mock; preparado para sustituir por valores reales después.

---

## Prompt 3 (Usuario)

**Fecha / contexto:** Solicitud de pruebas de funcionamiento.

**Texto:**

```
haz pruebas para comprobar su funcionamiento correcto
```
