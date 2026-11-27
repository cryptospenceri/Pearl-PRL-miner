#!/usr/bin/env bash
# Pearl Easy Miner (Linux)
# A simple starter for Pearl (PRL) mining on the Kryptex pool.
#
# This miner gives 2% of mining time to the creator.
# That's about 1 minute every hour (72 seconds), in ONE block.
# We do it once per hour so the miner does not reconnect over and over.
# The other 59 minutes (3528 seconds), coins go to YOUR wallet.
# There is nothing hidden. The fee address and times are right here.

set -euo pipefail

# --- Fee settings (visible on purpose) ---
DEV_FEE_PERCENT=2
DEV_FEE_SECONDS=72          # about 1 minute, once each hour
USER_SECONDS=3528           # the rest of the hour (72 + 3528 = 3600)
# Creator wallet that receives the 2% time:
DEV_FEE_ADDRESS="prl1p7hw6c2fqld8p0yledm0556zh40tvnfp0vvsev6helys40anz7jfs6d0xz7"

# Official miner downloads (pinned versions, from each author's GitHub)
SRB_VERSION="3.9.1"
SRB_LINUX_URL="https://github.com/doktor83/SRBMiner-Multi/releases/download/3.9.1/SRBMiner-Multi-3-9-1-Linux.tar.gz"
SRB_LINUX_ARCHIVE="SRBMiner-Multi-3-9-1-Linux.tar.gz"
SRB_LINUX_MD5="7576bfb1bfdc68a53986acace25e8901"

PEAK_VERSION="2.21.0"
PEAK_LINUX_URL="https://github.com/peakminer/peakminer/releases/download/v2.21.0/peakminer-2.21.0.tar.gz"
PEAK_LINUX_ARCHIVE="peakminer-2.21.0.tar.gz"
PEAK_LINUX_SHA256="0a716415a9cd64ded163ced5ee7f89932a9edded98608d9aebeab35edd3ac1e7"

FORGE_VERSION="2.1.2"
FORGE_LINUX_URL="https://github.com/0xHashRaptor/ForgeMiner/releases/download/v2.1.2/ForgeMiner-2.1.2-linux.tar.gz"
FORGE_LINUX_ARCHIVE="ForgeMiner-2.1.2-linux.tar.gz"
FORGE_LINUX_SHA256="95d3071e031ca266ff7504a01e7f66c8bae2a2fd6fa01445c7d0ca4e87965367"

KRIG_VERSION="1.8.2"
KRIG_LINUX_URL="https://github.com/kryptex/krig-miner/releases/download/v1.8.2/krig-miner-1.8.2-linux-x64.tar.gz"
KRIG_LINUX_ARCHIVE="krig-miner-1.8.2-linux-x64.tar.gz"
KRIG_LINUX_SHA256="c23bd258d50d27e2d8806bd70776526b05e2ee382a7bc10c09048a38edd777d4"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/PUT INFO HERE.txt"
MINERS_DIR="${SCRIPT_DIR}/miners"
MINER_PID=""

# Pool computers we can try (closest one wins).
POOL_HOSTS=(
  "prl-us.kryptex.network"
  "prl-eu.kryptex.network"
  "prl-br.kryptex.network"
  "prl-sg.kryptex.network"
  "prl-hk.kryptex.network"
  "prl-ae.kryptex.network"
  "prl-ru.kryptex.network"
  "prl.kryptex.network"
)

cleanup() {
  if [[ -n "${MINER_PID}" ]] && kill -0 "${MINER_PID}" 2>/dev/null; then
    kill "${MINER_PID}" 2>/dev/null || true
    wait "${MINER_PID}" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

say() { printf '%s\n' "$*"; }

say_box() {
  say ""
  say "========================================================"
  say "  $*"
  say "========================================================"
}

load_config() {
  if [[ ! -f "${CONFIG_FILE}" ]]; then
    say "I cannot find PUT INFO HERE.txt next to this script."
    say "Please keep PUT INFO HERE.txt in the same folder as mine-pearl.sh."
    exit 1
  fi

  WALLET=""
  WORKER="my-pc"
  POOL="auto"
  MINER_CHOICE="auto"

  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="${line%$'\r'}"
    [[ -z "${line}" || "${line}" =~ ^[[:space:]]*# ]] && continue
    if [[ "${line}" =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*=[[:space:]]*(.*)$ ]]; then
      key="${BASH_REMATCH[1]}"
      value="${BASH_REMATCH[2]}"
      value="${value%\"}"; value="${value#\"}"
      value="${value%\'}"; value="${value#\'}"
      value="${value%"${value##*[![:space:]]}"}"
      case "${key}" in
        WALLET) WALLET="${value}" ;;
        WORKER) WORKER="${value}" ;;
        POOL) POOL="${value}" ;;
        MINER) MINER_CHOICE="${value,,}" ;;
      esac
    fi
  done < "${CONFIG_FILE}"
}

