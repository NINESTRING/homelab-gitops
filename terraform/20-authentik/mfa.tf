# 로그인 MFA 강제. login.<domain> 이 인터넷에 열려 있으므로(assistant-mcp) 비밀번호만으로는 로그인할 수 없게 한다.
# 기본 인증 플로우의 MFA 검증 스테이지(Authentik 이 만든 객체)를 가져와 관리한다.
#
# not_configured_action:
#   deny      MFA 기기가 없는 사용자는 로그인 거부 (지금 값)
#   configure 첫 로그인 때 기기 등록. 비밀번호만 아는 사람이 자기 기기를 먼저 등록할 수 있어 공개 상태에서는 쓰지 않는다
#   skip      Authentik 기본값. MFA 없이 통과
# 잠겼을 때(기기 분실): 여기 값을 "skip" 으로 바꿔 terraform apply (API 토큰은 MFA 와 무관) → 로그인 후 기기 재등록 → 되돌린다.
# 기기 등록/확인: Tailscale 안에서 https://auth.<domain>/if/user/#/settings → MFA Devices.
import {
  to = authentik_stage_authenticator_validate.mfa
  id = "088369b7-fa9e-4283-a5e2-9d609fb0e9d9"
}

resource "authentik_stage_authenticator_validate" "mfa" {
  name                  = "default-authentication-mfa-validation"
  device_classes        = ["static", "totp", "webauthn"]
  not_configured_action = "deny"
}
