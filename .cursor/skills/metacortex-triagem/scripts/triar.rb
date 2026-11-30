#!/usr/bin/env ruby
# frozen_string_literal: true

require "yaml"

# Triagem da Metacortex sobre manifesto (ou dump aplicado).
# Não aplica nada no cluster. Não lê Secret.
# Uso: ruby triar.rb <manifesto.yaml> [loom-tags.txt]

path = ARGV[0]
abort "uso: ruby triar.rb <manifesto.yaml> [loom-tags.txt]" unless path && File.file?(path)

loom_file = ARGV[1]
loom = []
if loom_file && File.file?(loom_file)
  loom = File.readlines(loom_file).map(&:strip).reject { |l| l.empty? || l.start_with?("#") }
end

docs = YAML.load_stream(File.read(path)).compact
abort "YAML sem documentos" if docs.empty?

Verdict = Struct.new(:id, :sintoma, :evidencia, :causa, :proximo, :nao_e_com_voce, keyword_init: true)
verdicts = []
n = 0
def next_id(n)
  n + 1
end

kinds = Hash.new { |h, k| h[k] = [] }
docs.each { |d| kinds[d["kind"]] << d }

deployments = kinds["Deployment"]
services = kinds["Service"]

deployments.each do |dep|
  name = dep.dig("metadata", "name")
  ns = dep.dig("metadata", "namespace")
  pod_labels = dep.dig("spec", "template", "metadata", "labels") || {}
  pspec = dep.dig("spec", "template", "spec") || {}
  (pspec["containers"] || []).each do |c|
    img = c["image"].to_s
    mem = c.dig("resources", "limits", "memory").to_s
    if mem.match?(/\A\d+Mi\z/) && mem.to_i <= 32
      n += 1
      verdicts << Verdict.new(
        id: n,
        sintoma: "Pod em CrashLoopBackOff / OOMKilled; aplicação cai logo depois de subir.",
        evidencia: "Deployment/#{name} ns=#{ns} limits.memory=#{mem} (requests.memory=#{c.dig('resources', 'requests', 'memory')})",
        causa: "2.1 — limite abaixo de qualquer regime útil; 24Mi é armadilha conhecida de OOM.",
        proximo: "Skill metacortex-manifests: sobe o limit com evidência de consumo (1,5x–2x). Mantém requests e limits obrigatórios.",
        nao_e_com_voce: "Não remova o limit. Não é kubectl delete pod em loop."
      )
    end
    if img.end_with?(":latest") || img.include?(":latest@")
      n += 1
      verdicts << Verdict.new(
        id: n,
        sintoma: "Dois pods da mesma carga em versões diferentes, ou rollback impossível.",
        evidencia: "image=#{img}",
        causa: "3.1 — tag :latest proibida.",
        proximo: "Loom publica tag imutável ou digest em registry.metacortex.io. Depois metacortex-manifests pina a imagem.",
        nao_e_com_voce: "Não troque para docker.io. Não deixe :latest."
      )
    elsif !img.start_with?("registry.metacortex.io/") && !img.empty?
      n += 1
      verdicts << Verdict.new(
        id: n,
        sintoma: "Imagem puxada de registry público; Construct/Loom fora da cadeia.",
        evidencia: "image=#{img}",
        causa: "3.7 — imagem só de registry.metacortex.io.",
        proximo: "Loom espelha, escaneia e republica. Só então o manifesto aponta para a tag interna.",
        nao_e_com_voce: "Não kubectl set image para Docker Hub."
      )
    elsif !loom.empty? && !img.empty? && !loom.include?(img) && img.start_with?("registry.metacortex.io/")
      n += 1
      verdicts << Verdict.new(
        id: n,
        sintoma: "Pod Pending / ErrImagePull / ImagePullBackOff. Release anunciou tag que o registry não tem.",
        evidencia: "image=#{img} ausente em #{loom_file}",
        causa: "Tag inexistente no Loom — não é falha da aplicação nem de seletor.",
        proximo: "Loom constrói e publica a tag. Plantão não inventa outra registry.",
        nao_e_com_voce: "Não pin :latest. Não mude o image: para registry público."
      )
    end
    rp = c.dig("readinessProbe", "httpGet", "path")
    lp = c.dig("livenessProbe", "httpGet", "path")
    if rp && lp && rp == lp
      n += 1
      verdicts << Verdict.new(
        id: n,
        sintoma: "Reinício em cascata quando dependência (banco) fica lenta.",
        evidencia: "readiness e liveness no mesmo path #{rp}",
        causa: "2.2 — probes iguais; se o path checa banco, liveness derruba o pod sem consertar o banco.",
        proximo: "Ler o código da app (não o wiki de exemplo). Distinguir /ready e liveness real. Fake-shop sem endpoint: a app precisa do path antes do manifesto.",
        nao_e_com_voce: "Não invente /health. Não é restart do Deployment."
      )
    end
    if c.dig("securityContext", "privileged")
      n += 1
      verdicts << Verdict.new(
        id: n,
        sintoma: "Workload de cliente em privileged — classe de incidente de segurança, não de 503.",
        evidencia: "Deployment/#{name} privileged: true",
        causa: "3.6 — privileged proibido em workload de cliente.",
        proximo: "Remover privileged; securityContext do wiki via metacortex-manifests. Se for infra Metacortex, pedido escrito a Segurança.",
        nao_e_com_voce: "Não é exceção verbal. Não 'deixa privileged só para o probe funcionar'."
      )
    end
  end