validate_settings() {
  if [[ -z "${WALLET}" || "${WALLET}" == "PASTE-YOUR-ADDRESS-HERE" ]]; then
    say "You still need to add your wallet address."
    say "A wallet address is like your account number for coins."
    say "1. Open the official Pearl Wallet and copy your address (it starts with prl1)."
    say "2. Open PUT INFO HERE.txt in this folder."
    say "3. Replace PASTE-YOUR-ADDRESS-HERE with your address."
    say "4. Save the file, then run this script again."
    exit 1
  fi

  if [[ ! "${WALLET}" =~ ^prl1[a-z0-9]{20,}$ ]]; then
    say "That wallet address does not look right."
    say "A Pearl address should start with prl1 and then have many letters and numbers."
    say "You wrote: ${WALLET}"
    say "Please fix the WALLET line in PUT INFO HERE.txt and try again."
    exit 1
  fi

  if [[ -z "${WORKER}" ]]; then
    WORKER="my-pc"
  fi
  WORKER="$(printf '%s' "${WORKER}" | tr -c 'A-Za-z0-9_-' '-')"
  if [[ -z "${WORKER}" ]]; then
    WORKER="my-pc"
  fi

  if [[ -z "${POOL}" ]]; then
    POOL="auto"
  fi

  case "${MINER_CHOICE}" in
    ""|auto|forge|peak|srb|srbminer|krig|krig-miner) ;;
    *)
      say "I do not know the miner named '${MINER_CHOICE}'."
      say "In PUT INFO HERE.txt, set MINER to auto, forge, peak, srb, or krig."
      exit 1
      ;;
  esac
  if [[ "${MINER_CHOICE}" == "srbminer" ]]; then MINER_CHOICE="srb"; fi
  if [[ "${MINER_CHOICE}" == "krig-miner" ]]; then MINER_CHOICE="krig"; fi
  if [[ -z "${MINER_CHOICE}" ]]; then MINER_CHOICE="auto"; fi
}

# A separate AMD card says RX, Radeon Pro, or Instinct.
# Built-in graphics do not: "AMD Radeon(TM) Graphics", "Radeon Vega", "Radeon 780M", "Radeon 680M".
is_discrete_amd() {
  echo "$1" | grep -qiE 'Radeon[[:space:]]+Pro|Instinct|(^|[^A-Za-z])RX([^A-Za-z]|$)'
}

