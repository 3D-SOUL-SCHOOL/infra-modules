# Certificado del dominio de la app, en us-east-1 (CloudFront lo exige, D4). Validación por DNS.
#
# El módulo NO crea registros DNS (D8, P6): expone en `registros_dns` el CNAME de validación y el
# del subdominio → CloudFront, y los crea la acción `dns` de deploy-workflows con la API del
# proveedor del cliente. El CNAME de validación se deja puesto para que ACM renueve solo.

locals {
  con_dominio      = var.dominio != null
  usar_certificado = local.con_dominio && var.certificado_validado
}

resource "aws_acm_certificate" "this" {
  count    = local.con_dominio ? 1 : 0
  provider = aws.us_east_1

  domain_name       = var.dominio
  validation_method = "DNS"
  tags              = var.etiquetas

  lifecycle {
    create_before_destroy = true
  }
}

# Solo espera a que ACM dé el certificado por emitido; no crea registros (el DNS es externo).
resource "aws_acm_certificate_validation" "this" {
  count    = local.usar_certificado ? 1 : 0
  provider = aws.us_east_1

  certificate_arn = aws_acm_certificate.this[0].arn

  timeouts {
    create = var.espera_validacion
  }
}
