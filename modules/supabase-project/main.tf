# Proyecto de Supabase de un entorno del tenant (staging o production). Un único proyecto por
# entorno: todas las apps comparten su Auth y cada una usa su propio esquema (A4).

# Contraseña de la base de datos generada aquí: no pasa por ninguna persona ni por variables.
# Solo caracteres seguros en una URL de conexión de Postgres.
resource "random_password" "base_datos" {
  length           = var.longitud_contrasena
  special          = true
  override_special = "-_.~"
  min_lower        = 4
  min_upper        = 4
  min_numeric      = 4
  min_special      = 2
}

resource "supabase_project" "this" {
  organization_id   = var.organizacion_id
  name              = var.nombre
  region            = var.region
  database_password = random_password.base_datos.result
  instance_size     = var.tamano_instancia

  lifecycle {
    # La API de Supabase no devuelve la contraseña: si se rota fuera de OpenTofu (panel de
    # Supabase), no se intenta «volver» a la generada ni se recrea el proyecto.
    ignore_changes = [database_password]
  }
}

# Claves de API del proyecto (se leen después de crearlo).
data "supabase_apikeys" "this" {
  project_ref = supabase_project.this.id
}