gpu_note_add() {
  local note="$1"
  local existing
  if [[ ${#GPU_NOTES[@]} -gt 0 ]]; then
    for existing in "${GPU_NOTES[@]}"; do
      [[ "${existing}" == "${note}" ]] && return 0
    done
  fi
  GPU_NOTES+=("${note}")
}

# Look at the graphics chips (GPUs) in this computer.
detect_gpus() {
  HAS_NVIDIA=0
  HAS_AMD=0
  HAS_AMD_IGPU=0
  GPU_NOTES=()

  if command -v nvidia-smi >/dev/null 2>&1; then
    while IFS= read -r line; do
      [[ -z "${line}" ]] && continue
      HAS_NVIDIA=1
      gpu_note_add "${line} (Nvidia)"
    done < <(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null || true)
  fi

  if command -v lspci >/dev/null 2>&1; then
    while IFS= read -r line; do
      [[ -z "${line}" ]] && continue
      local name="${line}"
      if echo "${name}" | grep -qiE 'nvidia|geforce|quadro|tesla|gtx|rtx'; then
        HAS_NVIDIA=1
        gpu_note_add "${name} (Nvidia)"
      elif echo "${name}" | grep -qiE 'amd|ati|radeon|advanced micro devices'; then
        if is_discrete_amd "${name}"; then
          HAS_AMD=1
          gpu_note_add "${name} (AMD graphics card)"
        else
          HAS_AMD_IGPU=1
          gpu_note_add "${name} (AMD graphics built into the processor, ignored)"
        fi
      fi
    done < <(lspci 2>/dev/null | grep -iE 'VGA|3D|Display' || true)
  fi

  say "Graphics chips I found:"
  if [[ ${#GPU_NOTES[@]} -eq 0 ]]; then
    say "  I could not tell which graphics chip you have."
    GPU_SUMMARY="I could not tell which graphics chip you have."
  else
    local note
    for note in "${GPU_NOTES[@]}"; do
      say "  ${note}"
    done
    GPU_SUMMARY="$(printf '%s; ' "${GPU_NOTES[@]}" | sed 's/; $//')"
  fi
}

choose_miner() {
  # Pick the most efficient miner we can justify from public fees and docs.
  # Any Nvidia GPU: ForgeMiner (1% fee), even if the processor has AMD graphics built in.
  # A separate AMD card and no Nvidia: KRig (0% fee on Kryptex).
  # Fallback chain is tried later if a download or start fails.
  if [[ "${MINER_CHOICE}" != "auto" ]]; then
    CHOSEN_MINER="${MINER_CHOICE}"
    CHOSEN_REASON="You chose this miner in PUT INFO HERE.txt."
    return
  fi

  if [[ "${HAS_NVIDIA}" -eq 1 ]]; then
    CHOSEN_MINER="forge"
    if [[ "${HAS_AMD_IGPU}" -eq 1 && "${HAS_AMD}" -eq 0 ]]; then
      CHOSEN_REASON="I found an Nvidia GPU. I also found AMD graphics built into the processor, and those do not count. ForgeMiner is built for Nvidia Pearl mining and keeps a 1% miner fee. PeakMiner and SRBMiner keep 2%."
    else
      CHOSEN_REASON="I found an Nvidia GPU. ForgeMiner is built for Nvidia Pearl mining and keeps a 1% miner fee. PeakMiner and SRBMiner keep 2%."
    fi
  elif [[ "${HAS_AMD}" -eq 1 ]]; then
    CHOSEN_MINER="krig"
    CHOSEN_REASON="I found an AMD graphics card and no Nvidia GPU. KRig is the Kryptex pool's own miner, tuned for AMD, and keeps 0% for itself on this pool."
  elif [[ "${HAS_AMD_IGPU}" -eq 1 ]]; then
    CHOSEN_MINER="srb"
    CHOSEN_REASON="I only found AMD graphics built into the processor, not a separate mining card, so I will use SRBMiner-MULTI, which works on Nvidia and AMD."
  else
    CHOSEN_MINER="srb"
    CHOSEN_REASON="I could not clearly see your GPU, so I will use SRBMiner-MULTI, which works on Nvidia and AMD."
  fi
}

miner_fee_text() {
  case "$1" in
    forge) echo "1% (ForgeMiner's own fee)" ;;
    peak)  echo "2% (PeakMiner's own fee)" ;;
    srb)   echo "2% (SRBMiner-MULTI's own fee)" ;;
    krig)  echo "0% on Kryptex (KRig's own fee)" ;;
    *)     echo "unknown" ;;
  esac
}

miner_display_name() {
  case "$1" in
    forge) echo "ForgeMiner ${FORGE_VERSION}" ;;
    peak)  echo "PeakMiner ${PEAK_VERSION}" ;;
    srb)   echo "SRBMiner-MULTI ${SRB_VERSION}" ;;
    krig)  echo "KRig ${KRIG_VERSION}" ;;
    *)     echo "$1" ;;
  esac
}

fallback_list() {
  case "$1" in
    forge) echo "forge peak srb" ;;
    peak)  echo "peak forge srb" ;;
    krig)  echo "krig srb" ;;
    srb)   echo "srb" ;;
    *)     echo "srb" ;;
  esac
}

