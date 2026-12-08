resource "aws_cloudfront_origin_access_control" "this" {
  name                              = var.nombre
  description                       = "Acceso de CloudFront al bucket ${var.nombre}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_function" "spa" {
  count = var.spa ? 1 : 0

  name    = "${var.nombre}-spa"
  comment = "Fallback de la SPA a /index.html"
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = file("${path.module}/funciones/spa.js")
}

# Respeta el Cache-Control de cada objeto: el despliegue sube index.html sin caché y los assets
# con hash con caché larga.
data "aws_cloudfront_cache_policy" "optimizada" {
  name = "Managed-CachingOptimized"
}

resource "aws_cloudfront_response_headers_policy" "this" {
  name    = var.nombre
  comment = "Cabeceras de seguridad de ${var.nombre}"

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = false
      override                   = true
    }

    content_type_options {
      override = true
    }

    frame_options {
      frame_option = "DENY"
      override     = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }

    dynamic "content_security_policy" {
      for_each = var.politica_csp == null ? [] : [var.politica_csp]

      content {
        content_security_policy = content_security_policy.value
        override                = true
      }
    }
  }
}

# trivy:ignore:AVD-AWS-0010 Sin logs de acceso: harían falta otro bucket por app con coste para el cliente. Se revisa en F6.
# trivy:ignore:AVD-AWS-0011 Sin WAF: son SPA estáticas; los datos los protege Supabase con RLS. El WAF tiene coste fijo para el cliente.
# trivy:ignore:AVD-AWS-0013 Solo antes de validar el certificado (el de CloudFront por defecto exige TLSv1); con el propio es TLSv1.2_2021.
resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  comment             = var.descripcion
  is_ipv6_enabled     = true
  http_version        = "http2and3"
  price_class         = var.clase_precio
  default_root_object = "index.html"
  aliases             = local.usar_certificado ? [var.dominio] : []
  tags                = var.etiquetas

  origin {
    origin_id                = "s3"
    domain_name              = aws_s3_bucket.this.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  default_cache_behavior {
    target_origin_id           = "s3"
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD", "OPTIONS"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = data.aws_cloudfront_cache_policy.optimizada.id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.this.id

    dynamic "function_association" {
      for_each = aws_cloudfront_function.spa

      content {
        event_type   = "viewer-request"
        function_arn = function_association.value.arn
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = !local.usar_certificado
    acm_certificate_arn            = local.usar_certificado ? aws_acm_certificate_validation.this[0].certificate_arn : null
    ssl_support_method             = local.usar_certificado ? "sni-only" : null
    minimum_protocol_version       = local.usar_certificado ? "TLSv1.2_2021" : "TLSv1"
  }
}
