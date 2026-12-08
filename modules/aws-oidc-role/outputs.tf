output "arn" {
  description = "ARN del rol: el `role-to-assume` de `aws-actions/configure-aws-credentials` en el workflow."
  value       = aws_iam_role.this.arn
}

output "nombre" {
  description = "Nombre del rol."
  value       = aws_iam_role.this.name
}

output "sujetos" {
  description = "Valores exactos del claim `sub` que acepta la confianza del rol."
  value       = local.sujetos
}