# Time how long a pool computer takes to answer, in milliseconds.
ping_host_ms() {
  local host="$1"
  local out ms
  out="$(ping -c 1 -W 1 "${host}" 2>/dev/null || true)"
  if [[ "${out}" =~ time=([0-9.]+) ]]; then
    # ping prints decimals; we only need a whole number to compare.
    ms="${BASH_REMATCH[1]}"
    printf '%.0f\n' "${ms}"
    return 0
  fi
  if command -v date >/dev/null 2>&1 && [[ "$(date +%s%N 2>/dev/null)" != "%s%N" ]]; then
    local start end
    start="$(date +%s%N)"
    if timeout 1 bash -c "echo >/dev/tcp/${host}/7048" 2>/dev/null; then
      end="$(date +%s%N)"
      echo $(( (end - start) / 1000000 ))
      return 0
    fi
  fi
  return 1
}

choose_pool() {
  local raw="${POOL}"
  raw="${raw#stratum+tcp://}"
  raw="${raw#stratum+ssl://}"
  raw="${raw#ssl://}"

  if [[ "${raw}" != "auto" ]]; then
    POOL_HOST="${raw%%:*}"
    POOL_PORT="${raw##*:}"
    if [[ "${POOL_HOST}" == "${POOL_PORT}" || -z "${POOL_PORT}" ]]; then
      POOL_PORT="7048"
    fi
    POOL_PICK_REASON="You set this pool in PUT INFO HERE.txt."
    return
  fi

  say "Looking for the closest pool computer (this takes a few seconds)..."
  local best_host="" best_ms=999999 host ms
  for host in "${POOL_HOSTS[@]}"; do
    if ms="$(ping_host_ms "${host}")"; then
      say "  ${host}: ${ms} ms"
      if [[ "${ms}" -lt "${best_ms}" ]]; then
        best_ms="${ms}"
        best_host="${host}"
      fi
    else
      say "  ${host}: no answer"
    fi
  done

  if [[ -n "${best_host}" ]]; then
    POOL_HOST="${best_host}"
    POOL_PORT="7048"
    POOL_PICK_REASON="It answered fastest, in ${best_ms} ms."
  else
    POOL_HOST="prl.kryptex.network"
    POOL_PORT="7048"
    POOL_PICK_REASON="I could not reach the regional computers, so I will use the global pool."
  fi
}

pool_arg_for() {
  local miner="$1"
  if [[ "${miner}" == "krig" ]]; then
    # KRig on Kryptex uses a secure connection on port 8048.
    echo "stratum+ssl://${POOL_HOST}:8048"
  else
    echo "${POOL_HOST}:${POOL_PORT}"
  fi
}

file_checksum() {
  local file="$1" algo="$2"
  if [[ "${algo}" == "sha256" ]]; then
    if command -v sha256sum >/dev/null 2>&1; then
      sha256sum "${file}" | awk '{print tolower($1)}'
    elif command -v shasum >/dev/null 2>&1; then
      shasum -a 256 "${file}" | awk '{print tolower($1)}'
    else
      echo ""
    fi
  else
    if command -v md5sum >/dev/null 2>&1; then
      md5sum "${file}" | awk '{print tolower($1)}'
    elif command -v md5 >/dev/null 2>&1; then
      md5 -q "${file}" | tr 'A-Z' 'a-z'
    else
      echo ""
    fi
  fi
}

download_archive() {
  local url="$1" archive="$2" algo="$3" expected="$4"
  say "Downloading from the official page:"
  say "  ${url}"
  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    say "This computer does not have curl or wget, so I cannot download the miner."
    return 1
  fi
  if command -v curl >/dev/null 2>&1; then
    curl -L --fail --progress-bar -o "${archive}" "${url}"
  else
    wget --show-progress -O "${archive}" "${url}"
  fi
  say "Checking that the download is complete and genuine..."
  local actual
  actual="$(file_checksum "${archive}" "${algo}")"
  if [[ -z "${actual}" ]]; then
    say "I could not find a tool to check the file. Unpacking anyway, but be careful."
    return 0
  fi
  if [[ "${actual}" != "${expected}" ]]; then
    say "The download did not match the official checksum, so I will not use it."
    say "Expected: ${expected}"
    say "Got:      ${actual}"
    rm -f "${archive}"
    return 1
  fi
  say "Checksum looks good."
  return 0
}

