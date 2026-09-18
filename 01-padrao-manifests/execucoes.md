# Execuções — 01 Padrão de Manifests da Metacortex (iterações)

**Modelo:** Grok 4.6 (Cursor)  
**Data:** 2026-09-18  
**Prompt:** [`prompt.md`](prompt.md) nas etapas `gerar` → `verificar` → `refinar` → `verificar`.

Não foi usado agente nem tool de cluster. O YAML não foi aplicado. Iterações abaixo são a entrega.

Entradas fixas: [`manifesto-barrado.yaml`](entradas/manifesto-barrado.yaml), [`padrao.txt`](entradas/padrao.txt), [`aplicacao.txt`](entradas/aplicacao.txt).

---

## v1 — etapa `gerar`

Primeira saída. Tira o que é proibido (`:latest`, registry público, `privileged`, senha no YAML, `LoadBalancer`) e corrige o que barra (nome, namespace, rótulos, seletor, probes distintas). Ainda não passa numa revisão da casa: falta o objeto da ServiceAccount, o PDB e o `emptyDir` que o `readOnlyRootFilesystem` exige.

### Output

# Manifesto — nyx-prod (v1)

**Provedor:** Grok 4.6 (Cursor)  
**Etapa:** gerar

## O que mudou em relação à entrada
- Nome `NyxAPI` → `nyx-api`; namespace `production` → `nyx-prod`.
- Quatro rótulos `app.kubernetes.io/*` no Deployment e no Service; seletor idêntico ao pod.
- Imagem `docker.io/nyx/api:latest` → `registry.metacortex.io/nyx/api:2.9.1`.
- `privileged: true` removido; `securityContext` do wiki no container.
- `DATABASE_URL` sai por `secretKeyRef` (`nyx-db` / `url`); valor em texto puro não reaparece.
- Probes distintas (`/live` e `/ready`); `replicas: 2`; RollingUpdate `maxUnavailable: 0`.
- Service `ClusterIP`, `port: 80` / `targetPort: 8080`.
- `automountServiceAccountToken: false`; container chamado `api`.

## Manifesto

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nyx-api
  namespace: nyx-prod
  labels:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  annotations:
    metacortex.io/owner: time-nyx
    metacortex.io/runbook: https://runbooks.metacortex.io/nyx/api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: nyx-api
      app.kubernetes.io/name: nyx-api
      app.kubernetes.io/instance: nyx-prod
      app.kubernetes.io/part-of: nyx
      app.kubernetes.io/managed-by: platform
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 0
      maxSurge: 1
  template:
    metadata:
      labels:
        app: nyx-api
        app.kubernetes.io/name: nyx-api
        app.kubernetes.io/instance: nyx-prod
        app.kubernetes.io/part-of: nyx
        app.kubernetes.io/managed-by: platform
    spec:
      serviceAccountName: nyx-api
      automountServiceAccountToken: false
      containers:
        - name: api
          image: registry.metacortex.io/nyx/api:2.9.1
          ports:
            - containerPort: 8080
          env:
            - name: LOG_LEVEL
              value: info
            - name: DATABASE_URL
              valueFrom:
                secretKeyRef:
                  name: nyx-db
                  key: url
          resources:
            requests:
              cpu: 100m
              memory: 128Mi
            limits:
              cpu: 500m
              memory: 512Mi
          readinessProbe:
            httpGet:
              path: /ready
              port: 8080
          livenessProbe:
            httpGet:
              path: /live
              port: 8080
          securityContext:
            runAsNonRoot: true
            runAsUser: 10001
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
---
apiVersion: v1
kind: Service
metadata:
  name: nyx-api
  namespace: nyx-prod
  labels:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  annotations:
    metacortex.io/owner: time-nyx
    metacortex.io/runbook: https://runbooks.metacortex.io/nyx/api
spec:
  type: ClusterIP
  selector:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  ports:
    - port: 80
      targetPort: 8080
