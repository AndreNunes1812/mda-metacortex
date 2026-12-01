# frozen_string_literal: true

module Roster
  # CIS Distribution Independent Linux 5.2.1–5.2.11 (SSH).
  # Veredito: conforme | desvio | nao_verificado
  RULES = [
    {
      id: "5.2.1",
      titulo: "Permissões de /etc/ssh/sshd_config",
      campo: :sshd_config
    },
    {
      id: "5.2.2",
      titulo: "Permissões das chaves privadas de host SSH",
      campo: :ssh_host_private_keys
    },
    {
      id: "5.2.3",
      titulo: "Permissões das chaves públicas de host SSH",
      campo: :ssh_host_public_keys
    },
    {
      id: "5.2.4",
      titulo: "Protocolo SSH 2",
      campo: :protocol
    },
    {
      id: "5.2.5",
      titulo: "LogLevel INFO ou VERBOSE",
      campo: :log_level
    },
    {
      id: "5.2.6",
      titulo: "X11Forwarding desligado",
      campo: :x11_forwarding
    },
    {
      id: "5.2.7",
      titulo: "MaxAuthTries no máximo 4",
      campo: :max_auth_tries
    },
    {
      id: "5.2.8",
      titulo: "IgnoreRhosts ligado",
      campo: :ignore_rhosts
    },
    {
      id: "5.2.9",
      titulo: "HostbasedAuthentication desligado",
      campo: :hostbased_authentication
    },
    {
      id: "5.2.10",
      titulo: "PermitRootLogin desligado",
      campo: :permit_root_login
    },
    {
      id: "5.2.11",
      titulo: "PermitEmptyPasswords desligado",
      campo: :permit_empty_passwords
    }
  ].freeze

  RuleVerdict = Struct.new(
    :id, :titulo, :veredito, :esperado, :observado, :nota,
    keyword_init: true
  )

  def self.blank?(value)
    value.nil? || value.to_s.strip.empty?
  end

  def self.eval_file(observed, key, want_mode)
    file = (observed.files || {})[key.to_s]
    if file.nil? || blank?(file["mode"])
      return [:nao_verificado, want_mode, nil, "arquivo ou modo ausente na coleta"]
    end
    got = "#{file['mode']} #{file['owner']}:#{file['group']}"
    want = "#{want_mode} root:root"
    ok = file["mode"].to_s == want_mode && file["owner"].to_s == "root" && file["group"].to_s == "root"
    [ok ? :conforme : :desvio, want, got, nil]
  end

  def self.eval_sshd(observed, key, &ok)
    sshd = observed.sshd || {}
    raw = sshd[key.to_s]
    raw = sshd[key.to_s.downcase] if blank?(raw)
    if blank?(raw)
      return [:nao_verificado, nil, nil, "sshd não devolveu #{key}"]
    end
    ok.call(raw.to_s) ? [:conforme, nil, raw.to_s, nil] : [:desvio, nil, raw.to_s, nil]
  end

  def self.evaluate_rules(observed)
    sshd = observed.sshd || {}
    RULES.map do |rule|
      veredito, esperado, observado, nota =
        case rule[:campo]
        when :sshd_config
          eval_file(observed, "sshd_config", "600")
        when :ssh_host_private_keys
          eval_file(observed, "ssh_host_private_keys", "600")
        when :ssh_host_public_keys
          eval_file(observed, "ssh_host_public_keys", "644")
        when :protocol
          raw = sshd["Protocol"] || sshd["protocol"]
          if blank?(raw)
            # OpenSSH >= 7.4 removeu a diretiva; só existe protocolo 2.
            [:conforme, "2", "omitido (OpenSSH só v2)", "diretiva Protocol ausente = v2"]
          elsif raw.to_s == "2"
            [:conforme, "2", raw.to_s, nil]
          else
            [:desvio, "2", raw.to_s, nil]
          end
        when :log_level
          v, _, got, n = eval_sshd(observed, "LogLevel") { |x| %w[INFO VERBOSE].include?(x.upcase) }
          [v, "INFO|VERBOSE", got, n]
        when :x11_forwarding
          v, _, got, n = eval_sshd(observed, "X11Forwarding") { |x| x.downcase == "no" }
          [v, "no", got, n]
        when :max_auth_tries
          v, _, got, n = eval_sshd(observed, "MaxAuthTries") { |x| x.to_i.positive? && x.to_i <= 4 }
          [v, "<=4", got, n]
        when :ignore_rhosts
          v, _, got, n = eval_sshd(observed, "IgnoreRhosts") { |x| x.downcase == "yes" }
          [v, "yes", got, n]
        when :hostbased_authentication
          v, _, got, n = eval_sshd(observed, "HostbasedAuthentication") { |x| x.downcase == "no" }
          [v, "no", got, n]
        when :permit_root_login
          v, _, got, n = eval_sshd(observed, "PermitRootLogin") { |x| x.downcase == "no" }
          [v, "no", got, n]
        when :permit_empty_passwords
          v, _, got, n = eval_sshd(observed, "PermitEmptyPasswords") { |x| x.downcase == "no" }
          [v, "no", got, n]
        else
          [:nao_verificado, nil, nil, "regra desconhecida"]
        end
      RuleVerdict.new(
        id: rule[:id],
        titulo: rule[:titulo],
        veredito: veredito.to_s,
        esperado: esperado,
        observado: observado,
        nota: nota
      )
    end
  end
end
