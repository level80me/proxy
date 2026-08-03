# Level80 Local Proxy

## Cross-project context

Перед изменением proxy прочитай только `../bmad-docs/project-context.md`, затем `proxy.md`. `environment-and-domains.md` нужен для hosts/ports, troubleshooting — только при диагностике Studio.

`proxy` отвечает за локальный HTTPS, certificates и domain routing. При изменении hosts, ports, certificate modes или Root CA обнови docs и запусти из `../bmad-docs` `make docs-report` и `make docs-check`.
