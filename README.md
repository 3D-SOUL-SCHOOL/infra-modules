# infra-modules

Módulos de OpenTofu para la infraestructura de los tenants que genera el orquestador de 3D Soul.
Solo AWS y Supabase (G3): lo de GitHub lo hace el orquestador con Octokit (G2).

Los usa la configuración raíz de cada repo `tenant-<slug>` (`infra/`), que se aplica desde
GitHub Actions con el rol OIDC de la cuenta del cliente (D6) y el token de su organización de
Supabase.

## Módulos

| Módulo | Qué crea |
|---|---|
| [`supabase-project`](modules/supabase-project/README.md) | Proyecto de Supabase de un entorno, con contraseña generada y claves de API. |
| [`aws-frontend`](modules/aws-frontend/README.md) | Bucket S3 privado + CloudFront (OAC) + certificado ACM opcional. Devuelve los registros DNS sin crearlos (D8). |
| [`aws-oidc-role`](modules/aws-oidc-role/README.md) | Rol IAM para GitHub Actions por OIDC, limitado a entornos de un repo. No crea el proveedor OIDC ni el rol base (D6). |

## Uso

Se referencian por Git con una versión fija:

```hcl
module "frontend_admin" {
  source = "git::https://github.com/3D-SOUL-SCHOOL/infra-modules.git//modules/aws-frontend?ref=v1.0.0"
  # …
}
```

El repo es privado: el workflow que ejecuta `tofu init` necesita un token con lectura de este
repo (p. ej. configurando `git config --global url."https://x-access-token:${TOKEN}@github.com/".insteadOf "https://github.com/"`).

Los módulos fijan solo la versión mayor de cada proveedor; la versión exacta la fija el
`.terraform.lock.hcl` de la configuración raíz, que es la que se versiona.

## Desarrollo

Requisitos: OpenTofu ≥ 1.10, TFLint 0.66 y Trivy.

```sh
tofu fmt -check -recursive

for m in modules/*/; do
  (cd "$m" && tofu init -backend=false && tofu validate && tofu test)
  tflint --chdir "$m" --config "$PWD/.tflint.hcl"
done

trivy config .
```

Las pruebas están en `modules/<m>/tests/*.tftest.hcl` y no tocan AWS ni Supabase: usan
`mock_provider` o, en `aws-oidc-role`, el proveedor de AWS sin credenciales y solo `plan`, para
comprobar el JSON real de las políticas (`aws_iam_policy_document` se calcula en local) y
sustituir con `override_data` el único data source que llamaría a AWS.

La CI (`.github/workflows/ci.yml`) ejecuta lo mismo en cada PR y en `main`. Las excepciones de
Trivy van en el código con `trivy:ignore:<ID>` y su motivo.

## Convenciones

- Nombres de variables, salidas y comentarios en español; recursos principales como `this`.
- Toda variable lleva tipo, descripción y, si aplica, validación. Ojo con `coalesce()`: se salta
  también las cadenas vacías, así que no sirve para tratar `null` en validaciones.
- Nada de secretos en el repo ni `*.tfvars` versionados.
