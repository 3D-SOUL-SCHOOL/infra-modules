# bucket y distribucion_id van a `apps/<app>/app.json` (G5): los usa deploy-frontend.yml.

output "bucket" {
  description = "Nombre del bucket donde el despliegue sube el build."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  description = "ARN del bucket (para la política del rol de despliegue, módulo `aws-oidc-role`)."
  value       = aws_s3_bucket.this.arn
}

output "distribucion_id" {
  description = "ID de la distribución, para invalidar la caché tras desplegar."
  value       = aws_cloudfront_distribution.this.id
}

output "distribucion_arn" {
  description = "ARN de la distribución (para la política del rol de despliegue, módulo `aws-oidc-role`)."
  value       = aws_cloudfront_distribution.this.arn
}

output "dominio_cloudfront" {
  description = "Dominio `*.cloudfront.net` de la distribución."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "zona_cloudfront" {
  description = "ID de la zona alojada de CloudFront, por si el adaptador Route 53 de la acción `dns` prefiere un registro ALIAS al CNAME."
  value       = aws_cloudfront_distribution.this.hosted_zone_id
}

output "certificado_arn" {
  description = "ARN del certificado de ACM en us-east-1, o `null` si no hay dominio."
  value       = local.con_dominio ? aws_acm_certificate.this[0].arn : null
}

output "estado_certificado" {
  description = "`PENDING_VALIDATION` hasta que el CNAME de validación existe en el DNS; luego `ISSUED`. `null` sin dominio."
  value       = local.con_dominio ? aws_acm_certificate.this[0].status : null
}

output "registros_dns" {
  description = <<-EOT
    Registros que tiene que crear la acción `dns` de deploy-workflows (D8, P6); el módulo no los
    crea. Lista de objetos `{ motivo, tipo, nombre, valor }` con nombres FQDN terminados en punto.
    Vacía si no hay dominio. Se dejan puestos: el de validación sirve para que ACM renueve solo.
  EOT
  value = local.con_dominio ? concat(
    [for opcion in aws_acm_certificate.this[0].domain_validation_options : {
      motivo = "validacion-acm"
      tipo   = opcion.resource_record_type
      nombre = opcion.resource_record_name
      valor  = opcion.resource_record_value
    }],
    [{
      motivo = "subdominio-cloudfront"
      tipo   = "CNAME"
      nombre = "${var.dominio}."
      valor  = "${aws_cloudfront_distribution.this.domain_name}."
    }],
  ) : []
}

output "url" {
  description = "URL pública de la app (la de CloudFront hasta el paso 2 o si no hay dominio)."
  value       = local.usar_certificado ? "https://${var.dominio}" : "https://${aws_cloudfront_distribution.this.domain_name}"
}
