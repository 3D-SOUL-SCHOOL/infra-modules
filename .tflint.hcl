# Configuración de TFLint (copiada de orquestador/infra/.tflint.hcl y adaptada a módulos).
# Se ejecuta por módulo: `tflint --chdir modules/<m> --config "$PWD/.tflint.hcl"`.

config {
  call_module_type = "local"
}

# `preset = "all"` y no "recommended": en un módulo reutilizable también importa que cada
# variable y salida tenga tipo y descripción y que los nombres sigan la convención.
plugin "terraform" {
  enabled = true
  preset  = "all"
}

plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}
