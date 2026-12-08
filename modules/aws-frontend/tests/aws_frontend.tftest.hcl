# Pruebas del módulo aws-frontend con proveedores simulados: no tocan AWS.

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      arn                         = "arn:aws:s3:::acme-admin-staging"
      bucket_regional_domain_name = "acme-admin-staging.s3.eu-west-1.amazonaws.com"
    }
  }

  mock_resource "aws_cloudfront_function" {
    defaults = {
      arn = "arn:aws:cloudfront::123456789012:function/acme-admin-staging-spa"
    }
  }

  mock_resource "aws_cloudfront_distribution" {
    defaults = {
      arn            = "arn:aws:cloudfront::123456789012:distribution/E1ABCDEFGHIJKL"
      domain_name    = "d1234abcd.cloudfront.net"
      hosted_zone_id = "Z2FDTNDATAQYW2"
    }
  }
}

mock_provider "aws" {
  alias = "us_east_1"

  mock_resource "aws_acm_certificate" {
    defaults = {
      arn    = "arn:aws:acm:us-east-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
      status = "PENDING_VALIDATION"
      domain_validation_options = [{
        domain_name           = "admin.acme.com"
        resource_record_name  = "_abc.admin.acme.com."
        resource_record_type  = "CNAME"
        resource_record_value = "_xyz.acm-validations.aws."
      }]
    }
  }
}

variables {
  nombre = "acme-admin-staging"
}

run "sin_dominio" {
  command = apply

  assert {
    condition     = length(aws_acm_certificate.this) == 0 && length(aws_acm_certificate_validation.this) == 0
    error_message = "Sin dominio no se pide certificado."
  }

  assert {
    condition     = output.registros_dns == [] && output.certificado_arn == null && output.estado_certificado == null
    error_message = "Sin dominio no hay registros DNS ni certificado."
  }

  assert {
    condition     = output.url == "https://d1234abcd.cloudfront.net"
    error_message = "Sin dominio la URL es la de CloudFront."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].cloudfront_default_certificate
    error_message = "Sin dominio se usa el certificado por defecto de CloudFront."
  }

  assert {
    condition     = length(aws_cloudfront_function.spa) == 1
    error_message = "Por defecto es una SPA y lleva la función de fallback."
  }
}

run "dominio_paso_1" {
  command = apply

  variables {
    dominio = "admin.acme.com"
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 1 && length(aws_acm_certificate_validation.this) == 0
    error_message = "En el paso 1 se pide el certificado pero no se espera a su validación."
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.aliases) == 0
    error_message = "En el paso 1 la distribución aún no usa el dominio."
  }

  assert {
    # jsonencode para comparar sin depender de lista frente a tupla.
    condition = jsonencode(output.registros_dns) == jsonencode([
      {
        motivo = "validacion-acm"
        tipo   = "CNAME"
        nombre = "_abc.admin.acme.com."
        valor  = "_xyz.acm-validations.aws."
      },
      {
        motivo = "subdominio-cloudfront"
        tipo   = "CNAME"
        nombre = "admin.acme.com."
        valor  = "d1234abcd.cloudfront.net."
      },
    ])
    error_message = "registros_dns tiene que dar el CNAME de validación y el del subdominio."
  }

  assert {
    condition     = output.url == "https://d1234abcd.cloudfront.net"
    error_message = "En el paso 1 la URL sigue siendo la de CloudFront."
  }
}

run "dominio_paso_2" {
  command = apply

  variables {
    dominio              = "admin.acme.com"
    certificado_validado = true
  }

  assert {
    condition     = length(aws_acm_certificate_validation.this) == 1
    error_message = "En el paso 2 se espera a que ACM emita el certificado."
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.aliases) == 1 && contains(aws_cloudfront_distribution.this.aliases, "admin.acme.com")
    error_message = "En el paso 2 la distribución responde en el dominio."
  }

  assert {
    condition = (
      !aws_cloudfront_distribution.this.viewer_certificate[0].cloudfront_default_certificate &&
      aws_cloudfront_distribution.this.viewer_certificate[0].minimum_protocol_version == "TLSv1.2_2021" &&
      aws_cloudfront_distribution.this.viewer_certificate[0].ssl_support_method == "sni-only"
    )
    error_message = "Con certificado propio: SNI y TLS 1.2 como mínimo."
  }

  assert {
    condition     = output.url == "https://admin.acme.com"
    error_message = "En el paso 2 la URL es la del dominio."
  }
}

run "certificado_validado_sin_dominio" {
  command = plan

  variables {
    certificado_validado = true
  }

  expect_failures = [var.certificado_validado]
}

run "dominio_no_valido" {
  command = plan

  variables {
    dominio = "Admin.Acme.com."
  }

  expect_failures = [var.dominio]
}

run "csp_vacia" {
  command = plan

  variables {
    politica_csp = "  "
  }

  expect_failures = [var.politica_csp]
}

# coalesce() se salta las cadenas vacías: el dominio "" no puede colarse como si fuera null.
run "dominio_vacio" {
  command = plan

  variables {
    dominio = ""
  }

  expect_failures = [var.dominio]
}

run "nombre_no_valido" {
  command = plan

  variables {
    nombre = "acme--admin"
  }

  expect_failures = [var.nombre]
}

run "sin_spa_y_con_csp" {
  command = plan

  variables {
    spa          = false
    politica_csp = "default-src 'self'"
  }

  assert {
    condition     = length(aws_cloudfront_function.spa) == 0
    error_message = "Con spa = false no se crea la función de fallback."
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.this.security_headers_config[0].content_security_policy[0].content_security_policy == "default-src 'self'"
    error_message = "La CSP se envía cuando se indica."
  }
}
