output "argocd_oidc_issuer" {
  description = "Argo CD oidc.config 의 issuer"
  value       = "https://${var.authentik_host}/application/o/${authentik_application.argocd.slug}/"
}

output "assistant_oidc_issuer" {
  description = "assistant-mcp 의 OIDC_ISSUER. 공개 호스트(login) 기준이다"
  value       = "https://login.${var.domain}/application/o/${authentik_application.assistant.slug}/"
}
