terraform {
  required_version = ">= 1.10"

  # Rango acotado a la versión mayor: la versión exacta la fija el .terraform.lock.hcl de la
  # configuración raíz que usa el módulo (tenant-<slug>/infra).
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
      # CloudFront solo acepta certificados de ACM en us-east-1 (D4): quien llama pasa los dos.
      configuration_aliases = [aws.us_east_1]
    }
  }
}