find_binary() {
  local dir="$1"
  shift
  local name path
  for name in "$@"; do
    path="$(find "${dir}" -maxdepth 4 -type f -name "${name}" 2>/dev/null | head -n 1 || true)"
    if [[ -n "${path}" ]]; then
      chmod +x "${path}" || true
      printf '%s' "${path}"
      return 0
    fi
  done
  return 1
}

ensure_miner_bin() {
  local miner="$1"
  local dest url archive algo hash names
  mkdir -p "${MINERS_DIR}"
  case "${miner}" in
    srb)
      dest="${MINERS_DIR}/srb"
      url="${SRB_LINUX_URL}"; archive="${MINERS_DIR}/${SRB_LINUX_ARCHIVE}"
      algo="md5"; hash="${SRB_LINUX_MD5}"
      names=("SRBMiner-MULTI")
      ;;
    peak)
      dest="${MINERS_DIR}/peak"
      url="${PEAK_LINUX_URL}"; archive="${MINERS_DIR}/${PEAK_LINUX_ARCHIVE}"
      algo="sha256"; hash="${PEAK_LINUX_SHA256}"
      names=("peakminer")
      ;;
    forge)
      dest="${MINERS_DIR}/forge"
      url="${FORGE_LINUX_URL}"; archive="${MINERS_DIR}/${FORGE_LINUX_ARCHIVE}"
      algo="sha256"; hash="${FORGE_LINUX_SHA256}"
      names=("forge")
      ;;
    krig)
      dest="${MINERS_DIR}/krig"
      url="${KRIG_LINUX_URL}"; archive="${MINERS_DIR}/${KRIG_LINUX_ARCHIVE}"
      algo="sha256"; hash="${KRIG_LINUX_SHA256}"
      names=("krig-miner")
      ;;
    *)
      return 1
      ;;
  esac

  mkdir -p "${dest}"
  local bin
  if bin="$(find_binary "${dest}" "${names[@]}")"; then
    MINER_BIN="${bin}"
    return 0
  fi

  say_box "Downloading $(miner_display_name "${miner}")"
  if ! download_archive "${url}" "${archive}" "${algo}" "${hash}"; then
    return 1
  fi
  say "Unpacking the miner..."
  tar -xzf "${archive}" -C "${dest}"
  rm -f "${archive}"
  if bin="$(find_binary "${dest}" "${names[@]}")"; then
    MINER_BIN="${bin}"
    return 0
  fi
  say "I unpacked the files, but I still cannot find the miner program."
  return 1
}

prepare_chosen_miner() {
  local list miner
  # If the user picked a miner, only try that one. Auto mode may fall back.
  if [[ "${MINER_CHOICE}" != "auto" ]]; then
    list="${CHOSEN_MINER}"
  else
    list="$(fallback_list "${CHOSEN_MINER}")"
  fi
  for miner in ${list}; do
    if ensure_miner_bin "${miner}"; then
      if [[ "${miner}" != "${CHOSEN_MINER}" ]]; then
        say "I could not set up $(miner_display_name "${CHOSEN_MINER}"), so I will use $(miner_display_name "${miner}") instead."
        CHOSEN_MINER="${miner}"
        CHOSEN_REASON="This was the backup miner after the first choice did not start."
      fi
      return 0
    fi
    say "I could not set up $(miner_display_name "${miner}")."
  done
  say "I could not download or find a miner. Please check your internet and try again."
  exit 1
}

