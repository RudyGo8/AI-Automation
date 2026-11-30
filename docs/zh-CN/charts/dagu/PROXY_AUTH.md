# 代理认证

代理认证允许认证型反向代理建立 Dagu 浏览器会话。Dagu 仅在 `GET /proxy-login` 上信任配置的身份请求头；将同样的请求头发送到 API、Webhook、健康检查、静态文件或其他路由不会通过这些请求的认证。

仅当访问 Dagu UI 服务的每条路径都经过认证型代理时，该特性才是安全的。能直接访问 UI 的客户端可以自行选择身份请求头并冒充用户。

Dagu 的内置隧道必须保持禁用，因为它会创建一条不经过认证型代理的独立入口路径。Dagu 在启动时会拒绝这种组合。

## 前置条件

- 内置认证已通过本地应急管理员完成初始化。
- 有效许可证包含 SSO。
- 恰好运行一个 UI 副本。启用代理认证时，Helm Chart 会拒绝其他副本数，并使用 `Recreate` 升级策略避免新旧 UI Pod 重叠。
- 代理提供稳定、唯一且不会被重新分配的用户标识符。更改用户请求头的含义可能创建另一个账号或复用旧账号。
- 网络策略、防火墙规则和服务暴露方式阻止对 UI 的直接访问。

启用该集成之前，请备份用户存储。使用 Chart 默认值时，它存储在共享卷上的 `/data/users` 下。

## Dagu 配置

以下 Helm values 可启用该集成：

```yaml
ui:
  replicas: 1

auth:
  mode: builtin
  proxy:
    enabled: true
    source: corporate-sso
    buttonLabel: Continue with Corporate SSO
    headers:
      user: X-Auth-Request-User
      groups: X-Auth-Request-Groups
    autoSignup: true
    roleMapping:
      defaultRole: viewer
      defaultWorkspaceAccess: none
      # Optional strict mode: reject identities that match no mapping.
      requireMapping: true
      skipOrgRoleSync: false
      groupMappings:
        dagu-admins: admin
      workspaceMappings:
        payments-team:
          - workspace: payments
            role: developer
```

等价的 Dagu YAML 在 `auth.proxy` 下使用蛇形命名的嵌套键。可选的 `source` 是身份命名空间，默认值为空字符串。更改它会使相同的用户请求头值解析为不同的账号；日常的代理升级中不要更改它。配置任一映射时，必须提供组请求头。组匹配区分大小写。

对于非 Helm 部署，这些标量设置也可以作为环境变量使用：

```text
DAGU_AUTH_PROXY_ENABLED
DAGU_AUTH_PROXY_SOURCE
DAGU_AUTH_PROXY_BUTTON_LABEL
DAGU_AUTH_PROXY_HEADERS_USER
DAGU_AUTH_PROXY_HEADERS_GROUPS
DAGU_AUTH_PROXY_AUTO_SIGNUP
DAGU_AUTH_PROXY_DEFAULT_ROLE
DAGU_AUTH_PROXY_DEFAULT_WORKSPACE_ACCESS
DAGU_AUTH_PROXY_REQUIRE_MAPPING
DAGU_AUTH_PROXY_SKIP_ORG_ROLE_SYNC
```

`DAGU_AUTH_PROXY_REQUIRE_MAPPING` 默认为 `false`。仅当必须拒绝没有匹配全局或工作区映射的身份时，才将其设为 `true`。

`DAGU_AUTH_PROXY_GROUP_MAPPINGS` 和 `DAGU_AUTH_PROXY_WORKSPACE_MAPPINGS` 接受与 YAML 映射值对应的 JSON 对象。无效的 JSON 或多余内容会阻止服务器启动。Helm 部署必须使用上面的 `auth.proxy` values；Chart 会拒绝 `extraEnv` 中的 `DAGU_AUTH_PROXY_*` 条目，以免绕过其副本数和滚动保护措施。

当 `skipOrgRoleSync` 为 false 时，每次代理登录都会用当前映射结果替换用户的角色和工作区访问权限。通过 API 进行的修改仍然可行，但可能被下一次登录覆盖。当它为 true 时，Dagu 会保留现有的角色和工作区访问权限，包括手动修改。当 `requireMapping` 为 true 时，即使跳过同步，每次登录仍会检查当前的代理组。新用户在账号创建时始终会获得当前映射。

在默认的 `requireMapping: false` 下，`defaultWorkspaceAccess: none` 使未匹配用户得不到任何具名工作区授权，但其全局 `viewer` 角色仍允许查看无标签 DAG 及其日志。只有显式设置 `requireMapping: true` 才会拒绝没有任何匹配全局或工作区映射的用户。当代理认证和 `requireMapping` 同时启用时，Chart 要求至少配置一个映射。

## 代理约定

对于发送给 Dagu 的请求，认证型代理必须：

1. 移除客户端提供的身份请求头。
2. 对请求进行认证。
3. 使用已认证的会话数据设置或覆盖配置的用户与组请求头。
4. 将请求转发到私有的 Dagu UI 服务。

用户值是一个不透明的身份键。Dagu 不会将其关联到已有的用户名、电子邮件地址或 OIDC 账号。组值为 CSV 格式，支持带引号的字段。

