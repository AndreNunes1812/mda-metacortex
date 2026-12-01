# frozen_string_literal: true

require "json"
require "yaml"
require "open3"
require_relative "baseline"

module Roster
  ROOT = File.expand_path("..", __dir__)
  WRITE_VERBS = [
    /apt-get\s+install/,
    /apt\s+install/,
    /yum\s+install/,
    /dnf\s+install/,
    /rm\s+-rf/,
    /systemctl\s+start/,
    /systemctl\s+restart/,
    /\breboot\b/,
    /chmod\s+777/,
    /mkfs/,
    /dd\s+if=/
  ].freeze

  Host = Struct.new(
    :id, :cliente, :ambiente, :role, :hostname, :os_id, :os_version, :kernel,
    :packages, :ssh, keyword_init: true
  )

  Observed = Struct.new(
    :id, :reachable, :hostname, :os_id, :os_version, :kernel, :packages,
    :sshd, :files, :error,
    keyword_init: true
  )

  DriftItem = Struct.new(:id, :field, :desired, :observed, keyword_init: true)

  def self.load_catalog(path)
    data = YAML.load_file(path)
    Array(data["hosts"]).map do |h|
      pkgs = {}
      Array(h["packages"]).each { |p| pkgs[p["name"]] = p["version"].to_s }
      Host.new(
        id: h["id"],
        cliente: h["cliente"],
        ambiente: h["ambiente"],
        role: h["role"],
        hostname: h["hostname"],
        os_id: h["os_id"],
        os_version: h["os_version"].to_s,
        kernel: h["kernel"],
        packages: pkgs,
        ssh: h["ssh"] || {}
      )
    end
  end

  def self.observe_script
    File.read(File.join(ROOT, "scripts/observe.sh"))
  end

  def self.script_write_violations
    text = observe_script
    WRITE_VERBS.select { |rx| text.match?(rx) }
  end

  class FixtureTransport
    def initialize(dir)
      @dir = dir
    end

    def observe(host)
      file = File.join(@dir, "#{host.id}.json")
      unless File.file?(file)
        return Observed.new(id: host.id, reachable: false, error: "fixture ausente: #{file}", packages: {}, sshd: {}, files: {})
      end
      raw = JSON.parse(File.read(file))
      Observed.new(
        id: raw["id"],
        reachable: raw.fetch("reachable", true),
        hostname: raw["hostname"],
        os_id: raw["os_id"],
        os_version: raw["os_version"].to_s,
        kernel: raw["kernel"],
        packages: raw["packages"] || {},
        sshd: raw["sshd"] || {},
        files: raw["files"] || {},
        error: raw["error"]
      )
    end
  end

  class SshTransport
    def observe(host)
      target = "#{host.ssh['user']}@#{host.ssh['host']}"
      key = ENV["ROSTER_SSH_KEY"]
      cmd = ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=accept-new"]
      cmd += ["-i", key] if key && !key.empty?
      cmd += [target, "bash", "-s"]
      out, err, st = Open3.capture3(*cmd, stdin_data: Roster.observe_script)
      return Observed.new(id: host.id, reachable: false, error: err.empty? ? st.to_s : err, packages: {}, sshd: {}, files: {}) unless st.success?

      parse_observe(host.id, out)
    end

    def parse_observe(id, out)
      pkgs = {}
      sshd = {}
      files = {}
      section = :fields
      fields = {}
      out.each_line do |line|
        line = line.strip
        case line
        when "PACKAGES_BEGIN" then section = :pkgs; next
        when "PACKAGES_END" then section = :fields; next
        when "SSHD_BEGIN" then section = :sshd; next
        when "SSHD_END" then section = :fields; next
        when "FILES_BEGIN" then section = :files; next
        when "FILES_END" then section = :fields; next
        end
        case section
        when :pkgs
          name, ver = line.split(" ", 2)
          pkgs[name] = ver.to_s if name
        when :sshd
          k, v = line.split("=", 2)
          sshd[k] = v if k
        when :files
          # NAME mode owner group
          name, mode, owner, group = line.split(" ", 4)
          files[name] = { "mode" => mode, "owner" => owner, "group" => group } if name && mode
        else
          if line.include?("=")
            k, v = line.split("=", 2)
            fields[k] = v
          end
        end
      end
      Observed.new(
        id: id,
        reachable: true,
        hostname: fields["HOSTNAME"],
        os_id: fields["OS_ID"],
        os_version: fields["OS_VERSION"].to_s,
        kernel: fields["KERNEL"],
        packages: pkgs,
        sshd: sshd,
        files: files
      )
    end
  end

  def self.transport(name, fixtures_dir)
    case name
    when "fixture" then FixtureTransport.new(fixtures_dir)
    when "ssh" then SshTransport.new
    else raise "transporte desconhecido: #{name} (fixture|ssh)"
    end
  end

  def self.drift_for(host, observed)
    items = []
    unless observed.reachable
      items << DriftItem.new(id: host.id, field: "reachable", desired: true, observed: observed.error || false)
      return items
    end
    {
      "hostname" => [host.hostname, observed.hostname],
      "os_id" => [host.os_id, observed.os_id],
      "os_version" => [host.os_version, observed.os_version],
      "kernel" => [host.kernel, observed.kernel]
    }.each do |field, (want, got)|
      items << DriftItem.new(id: host.id, field: field, desired: want, observed: got) unless want == got
    end
    host.packages.each do |name, want|
      got = observed.packages[name]
      items << DriftItem.new(id: host.id, field: "package:#{name}", desired: want, observed: got) unless want == got
    end
    items
  end

  def self.scan(catalog_path:, fixtures_dir:, transport_name:)
    hosts = load_catalog(catalog_path)
    t = transport(transport_name, fixtures_dir)
    hosts.map do |h|
      obs = t.observe(h)
      rules = obs.reachable ? evaluate_rules(obs) : RULES.map do |rule|
        RuleVerdict.new(
          id: rule[:id],
          titulo: rule[:titulo],
          veredito: "nao_verificado",
          esperado: nil,
          observado: nil,
          nota: obs.error || "host inacessível"
        )
      end
      { host: h, observed: obs, drift: drift_for(h, obs), baseline: rules }
    end
  end
end
