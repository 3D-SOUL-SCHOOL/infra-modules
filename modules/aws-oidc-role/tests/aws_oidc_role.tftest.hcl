# Pruebas del módulo aws-oidc-role. Solo `plan` y sin credenciales: los documentos de política
# (aws_iam_policy_document) se calculan en local con el proveedor real, así que se comprueba el
# JSON de verdad, y el único data source que llamaría a AWS se sustituye con override_data.

provider "aws" {
  region                      = "eu-west-1"
  access_key                  = "prueba"
  secret_key                  = "prueba"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

override_data {
  target = data.aws_iam_openid_connect_provider.github
  values = {
    arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
  }
}

variables {
  nombre          = "acme-despliegue-frontend-staging"
  repositorio     = "3D-SOUL-SCHOOL/tenant-acme"
  entornos_github = ["staging"]
}

run "confianza_por_defecto" {
  command = plan

  assert {
    condition     = output.sujetos == ["repo:3D-SOUL-SCHOOL/tenant-acme:environment:staging"]
    error_message = "Sin prefijo_sub se usa el sub clásico del repo con el entorno."
  }

  assert {
    condition = jsondecode(aws_iam_role.this.assume_role_policy) == {
      Version = "2012-10-17"
      Statement = [{
        Sid    = "GitHubActionsOIDC"
        Effect = "Allow"
        Action = "sts:AssumeRoleWithWebIdentity"
        Principal = {
          Federated = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
        }
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:3D-SOUL-SCHOOL/tenant-acme:environment:staging"
          }
        }
      }]
    }
    error_message = "La confianza solo admite el entorno staging de ese repo, con StringEquals y aud de STS."
  }

  assert {
    condition     = length(aws_iam_role_policy.despliegue_frontend) == 0 && length(aws_iam_role_policy.en_linea) == 0 && length(aws_iam_role_policy_attachment.gestionadas) == 0
    error_message = "Sin perfiles ni políticas el rol no tiene permisos."
  }

  assert {
    condition     = aws_iam_role.this.path == "/" && aws_iam_role.this.max_session_duration == 3600 && aws_iam_role.this.permissions_boundary == null
    error_message = "Valores por defecto de ruta, duración de sesión y límite de permisos."
  }
}

run "sub_inmutable_y_proveedor_explicito" {
  command = plan

  variables {
    prefijo_sub         = "repo:3D-SOUL-SCHOOL@347403511/tenant-acme@1433389579"
    entornos_github     = ["staging", "production"]
    proveedor_oidc_arn  = "arn:aws:iam::210987654321:oidc-provider/token.actions.githubusercontent.com"
    ruta                = "/orquestador/"
    limite_permisos_arn = "arn:aws:iam::210987654321:policy/LimiteOrquestador"
  }

  assert {
    condition = output.sujetos == [
      "repo:3D-SOUL-SCHOOL@347403511/tenant-acme@1433389579:environment:staging",
      "repo:3D-SOUL-SCHOOL@347403511/tenant-acme@1433389579:environment:production",
    ]
    error_message = "Con prefijo_sub se usa tal cual."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Principal.Federated == "arn:aws:iam::210987654321:oidc-provider/token.actions.githubusercontent.com" &&
      toset(jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition.StringEquals["token.actions.githubusercontent.com:sub"]) == toset(output.sujetos)
    )
    error_message = "Con proveedor_oidc_arn se usa ese proveedor, y la confianza admite los dos entornos."
  }

  assert {
    condition     = aws_iam_role.this.path == "/orquestador/" && aws_iam_role.this.permissions_boundary == "arn:aws:iam::210987654321:policy/LimiteOrquestador"
    error_message = "Ruta y límite de permisos se pasan al rol."
  }
}

run "perfil_despliegue_frontend" {
  command = plan

  variables {
    despliegue_frontend = {
      buckets_arn        = ["arn:aws:s3:::acme-admin-staging"]
      distribuciones_arn = ["arn:aws:cloudfront::123456789012:distribution/E1ABCDEFGHIJKL"]
    }
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.despliegue_frontend[0].policy).Statement == [
      {
        Sid      = "ListarBuckets"
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
        Resource = "arn:aws:s3:::acme-admin-staging"
      },
      {
        Sid      = "ObjetosDelBuild"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
        Resource = "arn:aws:s3:::acme-admin-staging/*"
      },
      {
        Sid      = "InvalidarCache"
        Effect   = "Allow"
        Action   = ["cloudfront:ListInvalidations", "cloudfront:GetInvalidation", "cloudfront:CreateInvalidation"]
        Resource = "arn:aws:cloudfront::123456789012:distribution/E1ABCDEFGHIJKL"
      },
    ]
    error_message = "El perfil solo da permisos sobre ese bucket y esa distribución."
  }
}

run "prefijo_sub_con_comodin" {
  command = plan

  variables {
    prefijo_sub = "repo:3D-SOUL-SCHOOL/*"
  }

  expect_failures = [var.prefijo_sub]
}

# coalesce() se salta las cadenas vacías: "" no puede colarse como si fuera null.
run "prefijo_sub_vacio" {
  command = plan

  variables {
    prefijo_sub = ""
  }

  expect_failures = [var.prefijo_sub]
}

run "proveedor_oidc_vacio" {
  command = plan

  variables {
    proveedor_oidc_arn = ""
  }

  expect_failures = [var.proveedor_oidc_arn]
}

run "sin_entornos" {
  command = plan

  variables {
    entornos_github = []
  }

  expect_failures = [var.entornos_github]
}

run "despliegue_frontend_sin_distribuciones" {
  command = plan

  variables {
    despliegue_frontend = {
      buckets_arn        = ["arn:aws:s3:::acme-admin-staging"]
      distribuciones_arn = []
    }
  }

  expect_failures = [var.despliegue_frontend]
}

run "ruta_no_valida" {
  command = plan

  variables {
    ruta = "orquestador"
  }

  expect_failures = [var.ruta]
}
