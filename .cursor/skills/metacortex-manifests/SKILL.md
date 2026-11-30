---
name: metacortex-manifests
description: Aplica o padrão de manifests da Metacortex (wiki de Segurança & Compliance) ao gerar ou revisar Deployment, Service, Job, CronJob, ConfigMap e Secret para clusters do parque. Use quando o usuário pedir manifesto Kubernetes da casa, Construct, Loom, nyx, orion, helio, kube-news, fake-shop, encontros-tech, ou revisão contra obrigatório/recomendado/proibido.
---

# Padrão de Manifests da Metacortex

Skill nascida do fluxo executado em `tickets/01-skill-manifests/` sobre o [kube-news](https://github.com/KubeDev/kube-news). Não invente o que o código não mostra.

Padrão completo: [padrao.md](padrao.md).

## Linguagem da casa

- **obrigatório** — a revisão barra sem discussão
- **recomendado** — falta exige justificativa no PR
- **proibido** — sem exceção para workload de cliente

Não recitar o Bloco 4 na resposta. Usar o vocabulário certo (port vs targetPort, Endpoints, probes).

## Fluxo

Copie e acompanhe:

```
- [ ] 1. Ler o código da aplicação (porta, probes, env, escrita em disco, apiserver)
- [ ] 2. Preencher a ficha — só fatos. Digest, path de probe, secret, time e porta que não estão no repo não entram
- [ ] 3. Gerar o YAML (SA, ConfigMap, Deployment, Service, PDB em prod)
- [ ] 4. Rodar scripts/verificar.rb
- [ ] 5. Listar residual (não vira regra, não se inventa no YAML)
```

### 1. Ficha, não palpite

Os três workloads do parque **não versionam manifests**. Porta, probe, banco e credencial saem do código:

| App | Cliente | O que o código mostra |
|-----|---------|------------------------|
| kube-news | nyx | Express `listen(8080)`; `/health` e `/ready` distintos, nenhum consulta banco; env `DB_*` |
| fake-shop | orion | gunicorn :5000; PostgreSQL; migração no start; **nenhum endpoint de saúde** |
| encontros-tech | helio | Flask + PostgreSQL — ler o repo, não copiar a tabela acima |

Se a app **não expõe** probe, **pare**. 2.2 é obrigatório e o path tem que existir. Não invente `/health` que devolve 404. O achado é: a aplicação precisa do endpoint antes do manifesto aterrissar.

Não copie senha, connection string ou token do README/código para o YAML, ConfigMap ou comentário.

### 2. Identidade

- Nome kebab-case. Namespace `<cliente>-<ambiente>` com `dev|stg|prod`. Fora disso o Construct não cria o namespace.
- Todo objeto carrega os quatro rótulos `app.kubernetes.io/{name,instance,part-of,managed-by}`. `app:` sozinho não atende.
- Seletor do Service, `matchLabels` do Deployment e do PDB **idênticos** aos labels do pod.
- Container com o nome do componente, não `app` / `main` / `container`.
- `metacortex.io/owner` quando o time for fato. Runbook só com URL real.

### 3. Resiliência e segurança

- requests e limits de CPU e memória em todo container
- probes **distintas**, nos paths da ficha; nunca as duas no mesmo endpoint que checa banco
- prod: `replicas >= 2`; RollingUpdate `maxUnavailable: 0`, `maxSurge: 1`; PDB `minAvailable: 1`
- imagem só `registry.metacortex.io/...` com tag imutável (versão do projeto ou a que o Loom publicou). Sem `:latest`, sem Docker Hub
- `securityContext` do wiki + `emptyDir` no caminho de escrita (`/tmp` para Node/Python se a raiz é só leitura)
- Secret por `secretKeyRef` / `envFrom.secretRef`. Não crie Secret com `data`/`stringData` no Git
- `automountServiceAccountToken: false` no Pod **e** no objeto ServiceAccount quando a app não fala com a API
- SA dedicada é um objeto no YAML, não só o campo `serviceAccountName`
- `hostNetwork`, `hostPID`, `privileged` proibidos em workload de cliente
- Service de cliente: `ClusterIP` (ou NodePort na borda). Não `LoadBalancer`
- `port` do Service e `targetPort` do container seguem a ficha — não assuma que são iguais

### 4. Verificar

Execute, não reescreva:

```bash
ruby .cursor/skills/metacortex-manifests/scripts/verificar.rb caminho/do/manifesto.yaml
```

Proibido ou obrigatório → a entrega não sobe. Recomendado → justifica no PR. Residual (digest ausente, consumo não observado, Secret/Postgres provisionados fora) vai para a seção de riscos, não para o YAML.

## Saída

```
# Manifesto — <cliente>-<ambiente> (<app>)

## Fatos (código)
- ...

## Manifesto
```yaml
# documentos separados por ---
```

## Verificação
- proibido / obrigatório / recomendado

## Residual
- ...
```

## Exemplo já executado

`tickets/01-skill-manifests/` — kube-news em `nyx-prod`: `/ready` + `/health` do `system-life.js`, `DB_PASSWORD` por Secret, tag `1.0.0` do `package.json`, emptyDir em `/tmp`.
