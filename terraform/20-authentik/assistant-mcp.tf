# assistant-mcp: 모바일/웹 Claude 의 커스텀 커넥터가 쓰는 OAuth2 클라이언트.
# MCP 서버(kubernetes/apps/assistant/deployment.yaml)는 여기서 발급한 액세스 토큰(JWT)을 검증만 하는 리소스 서버다.
#
# Claude 는 인터넷에서 로그인하므로 이 프로바이더는 공개 호스트 login.<domain> 으로만 쓴다 (Cloudflare Tunnel,
# kubernetes/infrastructure/cloudflared/config.yaml 이 로그인에 필요한 경로만 연다). auth.<domain> 은 계속 Tailscale 전용.
# Authentik 은 issuer 를 요청이 들어온 호스트로 만드므로 토큰의 iss 는 https://login.<domain>/application/o/assistant-mcp/ 이다.
#
# Claude 커넥터 설정 (claude.ai → Settings → Connectors → Add custom connector):
#   URL: https://assistant.<domain>/mcp,  Advanced settings: Client ID = assistant-mcp,
#   Client Secret = sops -d kubernetes/apps/assistant/assistant-secrets.sops.yaml 의 OIDC_CLIENT_SECRET
data "sops_file" "assistant" {
  source_file = "${path.module}/../../kubernetes/apps/assistant/assistant-secrets.sops.yaml"
}

locals {
  assistant_scopes = toset([
    "spending:read", "spending:write",
    "diary:read", "diary:write",
    "workouts:read", "workouts:write",
    "schedules:read", "schedules:write",
  ])
}

# MCP 서버가 요구하는 스코프. 클레임을 추가하지 않고, 토큰의 scope 클레임에 이름만 들어가게 한다.
resource "authentik_property_mapping_provider_scope" "assistant" {
  for_each   = local.assistant_scopes
  name       = "assistant-mcp: ${each.key}"
  scope_name = each.key
  expression = "return {}"
}

resource "authentik_provider_oauth2" "assistant" {
  name               = "assistant-mcp"
  client_id          = "assistant-mcp"
  client_type        = "confidential"
  client_secret      = data.sops_file.assistant.data["stringData.OIDC_CLIENT_SECRET"]
  authorization_flow = data.authentik_flow.authorization.id
  invalidation_flow  = data.authentik_flow.invalidation.id
  property_mappings = concat(
    data.authentik_property_mapping_provider_scope.oidc.ids,
    [for m in authentik_property_mapping_provider_scope.assistant : m.id],
  )
  signing_key = data.authentik_certificate_key_pair.signing.id
  grant_types = ["authorization_code", "refresh_token"]

  allowed_redirect_uris = [
    { matching_mode = "strict", url = "https://claude.ai/api/mcp/auth_callback", redirect_uri_type = "authorization" },
  ]
}

resource "authentik_application" "assistant" {
  name              = "Assistant MCP"
  slug              = "assistant-mcp"
  protocol_provider = authentik_provider_oauth2.assistant.id
  meta_launch_url   = "blank://blank" # 브라우저로 여는 앱이 아니라 사용자 화면에 띄우지 않는다
  meta_description  = "Claude 커넥터 (지출, 일기, 운동, 일정)"
}

# 바인딩이 없는 앱은 모든 사용자에게 열린다. admins 그룹만 로그인할 수 있게 묶는다.
resource "authentik_policy_binding" "assistant_admins" {
  target = authentik_application.assistant.uuid
  group  = authentik_group.admins.id
  order  = 0
}
