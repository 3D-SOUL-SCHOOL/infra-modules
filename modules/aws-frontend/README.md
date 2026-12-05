# aws-frontend

Frontend estático de una app del tenant en la cuenta AWS del cliente: bucket S3 privado,
distribución de CloudFront con OAC (solo CloudFront lee el bucket), cabeceras de seguridad,
función de fallback para SPA y, si la app tiene dominio, certificado de ACM en `us-east-1`
(CloudFront lo exige, D4). Es el mismo patrón que el panel del orquestador.

**El módulo no crea registros DNS** (D8, P6). Los devuelve en la salida `registros_dns` y los crea
la acción `dns` de `deploy-workflows` con la API del proveedor DNS del cliente.

## Alta del dominio en dos pasos

ACM no emite el certificado hasta que existe su CNAME de validación, y CloudFront no acepta un
alias con un certificado sin emitir. Por eso:

1. **Paso 1** — `dominio = "admin.acme.com"`, `certificado_validado = false` (por defecto).
   Se pide el certificado; la distribución responde solo en `*.cloudfront.net`.
   `registros_dns` da los dos CNAME (validación de ACM y subdominio → CloudFront) y la acción
   `dns` los crea.
2. **Paso 2** — cuando `estado_certificado = "ISSUED"`, se aplica con
   `certificado_validado = true`. `tofu apply` espera la validación (`espera_validacion`, 15 min
   por defecto), y la distribución pasa a usar el dominio con TLS 1.2 como mínimo.

Los dos CNAME se dejan puestos: el de validación sirve para que ACM renueve solo.

Sin dominio (`dominio = null`) la app se sirve en `*.cloudfront.net` y `registros_dns` va vacía.

## Uso

```hcl
provider "aws" {
  region = "eu-west-1"
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

module "frontend_admin" {
  source = "git::https://github.com/3D-SOUL-SCHOOL/infra-modules.git//modules/aws-frontend?ref=v1.0.0"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  nombre               = "acme-admin-staging"
  dominio              = "admin-staging.acme.com"
  certificado_validado = false # true en el paso 2
}
```

`bucket` y `distribucion_id` van a `apps/<app>/app.json` (G5) para `deploy-frontend.yml`, y
`bucket_arn` y `distribucion_arn` al perfil `despliegue_frontend` de `aws-oidc-role`.

## Variables

| Nombre | Tipo | Por defecto | Descripción |
|---|---|---|---|
| `nombre` | `string` | — | Nombre del bucket y prefijo del resto: `<slug>-<app>-<entorno>` (3–59 caracteres). Los buckets son globales: si está cogido, añade un sufijo. |
| `descripcion` | `string` | `"Frontend gestionado por el orquestador de 3D Soul"` | Comentario de la distribución (≤ 128). |
| `dominio` | `string` | `null` | Dominio de la app (A1). `null` para servir solo en `*.cloudfront.net`. |
| `certificado_validado` | `bool` | `false` | Paso 2 del alta del dominio. Exige `dominio`. |
| `espera_validacion` | `string` | `"15m"` | Cuánto espera `apply` a la emisión del certificado en el paso 2. |
| `spa` | `bool` | `true` | Las rutas sin extensión sirven `/index.html`. |
| `politica_csp` | `string` | `null` | Cabecera `Content-Security-Policy`. `null` para no enviarla; no admite cadena vacía. |
| `clase_precio` | `string` | `"PriceClass_100"` | Clase de precio de CloudFront. |
| `dias_versiones_antiguas` | `number` | `30` | Días que se guardan las versiones sustituidas de cada fichero. |
| `forzar_destruccion` | `bool` | `false` | Permite borrar el bucket con ficheros (bajas). |
| `etiquetas` | `map(string)` | `{}` | Etiquetas extra (se suman a las `default_tags`). |

## Salidas

| Nombre | Descripción |
|---|---|
| `bucket` | Bucket donde el despliegue sube el build. |
| `bucket_arn` | ARN del bucket. |
| `distribucion_id` | ID de la distribución (invalidar caché). |
| `distribucion_arn` | ARN de la distribución. |
| `dominio_cloudfront` | Dominio `*.cloudfront.net`. |
| `zona_cloudfront` | Zona alojada de CloudFront (para un ALIAS de Route 53). |
| `certificado_arn` | ARN del certificado, o `null` sin dominio. |
| `estado_certificado` | `PENDING_VALIDATION` → `ISSUED`; `null` sin dominio. |
| `registros_dns` | Lista de `{ motivo, tipo, nombre, valor }` (FQDN con punto final) que crea la acción `dns`. |
| `url` | URL pública (la de CloudFront hasta el paso 2). |

## Decisiones de seguridad aceptadas

Marcadas con `trivy:ignore` y su motivo en el código:

- Sin access logs de S3 ni de CloudFront ni WAF: coste fijo para el cliente en SPA estáticas cuyos
  datos protege Supabase con RLS. Se revisa en F6.
- SSE-S3 y no KMS propia: el contenido se publica por CloudFront.
- TLSv1 mínimo solo mientras se usa el certificado por defecto de CloudFront (antes del paso 2).

## Proveedores

`hashicorp/aws ~> 6.0`, con el alias `aws.us_east_1` obligatorio.
