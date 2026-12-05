# supabase-project

Crea el proyecto de Supabase de **un entorno** de un tenant (`staging` o `production`) en la
organización de Supabase del cliente (D5, D7) y devuelve su URL, su referencia y sus claves.
Todas las apps del tenant comparten ese proyecto (un Auth común) y cada una usa su propio esquema
(A4).

La contraseña del usuario `postgres` se genera aquí (`random_password`) y no pasa por ninguna
persona. La API de Supabase no la devuelve, así que si se rota desde el panel de Supabase el
módulo no intenta volver a la generada (`ignore_changes`).

## Uso

```hcl
provider "supabase" {
  # Token de acceso de la organización del cliente (D6), desde un secreto del entorno de GitHub:
  # variable de entorno SUPABASE_ACCESS_TOKEN.
}

module "supabase" {
  source = "git::https://github.com/3D-SOUL-SCHOOL/infra-modules.git//modules/supabase-project?ref=v1.0.0"

  organizacion_id = var.supabase_organizacion_id # la Free en staging, la Pro en producción
  nombre          = "acme-staging"
}
```

## Variables

| Nombre | Tipo | Por defecto | Descripción |
|---|---|---|---|
| `organizacion_id` | `string` | — | ID (slug) de la organización de Supabase del cliente. Cada entorno pasa la suya. |
| `nombre` | `string` | — | Nombre del proyecto: `<slug-del-tenant>-<entorno>`. |
| `region` | `string` | `"eu-west-1"` | Región del proyecto (D4). |
| `tamano_instancia` | `string` | `null` | Tamaño de cómputo (`micro`, `small`…). `null` deja el de Supabase; cambiarlo cuesta dinero al cliente. |
| `longitud_contrasena` | `number` | `40` | Longitud de la contraseña de `postgres` (24–128). |

## Salidas

| Nombre | Sensible | Descripción |
|---|---|---|
| `ref` | no | Referencia del proyecto (`supabase link --project-ref`). |
| `nombre` | no | Nombre del proyecto. |
| `region` | no | Región. |
| `url_api` | no | `https://<ref>.supabase.co` (`SUPABASE_URL` de las apps). |
| `host_base_datos` | no | `db.<ref>.supabase.co` (puerto 5432). |
| `contrasena_base_datos` | sí | Contraseña de `postgres`; va a un secreto del entorno de GitHub. |
| `clave_publicable` | sí | `sb_publishable_…` para el frontend (el proveedor la marca sensible). |
| `clave_anon` | sí | Clave `anon` heredada (JWT). |
| `clave_service_role` | sí | Clave `service_role` heredada. Salta la RLS: solo como secreto. |

## Proveedores

`supabase/supabase ~> 1.11` y `hashicorp/random ~> 3.9`. La versión exacta la fija el
`.terraform.lock.hcl` de la configuración raíz (`tenant-<slug>/infra`).
