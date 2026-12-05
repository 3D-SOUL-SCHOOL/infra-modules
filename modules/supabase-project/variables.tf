variable "organizacion_id" {
  description = <<-EOT
    ID (slug) de la organización de Supabase del cliente donde se crea el proyecto. El cliente
    tiene dos organizaciones (D7): una Free para staging y otra Pro para producción, así que cada
    entorno pasa la suya. Se ve en Supabase → Organization settings → General. No es secreto.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{2,63}$", var.organizacion_id))
    error_message = "El ID de la organización de Supabase es un slug en minúsculas (letras, números y guiones)."
  }
}

variable "nombre" {
  description = "Nombre del proyecto en Supabase. Convención: `<slug-del-tenant>-<entorno>` (p. ej. `acme-staging`)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,62}[a-z0-9]$", var.nombre))
    error_message = "El nombre tiene 3–64 caracteres: minúsculas, números y guiones, sin guion al principio ni al final."
  }
}

variable "region" {
  description = "Región del proyecto. Por defecto `eu-west-1`, la de todos los proyectos (D4)."
  type        = string
  default     = "eu-west-1"

  validation {
    condition = contains([
      "us-east-1", "us-east-2", "us-west-1", "us-west-2", "ca-central-1",
      "eu-west-1", "eu-west-2", "eu-west-3", "eu-central-1", "eu-central-2", "eu-north-1",
      "ap-south-1", "ap-southeast-1", "ap-southeast-2", "ap-northeast-1", "ap-northeast-2",
      "sa-east-1",
    ], var.region)
    error_message = "No es una región de Supabase conocida."
  }
}

variable "tamano_instancia" {
  description = <<-EOT
    Tamaño de cómputo del proyecto (`micro`, `small`, `medium`…). `null` deja el que asigne
    Supabase por defecto, que es lo correcto en la organización Free de staging. Cambiarlo en
    producción tiene coste para el cliente (D5).
  EOT
  type        = string
  default     = null

  validation {
    condition = var.tamano_instancia == null || contains([
      "nano", "micro", "small", "medium", "large", "xlarge", "2xlarge", "4xlarge", "8xlarge",
      "12xlarge", "16xlarge",
    ], coalesce(var.tamano_instancia, "nano"))
    error_message = "Tamaño de instancia no válido (nano, micro, small, medium, large, xlarge, 2xlarge…16xlarge)."
  }
}

variable "longitud_contrasena" {
  description = "Longitud de la contraseña generada para el usuario `postgres`."
  type        = number
  default     = 40

  validation {
    condition     = var.longitud_contrasena >= 24 && var.longitud_contrasena <= 128 && floor(var.longitud_contrasena) == var.longitud_contrasena
    error_message = "La longitud tiene que ser un entero entre 24 y 128."
  }
}
