#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require_relative "../lib/roster"

ROOT = Roster::ROOT
CATALOG = File.join(ROOT, "catalog/hosts.yaml")
FIXTURES = File.join(ROOT, "fixtures")
fails = 0

def check(name, cond)
  puts((cond ? "ok  " : "FAIL ") + name)
  cond
end

rows = Roster.scan(catalog_path: CATALOG, fixtures_dir: FIXTURES, transport_name: "fixture")
fails += 1 unless check("inventory tem 3 hosts", rows.size == 3)

by_id = rows.to_h { |r| [r[:host].id, r] }

nyx = by_id["nyx-prod-app-01"][:baseline]
fails += 1 unless check("onze regras no nyx", nyx.size == 11)
fails += 1 unless check("nyx tudo conforme", nyx.all? { |r| r.veredito == "conforme" })

orion = by_id["orion-stg-app-01"][:baseline]
fails += 1 unless check("onze regras no orion", orion.size == 11)
orion_by = orion.to_h { |r| [r.id, r] }
fails += 1 unless check("orion 5.2.10 root login desvio", orion_by["5.2.10"].veredito == "desvio")
fails += 1 unless check("orion 5.2.7 MaxAuthTries desvio", orion_by["5.2.7"].veredito == "desvio")
fails += 1 unless check("orion 5.2.6 X11 desvio", orion_by["5.2.6"].veredito == "desvio")
fails += 1 unless check("orion 5.2.1 sshd_config desvio", orion_by["5.2.1"].veredito == "desvio")

helio = by_id["helio-dev-app-01"][:baseline]
fails += 1 unless check("onze regras no helio", helio.size == 11)
helio_by = helio.to_h { |r| [r.id, r] }
fails += 1 unless check("helio 5.2.1 nao_verificado", helio_by["5.2.1"].veredito == "nao_verificado")
fails += 1 unless check("helio 5.2.2 nao_verificado", helio_by["5.2.2"].veredito == "nao_verificado")
fails += 1 unless check("helio 5.2.3 nao_verificado", helio_by["5.2.3"].veredito == "nao_verificado")
fails += 1 unless check("helio 5.2.5 loglevel desvio", helio_by["5.2.5"].veredito == "desvio")
fails += 1 unless check("helio 5.2.11 empty password desvio", helio_by["5.2.11"].veredito == "desvio")

vereditos = %w[conforme desvio nao_verificado]
all_rules = rows.flat_map { |r| r[:baseline] }
fails += 1 unless check("só os três vereditos", all_rules.all? { |r| vereditos.include?(r.veredito) })
fails += 1 unless check("observe.sh read-only", Roster.script_write_violations.empty?)

pem = Dir[File.join(ROOT, "**/*")].any? { |f| File.file?(f) && File.read(f, 200).to_s.include?("BEGIN OPENSSH PRIVATE KEY") }
fails += 1 unless check("sem chave privada no ticket", !pem)

exit(fails.zero? ? 0 : 1)
