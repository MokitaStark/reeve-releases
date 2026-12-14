# Reeve Stateless Push Relay（APNs / FCM 无状态推送中继）

`apps/backend/cmd/reeve-push-relay` 是面向手机锁屏/杀后台离线推送的无状态转发器：

- **零消息正文落盘**：仅在内存中签发 APNs ES256 JWT / FCM OAuth2 Token 并即时转发 `protocol.PushRelayEnvelope`。
- **支持端到端加密信封（E2EE）**：开启节点 `encryptPayload=true` 时，中继只看到设备 Token 与通用唤醒文案（`Reeve 加密通知`），真实标题/深链与参数位于密文 `encryptedPayload` 内。
- **双通道原生直连**：
  - **iOS (APNs HTTP/2)**：自动区分生产（`api.push.apple.com`）与沙盒（`api.sandbox.push.apple.com`），透传 410 `Unregistered`。
  - **Android (FCM HTTP v1)**：通过 Google Service Account JWT 自动换取并缓存 OAuth2 Access Token，高优先级直达 `reeve-alerts` 通知渠道。

## 快速启动

```bash
cp deploy/push-relay/.env.example deploy/push-relay/push-relay.env
# 填入 APNs .p8 与 Firebase Service Account 凭据
docker compose -f deploy/push-relay/docker-compose.yml up -d --build
```

## 节点接入（Reeve Backend / Station）

在桌面端或通过接口 `PUT /api/push/config` 配置：

```json
{
  "enabled": true,
  "relayUrl": "https://push.your-domain.example/v1/push",
  "authToken": "<PUSH_RELAY_AUTH_TOKEN>",
  "encryptPayload": true
}
```

或在环境变量中设置 `REEVE_PUSH_RELAY_URL` 与 `REEVE_PUSH_RELAY_TOKEN`。

> 注意：iOS 正式包启用 APNs 设备令牌注册时，请使用 `REEVE_IOS_APNS=1`（即 `-tags reeve_apns`）搭配含 `aps-environment` entitlement 的正式签名描述文件打包。
