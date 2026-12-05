variable "nombre" {
  description = "Nombre del rol IAM. Convención: `<slug-del-tenant>-<proposito>-<entorno>` (p. ej. `acme-despliegue-frontend-production`)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,64}$", var.nombre))
    error_message = "Nombre de rol IAM no válido (1–64 caracteres: letras, números y + = , . @ _ -)."
  }
}

variable "descripcion" {
  description = "Descripción del rol (se ve en la consola de IAM)."
  type        = string
  default     = "Rol de GitHub Actions (OIDC) gestionado por el orquestador de 3D Soul"

  validation {
    condition     = length(var.descripcion) <= 1000
    error_message = "IAM admite descripciones de hasta 1000 caracteres."
  }
}

variable "repositorio" {
  description = "Repo de GitHub que puede asumir el rol, como `<org>/<repo>` (p. ej. `3D-SOUL-SCHOOL/tenant-acme`)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9._-]{1,100}$", var.repositorio))
    error_message = "Formato `<org>/<repo>`, sin espacios ni comodines."
  }
}

variable "prefijo_sub" {
  description = <<-EOT
    Prefijo exacto del claim `sub` de los tokens OIDC del repo. `null` usa el clásico
    `repo:<org>/<repo>`. Si el repo usa sub inmutable (como `orquestador`:
    `repo:3D-SOUL-SCHOOL@347403511/orquestador@1433389579`), pásalo aquí; se consulta con
    `gh api repos/<org>/<repo>/actions/oidc/customization/sub`.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.prefijo_sub == null || can(regex("^repo:[^*?:]+$", coalesce(var.prefijo_sub, "repo:x")))
    error_message = "Tiene que empezar por `repo:` y no llevar comodines (`*`, `?`) ni `:` después."
  }
}

variable "entornos_github" {
  description = <<-EOT
    Entornos de GitHub del repo que pueden asumir el rol (claim `sub` = `…:environment:<entorno>`).
    Lo normal es uno solo: un rol por entorno (`staging` o `production`, G5). Distingue mayúsculas.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.entornos_github) > 0 && alltrue([for e in var.entornos_github : can(regex("^[A-Za-z0-9._-]{1,255}$", e))])
    error_message = "Al menos un entorno, sin espacios ni comodines."
  }
}

variable "proveedor_oidc_arn" {
  description = "ARN del proveedor OIDC de GitHub en la cuenta (lo crea CloudFormation, D6). `null` lo busca por su URL."
  type        = string
  default     = null

  validation {
    condition     = var.proveedor_oidc_arn == null || can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:oidc-provider/token\\.actions\\.githubusercontent\\.com$", coalesce(var.proveedor_oidc_arn, "x")))
    error_message = "Tiene que ser el ARN del proveedor OIDC `token.actions.githubusercontent.com`."
  }
}

variable "despliegue_frontend" {
  description = <<-EOT
    Permisos de despliegue de frontend: subir y borrar objetos en esos buckets e invalidar esas
    distribuciones. Se pasan las salidas `bucket_arn` y `distribucion_arn` de `aws-frontend`.
    `null` para no darlos.
  EOT
  type = object({
    buckets_arn        = list(string)
    distribuciones_arn = list(string)
  })
  default = null

  validation {
    condition = var.despliegue_frontend == null || try(
      length(var.despliegue_frontend.buckets_arn) > 0 &&
      length(var.despliegue_frontend.distribuciones_arn) > 0 &&
      alltrue([for a in var.despliegue_frontend.buckets_arn : can(regex("^arn:aws[a-z-]*:s3:::[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", a))]) &&
      alltrue([for a in var.despliegue_frontend.distribuciones_arn : can(regex("^arn:aws[a-z-]*:cloudfront::[0-9]{12}:distribution/[A-Z0-9]+$", a))]),
      false
    )
    error_message = "Hacen falta ARN de bucket (`arn:aws:s3:::<bucket>`) y de distribución (`arn:aws:cloudfront::<cuenta>:distribution/<id>`), al menos uno de cada."
  }
}

variable "politicas_en_linea" {
  description = "Políticas en línea extra: nombre → documento JSON (p. ej. de `aws_iam_policy_document`). Para permisos que no cubre ningún perfil."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for doc in values(var.politicas_en_linea) : can(jsondecode(doc))])
    error_message = "Cada política tiene que ser un documento JSON válido."
  }
}

variable "politicas_gestionadas" {
  description = "Políticas gestionadas que se adjuntan: clave estable → ARN. Mapa y no lista para que el ARN pueda calcularse en el mismo apply."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for arn in values(var.politicas_gestionadas) : can(regex("^arn:aws[a-z-]*:iam::(aws|[0-9]{12}):policy/.+$", arn))])
    error_message = "Cada valor tiene que ser el ARN de una política IAM."
  }
}

variable "limite_permisos_arn" {
  description = "ARN de un permissions boundary para el rol, si el rol base del cliente lo exige para crear roles. `null` sin límite."
  type        = string
  default     = null

  validation {
    condition     = var.limite_permisos_arn == null || can(regex("^arn:aws[a-z-]*:iam::(aws|[0-9]{12}):policy/.+$", coalesce(var.limite_permisos_arn, "x")))
    error_message = "Tiene que ser el ARN de una política IAM."
  }
}

variable "ruta" {
  description = "Ruta IAM del rol. Una ruta propia (p. ej. `/orquestador/`) permite acotar por ella los permisos del rol base."
  type        = string
  default     = "/"

  validation {
    condition     = can(regex("^/([A-Za-z0-9+=,.@_-]+/)*$", var.ruta))
    error_message = "La ruta empieza y acaba en `/` (p. ej. `/` o `/orquestador/`)."
  }
}

variable "duracion_maxima_sesion" {
  description = "Duración máxima de la sesión en segundos (entre 3600 y 43200)."
  type        = number
  default     = 3600

  validation {
    condition     = var.duracion_maxima_sesion >= 3600 && var.duracion_maxima_sesion <= 43200
    error_message = "Entre 3600 (1 h) y 43200 (12 h) segundos."
  }
}

variable "etiquetas" {
  description = "Etiquetas extra del rol (se suman a las `default_tags` del proveedor)."
  type        = map(string)
  default     = {}
}
