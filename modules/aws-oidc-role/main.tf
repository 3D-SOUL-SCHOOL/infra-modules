# Rol IAM de alcance mínimo que asume GitHub Actions por OIDC (G10) desde UN entorno de GitHub
# de un repo concreto.
#
# Qué NO hace (D6): no crea el proveedor OIDC de GitHub ni el rol base de la cuenta del cliente;
# los crea el enlace de CloudFormation del alta. Este módulo se aplica después, con ese rol base,
# y añade roles más pequeños para tareas concretas (p. ej. desplegar un frontend), de modo que
# los despliegues no usen el rol base con permisos de administración de infraestructura.

locals {
  oidc_host = "token.actions.githubusercontent.com"

  # Sub clásico `repo:<org>/<repo>` o el inmutable con IDs si el repo lo usa (ver README.md).
  prefijo_sub = var.prefijo_sub != null ? var.prefijo_sub : "repo:${var.repositorio}"
  sujetos     = [for entorno in var.entornos_github : "${local.prefijo_sub}:environment:${entorno}"]

  proveedor_oidc_arn = var.proveedor_oidc_arn != null ? var.proveedor_oidc_arn : one(data.aws_iam_openid_connect_provider.github[*].arn)
}

# El proveedor ya existe en la cuenta (lo creó CloudFormation, D6): solo se busca.
data "aws_iam_openid_connect_provider" "github" {
  count = var.proveedor_oidc_arn == null ? 1 : 0
  url   = "https://${local.oidc_host}"
}

data "aws_iam_policy_document" "confianza" {
  statement {
    sid     = "GitHubActionsOIDC"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.proveedor_oidc_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # StringEquals, nunca StringLike con comodines: solo esos entornos de ese repo.
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = local.sujetos
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = var.nombre
  path                 = var.ruta
  description          = var.descripcion
  assume_role_policy   = data.aws_iam_policy_document.confianza.json
  max_session_duration = var.duracion_maxima_sesion
  permissions_boundary = var.limite_permisos_arn
  tags                 = var.etiquetas
}

# --- Permisos ---------------------------------------------------------------------------------

# Perfil «despliegue de frontend»: subir el build a los buckets e invalidar sus distribuciones
# (salidas `bucket_arn` y `distribucion_arn` del módulo aws-frontend). Lo que usa deploy-frontend.yml.
data "aws_iam_policy_document" "despliegue_frontend" {
  count = var.despliegue_frontend == null ? 0 : 1

  statement {
    sid       = "ListarBuckets"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = var.despliegue_frontend.buckets_arn
  }

  statement {
    sid     = "ObjetosDelBuild"
    actions = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [
      for arn in var.despliegue_frontend.buckets_arn : "${arn}/*"
    ]
  }

  statement {
    sid       = "InvalidarCache"
    actions   = ["cloudfront:CreateInvalidation", "cloudfront:GetInvalidation", "cloudfront:ListInvalidations"]
    resources = var.despliegue_frontend.distribuciones_arn
  }
}

resource "aws_iam_role_policy" "despliegue_frontend" {
  count = var.despliegue_frontend == null ? 0 : 1

  name   = "despliegue-frontend"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.despliegue_frontend[0].json
}

resource "aws_iam_role_policy" "en_linea" {
  for_each = var.politicas_en_linea

  name   = each.key
  role   = aws_iam_role.this.id
  policy = each.value
}

resource "aws_iam_role_policy_attachment" "gestionadas" {
  for_each = var.politicas_gestionadas

  role       = aws_iam_role.this.name
  policy_arn = each.value
}
