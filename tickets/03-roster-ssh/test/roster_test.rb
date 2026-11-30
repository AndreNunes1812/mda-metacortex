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
fails += 1 unless check("nyx sem drift", by_id["nyx-prod-app-01"][:drift].empty?)
orion = by_id["orion-stg-app-01"][:drift]
fails += 1 unless check("orion kernel drift", orion.any? { |d| d.field == "kernel" && d.observed == "6.8.0-40-generic" })
helio = by_id["helio-dev-app-01"][:drift]
fails += 1 unless check("helio hostname drift", helio.any? { |d| d.field == "hostname" })
fails += 1 unless check("helio package drift", helio.any? { |d| d.field == "package:python3" })
fails += 1 unless check("observe.sh read-only", Roster.script_write_violations.empty?)

pem = Dir[File.join(ROOT, "**/*")].any? { |f| File.file?(f) && File.read(f, 200).to_s.include?("BEGIN OPENSSH PRIVATE KEY") }
fails += 1 unless check("sem chave privada no ticket", !pem)

exit(fails.zero? ? 0 : 1)
