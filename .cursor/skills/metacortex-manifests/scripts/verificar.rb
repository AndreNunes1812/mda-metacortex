#!/usr/bin/env ruby
# frozen_string_literal: true

require "yaml"

# Revisão local do padrão de manifests da Metacortex.
# Gravidades: proibido barra; obrigatório barra; recomendado avisa.
# Uso: ruby scripts/verificar.rb caminho/do/manifesto.yaml

path = ARGV[0]
abort "uso: ruby verificar.rb <manifesto.yaml>" unless path && File.file?(path)

text = File.read(path)
docs = YAML.load_stream(text).compact
abort "YAML sem documentos" if docs.empty?

REQ_LABELS = %w[
  app.kubernetes.io/name
  app.kubernetes.io/instance
  app.kubernetes.io/part-of
  app.kubernetes.io/managed-by
].freeze
SC = {
  "runAsNonRoot" => true,
  "runAsUser" => 10_001,
  "allowPrivilegeEscalation" => false,
  "readOnlyRootFilesystem" => true
}.freeze

proibido = []
obrigatorio = []
recomendado = []

def kebab?(name)
  name.is_a?(String) && name.match?(/\A[a-z0-9]+(-[a-z0-9]+)*\z/)
end

def ns_ok?(ns)
  ns.is_a?(String) && ns.match?(/\A[a-z0-9]+-(dev|stg|prod)\z/)
end