不要将 `Authorization`、`Cookie`、`Host`、转发、路由或租户选择相关的请求头用作身份请求头。不要在代理中记录身份请求头。Dagu 会在请求日志中隐去其配置的身份请求头。

## oauth2-proxy 与 ingress-nginx

oauth2-proxy 的 [`--set-xauthrequest`](https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview/) 选项会从其认证端点返回 `X-Auth-Request-User` 和 `X-Auth-Request-Groups`。至少按以下内容配置 oauth2-proxy：

```yaml
extraArgs:
  reverse-proxy: "true"
  trusted-proxy-ip: "<ingress-controller IP or CIDR>"
  set-xauthrequest: "true"
  oidc-groups-claim: groups
```

具体的提供商、Cookie、重定向 URL 和客户端密钥设置因部署而异。将 `trusted-proxy-ip` 选项限定到能访问 oauth2-proxy 的 Ingress 控制器；否则 reverse-proxy 模式出于向后兼容会信任来自任何来源的转发请求头。使用已部署的 oauth2-proxy Chart 版本支持的参数语法配置每个必需的 Ingress 控制器 CIDR。通过同一个公共主机名暴露 oauth2-proxy 的 `/oauth2/start` 和回调路由。

参照 ingress-nginx 的[外部认证模式](https://kubernetes.github.io/ingress-nginx/examples/auth/oauth-external-auth/)，保护 Dagu 的 Ingress 并只复制这两个已认证的响应头：

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: dagu
  namespace: dagu
  annotations:
    nginx.ingress.kubernetes.io/auth-url: "http://oauth2-proxy.auth.svc.cluster.local/oauth2/auth"
    nginx.ingress.kubernetes.io/auth-signin: "https://$host/oauth2/start?rd=$escaped_request_uri"
    nginx.ingress.kubernetes.io/auth-response-headers: "X-Auth-Request-User,X-Auth-Request-Groups"
spec:
  ingressClassName: nginx
  rules:
    - host: dagu.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: dagu-ui
                port:
                  number: 8080
```

请针对已部署的 ingress-nginx 版本确认：即使认证响应省略了某个值，认证响应头也会覆盖客户端的请求头。只有下面的负向测试全部通过，代理配置才算完成。

## 网络隔离

[`examples/proxy-network-policy.yaml`](../../../../charts/dagu/examples/proxy-network-policy.yaml) 是一个起点。在上面的 ingress-nginx 外部认证拓扑中，ingress-nginx 在查询 oauth2-proxy 之后转发应用请求，因此该策略必须允许 Ingress 控制器而不是 oauth2-proxy。应用之前请修改其中的发布、命名空间和 Ingress 控制器标签，并为控制器命名空间打上 `dagu.sh/proxy-ingress=true` 标签。该示例刻意不由 Chart 安装，因为无法安全推断 Ingress 与监控拓扑。

```bash
kubectl label namespace ingress-nginx dagu.sh/proxy-ingress=true
kubectl apply -f charts/dagu/examples/proxy-network-policy.yaml
```

保持 UI Service 为 `ClusterIP`。不要添加绕过认证的公共 `LoadBalancer`、`NodePort`、备用 Ingress 或服务网格路由。启用该特性期间，不要使用 `kubectl port-forward` 进行常规访问。请与集群的 CNI 一起确认该策略；host-network 代理可能需要节点级防火墙规则而不是 Pod 选择器。

上线前请验证两个边界：

```bash
# A forged identity must be rejected by the proxy or overwritten with the
# identity of the authenticated browser session.
curl -i https://dagu.example.com/proxy-login \
  -H 'X-Auth-Request-User: forged-user'

# From an unrelated pod, direct UI access must time out or be denied.
kubectl -n default run dagu-direct-check --rm -i --restart=Never \
  --image=curlimages/curl -- \
  curl --connect-timeout 5 http://dagu-ui.dagu.svc.cluster.local:8080/api/v1/health
```

在广泛暴露该服务之前，还应验证有效的浏览器登录、组映射、严格模式下无匹配时的拒绝，以及已禁用账号。

启用代理认证时，Chart 升级会短暂中断 UI，因为旧 UI Pod 会在其替代者启动之前停止。独立模式对其单个由 PVC 支撑的 Pod 本来就使用相同的 `Recreate` 策略；分布式模式下调度器、协调器和 Worker 的策略保持不变。

## 账号生命周期与恢复

- 代理用户没有 Dagu 密码。对他们而言，密码登录、修改密码和管理员重置均不可用。
- 禁用用户在下次请求校验当前 JWT 时生效。映射变更在下次代理登录时生效。
- 删除用户后，若 `autoSignup` 为 true，同一身份可以再次被创建。若要持久地拒绝访问，请禁用该用户。
- 保留本地应急管理员，并通过受网络限制的运维路径定期测试。该路径必须剥离身份请求头并拒绝 `/proxy-login`；它只用于本地密码恢复。

若要回滚，请先移除 `auth.proxy`，为本地管理员恢复安全的访问路径，然后部署较早的 Dagu 版本。请保留用户存储的备份：较早的二进制文件在更新这些用户记录时可能不会保留代理身份元数据。
