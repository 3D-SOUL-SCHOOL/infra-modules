output "ref" {
  description = "Referencia (ID) del proyecto, la que usan la CLI (`supabase link --project-ref`) y la API."
  value       = supabase_project.this.id
}

output "nombre" {
  description = "Nombre del proyecto en Supabase."
  value       = supabase_project.this.name
}

output "region" {
  description = "Región del proyecto."
  value       = supabase_project.this.region
}

output "url_api" {
  description = "URL de la API del proyecto (`SUPABASE_URL` de las apps)."
  value       = "https://${supabase_project.this.id}.supabase.co"
}

output "host_base_datos" {
  description = "Host de conexión directa a Postgres (puerto 5432, usuario `postgres`)."
  value       = "db.${supabase_project.this.id}.supabase.co"
}

output "contrasena_base_datos" {
  description = "Contraseña del usuario `postgres`. Sensible: va a un secreto del entorno de GitHub, nunca a logs."
  value       = random_password.base_datos.result
  sensitive   = true
}

output "clave_publicable" {
  description = "Clave publicable (`sb_publishable_…`) para el frontend. El proveedor la marca como sensible aunque se publica en el build."
  value       = data.supabase_apikeys.this.publishable_key
  sensitive   = true
}

output "clave_anon" {
  description = "Clave `anon` heredada (JWT), para apps que aún no usan la clave publicable."
  value       = data.supabase_apikeys.this.anon_key
  sensitive   = true
}

output "clave_service_role" {
  description = "Clave `service_role` heredada. Salta la RLS: solo para Edge Functions y workflows, como secreto."
  value       = data.supabase_apikeys.this.service_role_key
  sensitive   = true
}
