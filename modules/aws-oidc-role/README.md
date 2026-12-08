# aws-oidc-role

Rol IAM de alcance mínimo que asume GitHub Actions por OIDC (G10) desde **uno o varios entornos
de GitHub de un repo concreto**, con los permisos justos para una tarea (por ahora, el perfil
`despliegue_frontend`).

## Qué no hace (D6)

No crea el proveedor OIDC de GitHub ni el rol base de la cuenta del cliente: los crea el enlace
de CloudFormation del alta. Este módulo se aplica después, con ese rol base, y añade roles más
pequeños para tareas concretas, de modo que los despliegues no usen el rol base con permisos de
administración de infraestructura.

Por eso el rol base necesita permisos IAM para crear y gestionar roles (`iam:CreateRole`,
`iam:PutRolePolicy`, `iam:AttachRolePolicy`, `iam:TagRole`…). Se pueden acotar con:

- `ruta` — p. ej. `/orquestador/`, y en el rol base `Resource = arn:aws:iam::<cuenta>:role/orquestador/*`.
- `limite_permisos_arn` — un permissions boundary que el rol base exija
  (`iam:PermissionsBoundary`) al crear roles.

## Confianza

`StringEquals` (nunca `StringLike` con comodines) sobre:

- `token.actions.githubusercontent.com:aud = sts.amazonaws.com`
- `token.actions.githubusercontent.com:sub = <prefijo_sub>:environment:<entorno>` por cada
  entorno de `entornos_github`.

`prefijo_sub` por defecto es el clásico `repo:<org>/<repo>`. Si el repo usa el **sub inmutable**
(con IDs de organización y repo, como `orquestador`: `repo:3D-SOUL-SCHOOL@347403511/orquestador@1433389579`),
hay que pasarlo; se consulta con:

```sh
gh api repos/<org>/<repo>/actions/oidc/customization/sub
```

Lo normal es un rol por entorno (`staging` o `production`, G5).

## Uso

```hcl
module "rol_despliegue_frontend" {
  source = "git::https://github.com/3D-SOUL-SCHOOL/infra-modules.git//modules/aws-oidc-role?ref=v1.0.0"

  nombre          = "acme-despliegue-frontend-staging"
  repositorio     = "3D-SOUL-SCHOOL/tenant-acme"
  entornos_github = ["staging"]
  ruta            = "/orquestador/"

  despliegue_frontend = {
    buckets_arn        = [module.frontend_admin.bucket_arn]
    distribuciones_arn = [module.frontend_admin.distribucion_arn]
  }
}
```

En el workflow, `module.rol_despliegue_frontend.arn` es el `role-to-assume` de
`aws-actions/configure-aws-credentials`.

## Variables

| Nombre | Tipo | Por defecto | Descripción |
|---|---|---|---|
| `nombre` | `string` | — | Nombre del rol: `<slug>-<proposito>-<entorno>`. |
| `descripcion` | `string` | `"Rol de GitHub Actions (OIDC) gestionado por el orquestador de 3D Soul"` | Descripción del rol. |
| `repositorio` | `string` | — | Repo que puede asumirlo, `<org>/<repo>`. |
| `prefijo_sub` | `string` | `null` | Prefijo exacto del claim `sub` (sub inmutable). `null` usa `repo:<org>/<repo>`. Sin comodines. |
| `entornos_github` | `list(string)` | — | Entornos de GitHub que pueden asumirlo (al menos uno). |
| `proveedor_oidc_arn` | `string` | `null` | ARN del proveedor OIDC de GitHub. `null` lo busca por su URL. |
| `despliegue_frontend` | `object({ buckets_arn, distribuciones_arn })` | `null` | Perfil: subir/borrar objetos en esos buckets e invalidar esas distribuciones. |
| `politicas_en_linea` | `map(string)` | `{}` | Políticas en línea extra: nombre → JSON. |
| `politicas_gestionadas` | `map(string)` | `{}` | Políticas gestionadas: clave → ARN. |
| `limite_permisos_arn` | `string` | `null` | Permissions boundary del rol. |
| `ruta` | `string` | `"/"` | Ruta IAM del rol. |
| `duracion_maxima_sesion` | `number` | `3600` | Duración máxima de la sesión (3600–43200 s). |
| `etiquetas` | `map(string)` | `{}` | Etiquetas extra. |

## Salidas

| Nombre | Descripción |
|---|---|
| `arn` | ARN del rol (`role-to-assume`). |
| `nombre` | Nombre del rol. |
| `sujetos` | Valores exactos del claim `sub` que acepta la confianza. |

## Proveedores

`hashicorp/aws ~> 6.0`.