```

## Riscos residuais (não viram regra)
- Digest da imagem não veio em {{aplicacao}}; a tag `2.9.1` é imutável o bastante para o wiki, mas o “melhor ainda” (sha256) fica para o próximo pin do Loom.
- Consumo observado em regime não veio; requests/limits seguem os valores da ficha, não a regra de bolso 1,5x–2x.

---

## Verificação da v1 — etapa `verificar`

### Output

# Verificação — manifesto (v1)

**Provedor:** Grok 4.6 (Cursor)

## Achados

1. **[obrigatório]** 3.2 — `readOnlyRootFilesystem: true` sem volume no `/tmp`.
   - **Pergunta do revisor:** o container escreve onde, se a raiz é só leitura?
   - **Contra o padrão / fatos:** o wiki exige emptyDir no caminho de escrita; {{aplicacao}} lista `/tmp`. Sem o mount, o pod não sobe.

2. **[recomendado]** 3.5 — `serviceAccountName: nyx-api` sem o objeto ServiceAccount.
   - **Pergunta do revisor:** essa SA existe no namespace, ou o pod fica Pending?
   - **Contra o padrão / fatos:** uma SA por workload, sem RBAC (não fala com a API). Nomear não cria o objeto.

3. **[recomendado]** 2.5 — sem PodDisruptionBudget.
   - **Pergunta do revisor:** um drain de nó pode levar as duas réplicas embora juntas?
   - **Contra o padrão / fatos:** prod com mais de uma réplica declara PDB com `minAvailable: 1` no mínimo.

4. **[recomendado]** 1.3 — os quatro rótulos obrigatórios não estão no objeto que falta (SA / PDB), quando eles existirem.
   - **Pergunta do revisor:** o inventário de madrugada acha esses objetos?
   - **Contra o padrão / fatos:** a lista do wiki cita Deployment/Service/…; PDB e SA ficam de fora do texto, mas o rateio de custo pede os quatro em tudo que sobe. Tratar como recomendado, não promover a obrigatório.

## O que já está certo
- kebab-case e namespace `nyx-prod` (1.1, 1.2)
- quatro rótulos no Deployment e no Service; seletor = labels do pod (1.3, 1.4)
- dono e runbook (1.5); container `api` (1.6)
- requests/limits (2.1); probes distintas `/ready` e `/live` (2.2)
- `replicas: 2` e RollingUpdate `maxUnavailable: 0` (2.3, 2.4)
- sem `:latest`, sem registry público, sem `privileged`, sem senha no YAML (3.1, 3.3, 3.6, 3.7)
- `securityContext` do wiki no container (3.2, salvo o emptyDir)
- `automountServiceAccountToken: false` (3.4)
- Service ClusterIP, `80` → `8080` (4.4, 4.5)

## Pronto para subir?
não — emptyDir em `/tmp` é obrigatório com raiz só leitura; SA e PDB ainda não existem como objeto.

---

## v2 — etapa `refinar`

Fecha os quatro achados. Não reabre seletor, imagem, probes nem o secretRef.

### Output

# Manifesto — nyx-prod (v2)

**Provedor:** Grok 4.6 (Cursor)  
**Etapa:** refinar

## O que mudou em relação à entrada
- `emptyDir` montado em `/tmp` (achado 1).
- Objeto `ServiceAccount/nyx-api` com `automountServiceAccountToken: false` e sem RBAC (achado 2).
- `PodDisruptionBudget` com `minAvailable: 1` e o mesmo seletor do Deployment (achado 3).
- Quatro rótulos e anotações de dono também na SA e no PDB (achado 4).
- Nada do que a verificação marcou como certo foi desfeito.

## Manifesto

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: nyx-api
  namespace: nyx-prod
  labels:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  annotations:
    metacortex.io/owner: time-nyx
    metacortex.io/runbook: https://runbooks.metacortex.io/nyx/api
automountServiceAccountToken: false
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nyx-api
  namespace: nyx-prod
  labels:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  annotations:
    metacortex.io/owner: time-nyx
    metacortex.io/runbook: https://runbooks.metacortex.io/nyx/api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: nyx-api
      app.kubernetes.io/name: nyx-api
      app.kubernetes.io/instance: nyx-prod
      app.kubernetes.io/part-of: nyx
      app.kubernetes.io/managed-by: platform
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 0
      maxSurge: 1
  template:
    metadata:
      labels:
        app: nyx-api
        app.kubernetes.io/name: nyx-api
        app.kubernetes.io/instance: nyx-prod
        app.kubernetes.io/part-of: nyx
        app.kubernetes.io/managed-by: platform
    spec:
      serviceAccountName: nyx-api
      automountServiceAccountToken: false
      containers:
        - name: api
          image: registry.metacortex.io/nyx/api:2.9.1
          ports:
            - containerPort: 8080
          env:
            - name: LOG_LEVEL
              value: info
            - name: DATABASE_URL
              valueFrom:
                secretKeyRef:
                  name: nyx-db
                  key: url
          resources:
            requests:
              cpu: 100m
              memory: 128Mi
            limits:
              cpu: 500m
              memory: 512Mi
          readinessProbe:
            httpGet:
              path: /ready
              port: 8080
          livenessProbe:
            httpGet:
              path: /live
              port: 8080
          securityContext:
            runAsNonRoot: true
            runAsUser: 10001
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
          volumeMounts:
            - name: tmp
              mountPath: /tmp
      volumes:
        - name: tmp
          emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: nyx-api
  namespace: nyx-prod
  labels:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  annotations:
    metacortex.io/owner: time-nyx
    metacortex.io/runbook: https://runbooks.metacortex.io/nyx/api
spec:
  type: ClusterIP
  selector:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  ports:
    - port: 80
      targetPort: 8080
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: nyx-api
  namespace: nyx-prod
  labels:
    app: nyx-api
    app.kubernetes.io/name: nyx-api
    app.kubernetes.io/instance: nyx-prod
    app.kubernetes.io/part-of: nyx
    app.kubernetes.io/managed-by: platform
  annotations:
    metacortex.io/owner: time-nyx
    metacortex.io/runbook: https://runbooks.metacortex.io/nyx/api
spec:
  minAvailable: 1
  selector:
    matchLabels:
      app: nyx-api
      app.kubernetes.io/name: nyx-api
      app.kubernetes.io/instance: nyx-prod
      app.kubernetes.io/part-of: nyx
      app.kubernetes.io/managed-by: platform
```

