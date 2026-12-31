#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

DRIVER="${1:-}"
if [[ -z "$DRIVER" ]]; then
	shopt -s nullglob
	CANDIDATES=()
	[[ -f "$ROOT/nvlddmkm.sys" ]] && CANDIDATES+=("$ROOT/nvlddmkm.sys")
	for f in "$ROOT"/*.exe; do
		CANDIDATES+=("$f")
	done
	shopt -u nullglob
	if (( ${#CANDIDATES[@]} == 1 )); then
		DRIVER="${CANDIDATES[0]}"
	elif (( ${#CANDIDATES[@]} > 1 )); then
		printf 'Multiple driver files in %s; keep only one or pass it as an argument:\n' "$ROOT" >&2
		printf '  %s\n' "${CANDIDATES[@]}" >&2
		exit 1
	fi
fi

if [[ -n "$DRIVER" ]]; then
	python3 "$ROOT/tools/extract-dldsr.py" "$DRIVER" "$ROOT/dldsr-assets"
elif [[ -f "$ROOT/dldsr-assets/weights00.bin" ]]; then
	echo "Using cached DL-DSR assets in $ROOT/dldsr-assets"
else
	echo "No NVIDIA driver found; building without DL-DSR assets (Gaussian DSR still works)."
	echo "Drop an NVIDIA Windows driver .exe or nvlddmkm.sys into $ROOT to bundle DL-DSR."
fi

if [[ "${SKIP_PREP:-0}" != "1" ]]; then
	bash "$ROOT/patches/protonprep-valve-staging.sh"
fi

BUILD_DIR="${BUILD_DIR:-$ROOT/build}"
BUILD_NAME="${BUILD_NAME:-ffxiv-ge-proton-11.0-$(date +%Y%m%d)}"

CONTAINER_ARGS=()
if [[ -n "${CONTAINER_ENGINE:-}" ]]; then
	CONTAINER_ARGS+=(--container-engine="$CONTAINER_ENGINE")
elif command -v podman >/dev/null 2>&1 && podman images --format '{{.Repository}}' 2>/dev/null | grep -q 'proton/steamrt'; then
	CONTAINER_ARGS+=(--container-engine=podman)
fi

mkdir -p "$BUILD_DIR"
(
	cd "$BUILD_DIR"
	"$ROOT/configure.sh" --build-name="$BUILD_NAME" "${CONTAINER_ARGS[@]}"
)

rm -rf "$BUILD_DIR/$BUILD_NAME"
make -C "$BUILD_DIR" redist