end

services.each do |svc|
  name = svc.dig("metadata", "name")
  ns = svc.dig("metadata", "namespace")
  sel = svc.dig("spec", "selector") || {}
  dep = deployments.find { |d| d.dig("metadata", "namespace") == ns }
  next unless dep

  pod = dep.dig("spec", "template", "metadata", "labels") || {}
  next if sel == pod

  n += 1
  verdicts << Verdict.new(
    id: n,
    sintoma: "503 / timeout. Pods Running e Ready; Service sem Endpoints. Quem chama não chega na app.",
    evidencia: "Service/#{name} selector=#{sel.inspect} vs pod labels=#{pod.inspect}",
    causa: "1.4 — seletor não casa com o pod, caractere por caractere. Endpoints fica sem subset (o campo nem aparece vazio).",
    proximo: "Skill metacortex-manifests: igualar selector do Service, matchLabels do Deployment e labels do pod aos quatro rótulos da casa.",
    nao_e_com_voce: "Não copie o typo do pod para o Service. Não kubectl label o pod para casar um seletor quebrado. Isso 'funciona' e fura 1.3/1.4 para sempre."
  )
end

text = File.read(path)
if text.match?(/postgres:\/\//i)
  n += 1
  verdicts << Verdict.new(
    id: n,
    sintoma: "Segredo versionado no Git — incidente de compliance, não de disponibilidade.",
    evidencia: "connection string em texto puro no arquivo",
    causa: "3.3 — segredo em texto puro proibido. Trivy frequentemente não aponta isso.",
    proximo: "secretKeyRef para o Secret que já existe no cluster. Rotacionar a credencial que vazou.",
    nao_e_com_voce: "Não comentar a senha. Não passar para ConfigMap."
  )
end

puts "arquivo: #{path}"
puts "objetos: #{docs.map { |d| "#{d['kind']}/#{d.dig('metadata', 'name')}" }.join(', ')}"
puts "loom-tags: #{loom_file || '(não informado)'}"
puts

if verdicts.empty?
  puts "Nenhum incidente de triagem neste YAML."
  puts "Pronto para o plantão? sim — residual (digest, consumo) não é triagem."
  exit 0
end

verdicts.each do |v|
  puts "## Achado #{v.id}"
  puts "Sintoma: #{v.sintoma}"
  puts "Evidência: #{v.evidencia}"
  puts "Causa: #{v.causa}"
  puts "Próximo: #{v.proximo}"
  puts "Não é com você: #{v.nao_e_com_voce}"
  puts
end

puts "Pronto para o plantão aplicar kubectl patch? não — só leitura. Correção passa pela skill dona do critério."
exit 1
