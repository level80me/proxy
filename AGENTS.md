# Level80 Local Proxy

## Cross-project context

Before changing the proxy, read only `../bmad-docs/project-context.md`, then open `proxy.md`. Use `environment-and-domains.md` for hosts/ports and troubleshooting only when diagnosing Studio.

`proxy` owns local HTTPS, certificates, and domain routing. When changing hosts, ports, certificate modes, or the Root CA, update the docs and run `make docs-report` and `make docs-check` from `../bmad-docs`.
