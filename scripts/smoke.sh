#!/usr/bin/env bash
set -euo pipefail

# Smoke-tests the four commands' dispatch + exit-code contract.
tool="${1:-dotnet ${PWD}/bin/Release/net10.0/lintmax-cs.dll}"
fail=0

ver="$(${tool} version)"
if [[ ! ${ver} =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "FAIL version-format: got '${ver}'" >&2
  fail=1
fi

rc=0
${tool} bogus > /dev/null 2>&1 || rc=$?
if [[ ${rc} != "2" ]]; then
  echo "FAIL unknown-exit: got ${rc}" >&2
  fail=1
fi

rules_count="$(${tool} rules 2> /dev/null | wc -l | tr -d ' ')"
if [[ ${rules_count} -lt 100 ]]; then
  echo "FAIL rules: expected >=100 got ${rules_count}" >&2
  fail=1
fi

# The formatter stage must judge the PROJECT: dprint resolves its config's includes against the
# config's own directory, so a gate that names no root silently formats nothing.
proj="$(mktemp -d)"
trap 'rm -rf "${proj}"' EXIT
printf '{"a":1,   "b":2}\n' > "${proj}/unformatted.json"
rc=0
out="$(cd "${proj}" && ${tool} check 2>&1)" || rc=$?
if [[ ${rc} != 1 ]]; then
  echo "FAIL dprint-scope: expected exit 1 got ${rc}" >&2
  fail=1
fi
if [[ ${out} != *unformatted.json* ]]; then
  echo "FAIL dprint-scope: an unformatted project file was not reported" >&2
  fail=1
fi

if [[ ${fail} -eq 0 ]]; then
  echo ok
else
  exit 1
fi