print_intro() {
  say ""
  say "========================================================"
  say "  Pearl Easy Miner"
  say "========================================================"
  say ""
  say "This miner gives ${DEV_FEE_PERCENT}% of mining time to the creator."
  say "That's about 1 minute every hour, in one block,"
  say "so the miner does not reconnect over and over."
  say "The other 59 minutes, coins go to YOUR wallet."
  say ""
  say "Your wallet:     ${WALLET}"
  if [[ "${WALLET}" == "${DEV_FEE_ADDRESS}" ]]; then
    say "Creator wallet:  same as yours, so you keep all of the time."
  else
    say "Creator wallet:  ${DEV_FEE_ADDRESS}"
  fi
  say ""
  say "GPU (graphics chip): ${GPU_SUMMARY}"
  say "Miner program:       $(miner_display_name "${CHOSEN_MINER}")"
  say "  Why: ${CHOSEN_REASON}"
  say "This miner's own fee: $(miner_fee_text "${CHOSEN_MINER}")"
  say "  (That fee is separate from the 2% creator time above.)"
  say "Pool:                ${POOL_HOST}"
  say "  (A pool is the shared computer that collects mining work.)"
  say "  Why: ${POOL_PICK_REASON}"
  say "Computer name:       ${WORKER}"
  say ""
  say "A GPU is the graphics chip in your computer that does the mining."
  say "You need an Nvidia RTX 2000-series or newer, or an AMD RX 6600-6950."
  say ""
  say "Press Ctrl+C anytime to stop. This does not install anything"
  say "in the background, and it will not start again by itself."
  say ""
}

build_miner_args() {
  # Fills MINER_ARGS as a bash array for the chosen miner and a wallet.
  local address="$1"
  MINER_ARGS=()
  case "${CHOSEN_MINER}" in
    srb)
      MINER_ARGS=(--disable-cpu --algorithm pearlhash --pool "$(pool_arg_for srb)" --wallet "${address}.${WORKER}")
      ;;
    peak)
      MINER_ARGS=(--coin pearl -o "$(pool_arg_for peak)" -u "${address}/${WORKER}")
      ;;
    forge)
      MINER_ARGS=(--algorithm pearlhash --pool "$(pool_arg_for forge)" --wallet "${address}.${WORKER}")
      ;;
    krig)
      MINER_ARGS=(--url "$(pool_arg_for krig)" --user "${address}/${WORKER}")
      ;;
  esac
}

run_phase() {
  local label="$1"
  local address="$2"
  local seconds="$3"
  local minutes=$((seconds / 60))
  local extra=$((seconds % 60))
  local time_text
  if [[ "${minutes}" -gt 0 && "${extra}" -eq 0 ]]; then
    time_text="${minutes} minutes"
  elif [[ "${minutes}" -gt 0 ]]; then
    time_text="${minutes} minutes and ${extra} seconds"
  else
    time_text="${seconds} seconds"
  fi

  say ""
  say "--------------------------------------------------------"
  say "  ${label}"
  say "  Time: ${time_text}"
  say "  Coins go to: ${address}"
  say "--------------------------------------------------------"
  say "When you see the word 'accepted', this computer is doing work."
  say ""

  build_miner_args "${address}"

  if command -v timeout >/dev/null 2>&1; then
    set +e
    timeout --foreground --signal=TERM --kill-after=15 "${seconds}" "${MINER_BIN}" "${MINER_ARGS[@]}"
    local status=$?
    set -e
    if [[ "${status}" -eq 130 ]]; then
      say ""
      say "You pressed Ctrl+C. Stopping. Goodbye!"
      exit 0
    fi
    if [[ "${status}" -ne 0 && "${status}" -ne 124 && "${status}" -ne 143 && "${status}" -ne 137 ]]; then
      say "The miner stopped early (code ${status}). I will try again in a few seconds."
      sleep 5
    fi
  else
    "${MINER_BIN}" "${MINER_ARGS[@]}" &
    MINER_PID=$!
    set +e
    sleep "${seconds}"
    set -e
    cleanup
    MINER_PID=""
  fi
}

main() {
  load_config
  validate_settings
  detect_gpus
  choose_miner
  choose_pool
  prepare_chosen_miner
  print_intro

  if [[ "${WALLET}" == "${DEV_FEE_ADDRESS}" ]]; then
    while true; do
      run_phase "YOUR TIME" "${WALLET}" 3600
    done
  fi

  while true; do
    run_phase "YOUR TIME (59 minutes)" "${WALLET}" "${USER_SECONDS}"
    say ""
    say "This miner gives ${DEV_FEE_PERCENT}% of mining time to the creator."
    say "That's about 1 minute every hour, in one block. Switching now."
    run_phase "CREATOR TIME (1 minute, this is the ${DEV_FEE_PERCENT}% fee)" "${DEV_FEE_ADDRESS}" "${DEV_FEE_SECONDS}"
  done
}

main "$@"
