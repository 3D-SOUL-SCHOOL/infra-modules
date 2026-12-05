variable "nombre" {
  description = <<-EOT
    Nombre del bucket y prefijo del resto de recursos (OAC, función, cabeceras). Convención:
    `<slug-del-tenant>-<app>-<entorno>` (p. ej. `acme-admin-staging`). Los nombres de bucket son
    globales en AWS: si está cogido, añade un sufijo. Es el `bucket` de `apps/<app>/app.json`.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,57}[a-z0-9]$", var.nombre)) && !strcontains(var.nombre, "--")
    error_message = "El nombre tiene 3–59 caracteres (límite de las funciones de CloudFront con el sufijo `-spa`): minúsculas, números y guiones simples, sin guion al principio ni al final."
  }
}

variable "descripcion" {
  description = "Comentario de la distribución de CloudFront (se ve en la consola de AWS)."
  type        = string
  default     = "Frontend gestionado por el orquestador de 3D Soul"

  validation {
    condition     = length(var.descripcion) <= 128
    error_message = "CloudFront admite comentarios de hasta 128 caracteres."
  }
}

variable "dominio" {
  description = <<-EOT
    Dominio de la app (p. ej. `admin.acme.com` en producción y `admin-staging.acme.com` en
    staging, A1). `null` para servir solo en el dominio `*.cloudfront.net`, sin certificado.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.dominio == null || can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]{2,63}$", coalesce(var.dominio, "x.es")))
    error_message = "El dominio tiene que ser un nombre DNS completo en minúsculas, sin punto final ni comodines."
  }
}

variable "certificado_validado" {
  description = <<-EOT
    Paso 2 del alta del dominio. En `false` el certificado se pide pero la distribución solo
    responde en `*.cloudfront.net`, y `registros_dns` da los CNAME que la acción `dns` tiene que
    crear (D8). Cuando ACM emite el certificado (`estado_certificado = ISSUED`) se pasa a `true`
    y la distribución usa el dominio. Ver README.md.
  EOT
  type        = bool
  default     = false

  validation {
    condition     = !var.certificado_validado || var.dominio != null
    error_message = "`certificado_validado = true` necesita `dominio`."
  }
}

variable "espera_validacion" {
  description = "Cuánto espera `tofu apply` a que ACM emita el certificado en el paso 2 (formato de duración, p. ej. `15m`)."
  type        = string
  default     = "15m"

  validation {
    condition     = can(regex("^[0-9]+[smh]$", var.espera_validacion))
    error_message = "Duración en segundos, minutos u horas: `90s`, `15m`, `1h`."
  }
}

variable "spa" {
  description = "Si es una SPA: las rutas sin extensión sirven `/index.html` (función de CloudFront)."
  type        = bool
  default     = true
}

variable "politica_csp" {
  description = "Cabecera `Content-Security-Policy` de la app. `null` para no enviarla (la app la pone en su HTML o aún no se conoce la URL de Supabase)."
  type        = string
  default     = null

  validation {
    condition     = var.politica_csp == null || length(coalesce(var.politica_csp, "x")) > 0
    error_message = "La política CSP no puede ser una cadena vacía; usa `null` para no enviarla."
  }
}

variable "clase_precio" {
  description = "Clase de precio de CloudFront. `PriceClass_100` (Europa y Norteamérica) es la más barata y basta para clientes en España."
  type        = string
  default     = "PriceClass_100"

  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.clase_precio)
    error_message = "Tiene que ser PriceClass_100, PriceClass_200 o PriceClass_All."
  }
}

variable "dias_versiones_antiguas" {
  description = "Días que se guardan las versiones sustituidas de cada fichero antes de borrarse."
  type        = number
  default     = 30

  validation {
    condition     = var.dias_versiones_antiguas >= 1 && floor(var.dias_versiones_antiguas) == var.dias_versiones_antiguas
    error_message = "Tiene que ser un número entero de días, mínimo 1."
  }
}

variable "forzar_destruccion" {
  description = "Permite borrar el bucket aunque tenga ficheros (baja de una app o de un tenant). En producción, mejor `false`."
  type        = bool
  default     = false
}

variable "etiquetas" {
  description = "Etiquetas extra para el bucket, la distribución y el certificado (se suman a las `default_tags` del proveedor)."
  type        = map(string)
  default     = {}
}