def walk_env(env, issues, prefix)
  Array(env).each do |e|
    next unless e.is_a?(Hash)
    val = e["value"].to_s
    if val.match?(/postgres:\/\//i) || val.match?(/password|senha|secret/i)
      issues << "#{prefix}: possível segredo em env.value (#{e['name']})"
    end
  end
end

kinds = Hash.new { |h, k| h[k] = [] }

docs.each do |d|
  kind = d["kind"]
  md = d["metadata"] || {}
  name = md["name"]
  ns = md["namespace"]
  labels = md["labels"] || {}
  kinds[kind] << d

  obrigatorio << "#{kind}/#{name}: nome fora de kebab-case (1.1)" unless kebab?(name)
  obrigatorio << "#{kind}/#{name}: namespace '#{ns}' fora de <cliente>-<ambiente> (1.2)" unless ns_ok?(ns)
  REQ_LABELS.each do |k|
    obrigatorio << "#{kind}/#{name}: falta rótulo #{k} (1.3)" unless labels[k]
  end

  %w[hostNetwork hostPID].each do |bad|
    spec = d.dig("spec", "template", "spec") || d["spec"] || {}
    proibido << "#{kind}/#{name}: #{bad} (3.6)" if spec[bad]
  end
end

deployments = kinds["Deployment"]
services = kinds["Service"]
sas = kinds["ServiceAccount"]
pdbs = kinds["PodDisruptionBudget"]

deployments.each do |dep|
  md = dep["metadata"]
  name = md["name"]
  ns = md["namespace"]
  prod = ns.to_s.end_with?("-prod")
  pod_labels = dep.dig("spec", "template", "metadata", "labels") || {}
  match = dep.dig("spec", "selector", "matchLabels") || {}
  obrigatorio << "Deployment/#{name}: selector != labels do pod (1.4)" unless match == pod_labels

  replicas = dep.dig("spec", "replicas").to_i
  obrigatorio << "Deployment/#{name}: replicas < 2 em prod (2.3)" if prod && replicas < 2

  if prod
    ru = dep.dig("spec", "strategy", "rollingUpdate") || {}
    unless dep.dig("spec", "strategy", "type") == "RollingUpdate" && ru["maxUnavailable"] == 0 && ru["maxSurge"] == 1
      obrigatorio << "Deployment/#{name}: RollingUpdate maxUnavailable:0 maxSurge:1 em prod (2.4)"
    end
  end

  pspec = dep.dig("spec", "template", "spec") || {}
  sa_name = pspec["serviceAccountName"]
  recomendado << "Deployment/#{name}: sem ServiceAccount dedicada (3.5)" if sa_name.nil? || sa_name == "default"
  unless sa_name.nil? || sa_name == "default"
    unless sas.any? { |sa| sa.dig("metadata", "name") == sa_name && sa.dig("metadata", "namespace") == ns }
      recomendado << "Deployment/#{name}: serviceAccountName=#{sa_name} sem objeto ServiceAccount no YAML (3.5)"
    end
  end

  if pspec["automountServiceAccountToken"] != false
    obrigatorio << "Deployment/#{name}: automountServiceAccountToken deve ser false se não fala com a API (3.4)"
  end

  sas.select { |sa| sa.dig("metadata", "name") == sa_name }.each do |sa|
    if sa["automountServiceAccountToken"] != false
      obrigatorio << "ServiceAccount/#{sa_name}: automountServiceAccountToken deve ser false (3.4)"
    end
  end

  vols = (pspec["volumes"] || []).to_h { |v| [v["name"], v] }

  (pspec["containers"] || []).each do |c|
    cname = c["name"]
    recomendado << "Deployment/#{name}: container '#{cname}' genérico (1.6)" if %w[app main container].include?(cname)

    img = c["image"].to_s
    proibido << "Deployment/#{name}: tag :latest (3.1)" if img.end_with?(":latest") || img.include?(":latest@")
    obrigatorio << "Deployment/#{name}: imagem fora de registry.metacortex.io (3.7)" unless img.start_with?("registry.metacortex.io/")

    %w[requests limits].each do |side|
      %w[cpu memory].each do |res|
        unless c.dig("resources", side, res)
          obrigatorio << "Deployment/#{name}/#{cname}: falta resources.#{side}.#{res} (2.1)"
        end
      end
    end

    rp = c.dig("readinessProbe", "httpGet", "path")
    lp = c.dig("livenessProbe", "httpGet", "path")
    obrigatorio << "Deployment/#{name}/#{cname}: falta readinessProbe (2.2)" unless c["readinessProbe"]
    obrigatorio << "Deployment/#{name}/#{cname}: falta livenessProbe (2.2)" unless c["livenessProbe"]
    if rp && lp && rp == lp
      obrigatorio << "Deployment/#{name}/#{cname}: readiness e liveness no mesmo path #{rp} (2.2)"
    end

    sc = c["securityContext"] || {}
    SC.each { |k, v| obrigatorio << "Deployment/#{name}/#{cname}: securityContext.#{k} (3.2)" unless sc[k] == v }
    unless Array(sc.dig("capabilities", "drop")).include?("ALL")
      obrigatorio << "Deployment/#{name}/#{cname}: capabilities.drop deve incluir ALL (3.2)"
    end
    proibido << "Deployment/#{name}/#{cname}: privileged (3.6)" if sc["privileged"]

    if sc["readOnlyRootFilesystem"]
      mounts = c["volumeMounts"] || []
      tmp = mounts.find { |m| m["mountPath"] == "/tmp" }
      unless tmp && vols[tmp["name"]]&.key?("emptyDir")
        obrigatorio << "Deployment/#{name}/#{cname}: readOnlyRootFilesystem sem emptyDir em /tmp (3.2)"
      end
    end

    walk_env(c["env"], proibido, "Deployment/#{name}/#{cname}")
  end

  unless md.dig("annotations", "metacortex.io/owner")
    recomendado << "Deployment/#{name}: falta metacortex.io/owner (1.5)"
  end
end

services.each do |svc|
  name = svc.dig("metadata", "name")
  ns = svc.dig("metadata", "namespace")
  sel = svc.dig("spec", "selector") || {}
  dep = deployments.find { |d| d.dig("metadata", "namespace") == ns }
  if dep
    pod = dep.dig("spec", "template", "metadata", "labels") || {}
    obrigatorio << "Service/#{name}: selector != labels do pod (1.4)" unless sel == pod
  end
  type = svc.dig("spec", "type") || "ClusterIP"
  recomendado << "Service/#{name}: LoadBalancer não é usado por workload de cliente (4.4)" if type == "LoadBalancer"
end

if deployments.any? { |d| d.dig("metadata", "namespace").to_s.end_with?("-prod") && d.dig("spec", "replicas").to_i > 1 }
  recomendado << "prod com >1 réplica sem PodDisruptionBudget (2.5)" if pdbs.empty?
end

pdbs.each do |pdb|
  name = pdb.dig("metadata", "name")
  ns = pdb.dig("metadata", "namespace")
  sel = pdb.dig("spec", "selector", "matchLabels") || {}
  dep = deployments.find { |d| d.dig("metadata", "namespace") == ns }
  if dep
    pod = dep.dig("spec", "template", "metadata", "labels") || {}
    obrigatorio << "PDB/#{name}: selector != labels do pod (1.4)" unless sel == pod
  end
end

if text.match?(/postgres:\/\//i)
  proibido << "connection string em texto puro no arquivo (3.3)"
end

puts "arquivo: #{path}"
puts "objetos: #{docs.map { |d| "#{d['kind']}/#{d.dig('metadata', 'name')}" }.join(', ')}"
puts
{ "proibido" => proibido, "obrigatório" => obrigatorio, "recomendado" => recomendado }.each do |g, items|
  puts "#{g} (#{items.size})"
  items.each { |i| puts "  - #{i}" }
  puts "  (nenhum)" if items.empty?
end

if proibido.any? || obrigatorio.any?
  puts "\nPronto para subir? não"
  exit 1
end

puts "\nPronto para subir? sim — residual de recomendado não barra"
exit 0