## Riscos residuais (não viram regra)
- Digest sha256 continua fora — {{aplicacao}} só deu a tag `2.9.1`.
- Requests/limits não foram recalibrados: não há consumo observado na ficha.
- `terminationGracePeriodSeconds` ficou no default 30s; a ficha diz que a api HTTP não é worker de mensagem longa.

---

## Verificação da v2 — etapa `verificar`

### Output

# Verificação — manifesto (v2)

**Provedor:** Grok 4.6 (Cursor)

## Achados

Nenhum achado de **proibido** ou **obrigatório**.

1. **[recomendado]** 3.1 — imagem pinada em tag, não em digest.
   - **Pergunta do revisor:** o Loom já publicou o sha256 desta `2.9.1`?
   - **Contra o padrão / fatos:** o wiki prefere digest; a ficha só autoriza a tag. Não barra.

## O que já está certo
- Identidade: kebab-case, `nyx-prod`, quatro rótulos em SA/Deployment/Service/PDB, seletor = pod
- Resiliência: requests/limits, probes distintas, 2 réplicas, RollingUpdate sem downtime, PDB `minAvailable: 1`, emptyDir em `/tmp`
- Segurança: registry interno, tag imutável, securityContext do wiki, secretRef, SA dedicada sem token da API, sem privileged/host*

## Pronto para subir?
sim — nada de proibido nem obrigatório em aberto; o digest fica como residual do Loom.
