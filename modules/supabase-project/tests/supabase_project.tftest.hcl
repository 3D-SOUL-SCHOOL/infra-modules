# Pruebas del módulo supabase-project con proveedores simulados: no tocan Supabase.

mock_provider "supabase" {
  mock_resource "supabase_project" {
    defaults = {
      id = "abcdefghijklmnopqrst"
    }
  }

  mock_data "supabase_apikeys" {
    defaults = {
      publishable_key  = "sb_publishable_prueba"
      anon_key         = "anon-prueba"
      service_role_key = "service-role-prueba"
    }
  }
}

mock_provider "random" {}

variables {
  organizacion_id = "acme-staging-org"
  nombre          = "acme-staging"
}

run "por_defecto" {
  command = apply

  assert {
    condition     = supabase_project.this.region == "eu-west-1" && supabase_project.this.organization_id == "acme-staging-org"
    error_message = "Por defecto eu-west-1, en la organización indicada."
  }

  assert {
    condition     = random_password.base_datos.length == 40 && random_password.base_datos.override_special == "-_.~"
    error_message = "Contraseña de 40 caracteres con especiales seguros en una URL."
  }

  assert {
    condition     = output.url_api == "https://abcdefghijklmnopqrst.supabase.co" && output.host_base_datos == "db.abcdefghijklmnopqrst.supabase.co"
    error_message = "URL de la API y host de Postgres salen de la referencia del proyecto."
  }

  assert {
    condition     = output.ref == "abcdefghijklmnopqrst"
    error_message = "La salida ref es el ID del proyecto."
  }
}

run "tamano_en_produccion" {
  command = plan

  variables {
    tamano_instancia = "small"
  }

  assert {
    condition     = supabase_project.this.instance_size == "small"
    error_message = "El tamaño indicado se pasa al proyecto."
  }
}

run "tamano_no_valido" {
  command = plan

  variables {
    tamano_instancia = "gigante"
  }

  expect_failures = [var.tamano_instancia]
}

run "region_no_valida" {
  command = plan

  variables {
    region = "eu-south-2"
  }

  expect_failures = [var.region]
}

run "contrasena_corta" {
  command = plan

  variables {
    longitud_contrasena = 16
  }

  expect_failures = [var.longitud_contrasena]
}

run "nombre_no_valido" {
  command = plan

  variables {
    nombre = "Acme_Staging"
  }

  expect_failures = [var.nombre]
}
