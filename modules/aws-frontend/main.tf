# Frontend estático de una app del tenant: bucket S3 privado (bucket.tf), distribución de
# CloudFront con OAC (cloudfront.tf) y, si hay dominio, certificado de ACM en us-east-1
# (certificado.tf). El alta del dominio va en dos pasos; ver README.md.

locals {
  con_dominio = var.dominio != null

  # Paso 2: el certificado ya está emitido y la distribución puede usar el dominio.
  usar_certificado = local.con_dominio && var.certificado_validado
}
