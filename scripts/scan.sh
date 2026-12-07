#!/usr/bin/env bash
# Runs Jarsight on the app: a SARIF report, an optional CycloneDX SBOM and a
# table in the job log. If fail-on is set, it records whether findings reach
# that severity; it does not fail this step, so the report is uploaded first.
set -euo pipefail

# Exit code requested from Jarsight when findings reach fail-on. Errors
# exit with 1, so a different code tells both apart.
readonly gate_code=3

if [[ ! -f $APP ]]; then
  echo "::error title=Jarsight::App not found: ${APP}"
  exit 1
fi

common=()
if [[ ${OFFLINE} == true || ${VULN_DB:-false} == true ]]; then
  common+=(--offline)
fi
if [[ ${VULN_DB:-false} == true ]]; then
  common+=(--db-dir "$DB_DIR")
fi
if [[ -n ${CONFIG:-} ]]; then
  if [[ ! -f $CONFIG ]]; then
    echo "::error title=Jarsight::Configuration file not found: ${CONFIG}"
    exit 1
  fi
  common+=(--config "$CONFIG")
fi
if [[ -n ${MAPPING:-} ]]; then
  if [[ ! -f $MAPPING ]]; then
    echo "::error title=Jarsight::Mapping file not found: ${MAPPING}"
    exit 1
  fi
  common+=(--mapping "$MAPPING")
fi
# IDs separated by commas, spaces or new lines; no glob expansion.
set -f
for id in ${IGNORE_RULE//,/ }; do
  common+=(--ignore-rule "$id")
done
set +f

mkdir -p "$(dirname "$SARIF_FILE")"
# Format, output and exit code are always given, so that a configuration
# file in the repository cannot change what each run writes or make it fail.
"$JARSIGHT" scan ${common[@]+"${common[@]}"} --severity "$SEVERITY" --format sarif --output "$SARIF_FILE" --exit-code 0 "$APP"
echo "sarif-file=${SARIF_FILE}" >> "$GITHUB_OUTPUT"

if [[ -n $SBOM_FILE ]]; then
  mkdir -p "$(dirname "$SBOM_FILE")"
  "$JARSIGHT" scan ${common[@]+"${common[@]}"} --format cyclonedx --output "$SBOM_FILE" --exit-code 0 "$APP"
  echo "sbom-file=${SBOM_FILE}" >> "$GITHUB_OUTPUT"
fi

# The table goes to the job log, so the findings are visible without
# opening the SARIF report. With fail-on, it lists the findings that fail
# the build.
failed=false
table=("$JARSIGHT" scan ${common[@]+"${common[@]}"} --format table --output -)
if [[ -n $FAIL_ON ]]; then
  table+=(--severity "$FAIL_ON" --exit-code "$gate_code")
else
  table+=(--severity "$SEVERITY" --exit-code 0)
fi
rc=0
"${table[@]}" "$APP" || rc=$?
case $rc in
  0) ;;
  "$gate_code") failed=true ;;
  *) exit "$rc" ;;
esac
echo "failed=${failed}" >> "$GITHUB_OUTPUT"
