terraform {
  required_version = ">= 1.10"

  # Rangos acotados a la versión mayor: la versión exacta la fija el .terraform.lock.hcl de la
  # configuración raíz que usa el módulo (tenant-<slug>/infra).
  required_providers {
    supabase = {
      source  = "supabase/supabase"
      version = "~> 1.11"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9"
    }
  }
}
