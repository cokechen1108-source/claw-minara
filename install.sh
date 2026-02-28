#!/usr/bin/env bash
# =============================================================================
# OpenClaw + Minara 一键安装脚本
# 支持: macOS、Linux（含 VPS）；Windows 需在 WSL2 内运行。
# 仓库: OpenClaw https://github.com/openclaw/openclaw
#       Minara 技能 https://github.com/Minara-AI/openclaw-skill (或 clawhub install minara)
# 安装后使用 Minara 作为 LLM，并引导用户注册/登录 Minara、填写 API。
# =============================================================================
set -e

OPENCLAW_REPO="${OPENCLAW_REPO:-https://github.com/openclaw/openclaw}"
MINARA_SKILL_SOURCE="${MINARA_SKILL_SOURCE:-clawhub}"
MINARA_LLM_BASE_URL="${MINARA_LLM_BASE_URL:-https://api-developer.minara.ai/v1}"
OPENCLAW_CONFIG="${OPENCLAW_CONFIG:-$HOME/.openclaw/openclaw.json}"
OPENCLAW_ENV="${OPENCLAW_ENV:-$HOME/.openclaw/.env}"
OPENCLAW_WORKSPACE="${OPENCLAW_WORKSPACE:-$HOME/.openclaw/workspace}"

DRY_RUN=false

red()   { printf '\033[0;31m%s\033[0m\n' "$*"; }
green() { printf '\033[0;32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[1;33m%s\033[0m\n' "$*"; }
info()  { printf '\033[0;36m%s\033[0m\n' "$*"; }

check_node() {
  if ! command -v node &>/dev/null; then
    red "未检测到 Node.js。请先安装 Node.js >= 22: https://nodejs.org/"
    exit 1
  fi
  local v
  v=$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo "0")
  if [[ "${v}" -lt 22 ]]; then
    if [[ "$DRY_RUN" == true ]]; then
      yellow "当前 Node 版本 $(node -v) 低于 22；干跑仅验证配置合并逻辑。"
    else
      red "需要 Node.js >= 22，当前: $(node -v)"
      exit 1
    fi
  else
    green "Node.js 版本: $(node -v)"
  fi
}

install_openclaw() {
  if [[ "$DRY_RUN" == true ]]; then return 0; fi
  info "正在安装 OpenClaw 全局 CLI..."
  npm install -g openclaw@latest
  green "OpenClaw 安装完成: $(command -v openclaw)"
}

install_minara_cli() {
  if [[ "$DRY_RUN" == true ]]; then return 0; fi
  info "正在安装 Minara CLI..."
  npm install -g minara
  green "Minara CLI 安装完成: $(command -v minara)"
}

run_onboard() {
  if [[ "$DRY_RUN" == true ]]; then return 0; fi
  if [[ ! -f "$OPENCLAW_CONFIG" ]]; then
    info "未检测到 OpenClaw 配置文件，将启动配置向导..."
    info "在「模型/认证」步骤可选择 Custom Provider 稍后配置 Minara，或先选其他模型完成向导。"
    openclaw onboard --install-daemon
  else
    info "检测到已有配置: $OPENCLAW_CONFIG"
    read -r -p "是否仍要运行配置向导? (y/N): " ans
    if [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]]; then
      openclaw onboard --install-daemon
    fi
  fi
}

install_minara_skill() {
  if [[ "$DRY_RUN" == true ]]; then return 0; fi
  info "正在安装 Minara 技能..."
  local skills_dir="${OPENCLAW_WORKSPACE}/skills"
  mkdir -p "$skills_dir"
  if [[ -d "$skills_dir/minara" ]]; then
    green "Minara 技能已存在: $skills_dir/minara"
    return
  fi
  if command -v clawhub &>/dev/null; then
    clawhub install minara && return
  fi
  local parent_dir
  parent_dir="$(dirname "$skills_dir")"
  (cd "$parent_dir" && git clone --depth 1 https://github.com/Minara-AI/skills.git _minara_repo 2>/dev/null) || true
  if [[ -d "$parent_dir/_minara_repo/skills/minara" ]]; then
    cp -R "$parent_dir/_minara_repo/skills/minara" "$skills_dir/"
    rm -rf "$parent_dir/_minara_repo"
    green "Minara 技能已安装到: $skills_dir/minara"
    return
  fi
  rm -rf "$parent_dir/_minara_repo" 2>/dev/null || true
  (cd "$parent_dir" && git clone --depth 1 https://github.com/Minara-AI/openclaw-skill.git _minara_repo 2>/dev/null) || true
  if [[ -d "$parent_dir/_minara_repo/skills/minara" ]]; then
    cp -R "$parent_dir/_minara_repo/skills/minara" "$skills_dir/"
    green "Minara 技能已安装到: $skills_dir/minara"
  else
    yellow "请稍后手动执行: clawhub install minara 或将 Minara 技能复制到 $skills_dir/minara"
  fi
  rm -rf "$parent_dir/_minara_repo" 2>/dev/null || true
}

get_minara_config_json() {
  local base_url="${1:-https://api-developer.minara.ai/v1}"
  cat <<EOF
{
  "models": {
    "mode": "merge",
    "providers": {
      "minara": {
        "baseUrl": "$base_url",
        "apiKey": "\${MINARA_API_KEY}",
        "api": "openai-completions",
        "models": [
          { "id": "chat", "name": "Minara Chat" }
        ]
      }
    }
  },
  "agents": {
    "defaults": {
      "model": {
        "primary": "minara/chat"
      },
      "models": {
        "minara/chat": { "alias": "Minara" }
      }
    }
  },
  "skills": {
    "entries": {
      "minara": {
        "enabled": true
      }
    }
  },
  "channels": {
    "whatsapp": {
      "enabled": true,
      "dmPolicy": "pairing"
    }
  }
}
EOF
}

merge_minara_config() {
  local config_file="$OPENCLAW_CONFIG"
  if [[ ! -f "$config_file" ]]; then
    yellow "配置文件不存在: $config_file，跳过合并。请先运行 openclaw onboard。"
    return 0
  fi
  local tmp_json
  tmp_json=$(mktemp)
  get_minara_config_json "$MINARA_LLM_BASE_URL" > "$tmp_json"
  local merge_script
  merge_script=$(mktemp)
  cat > "$merge_script" <<'NODESCRIPT'
const fs = require('fs');
const path = process.argv[2];
const mergePath = process.argv[3];
let raw = fs.readFileSync(path, 'utf8');
raw = raw.replace(/\/\/[^\n]*/g, '').replace(/\/\*[\s\S]*?\*\//g, '').replace(/,(\s*[}\]])/g, '$1');
let existing = {};
try { existing = JSON.parse(raw); } catch (e) { process.exitCode = 1; throw e; }
const minara = JSON.parse(fs.readFileSync(mergePath, 'utf8'));
function deepMerge(target, src) {
  for (const k of Object.keys(src)) {
    if (src[k] != null && typeof src[k] === 'object' && !Array.isArray(src[k]) &&
        target[k] != null && typeof target[k] === 'object' && !Array.isArray(target[k])) {
      deepMerge(target[k], src[k]);
    } else {
      target[k] = src[k];
    }
  }
}
deepMerge(existing, minara);
fs.writeFileSync(path, JSON.stringify(existing, null, 2));
NODESCRIPT
  if node "$merge_script" "$config_file" "$tmp_json" 2>/dev/null; then
    green "已合并 Minara 配置到 $config_file"
  else
    yellow "自动合并失败。请手动将 minara-config-snippet.json 内容合并进 $config_file"
    cp "$tmp_json" "$(dirname "$config_file")/minara-config-snippet.json" 2>/dev/null || true
  fi
  rm -f "$tmp_json" "$merge_script"
}

setup_env_placeholder() {
  if [[ "$DRY_RUN" == true ]]; then return 0; fi
  mkdir -p "$(dirname "$OPENCLAW_ENV")"
  if [[ -f "$OPENCLAW_ENV" ]] && grep -q 'MINARA_API_KEY' "$OPENCLAW_ENV" 2>/dev/null; then
    info "已存在 MINARA_API_KEY 配置"
    return
  fi
  {
    echo ""
    echo "# Minara API Key（登录 Minara 后在控制台获取）"
    echo "# 填写后保存，Gateway 会自动热加载"
    echo "# MINARA_API_KEY=sk-minara-xxxx"
  } >> "$OPENCLAW_ENV"
  green "已在 $OPENCLAW_ENV 添加 MINARA_API_KEY 占位"
}

# 默认启用 WhatsApp 渠道并调起扫码登录（配置 channel 时默认选择扫描 WhatsApp 二维码）
run_whatsapp_qr_login() {
  if [[ "$DRY_RUN" == true ]]; then return 0; fi
  if [[ ! -f "$OPENCLAW_CONFIG" ]]; then
    return 0
  fi
  info "已默认启用 WhatsApp 渠道（channels.whatsapp.enabled: true）。"
  if [[ -t 0 ]]; then
    read -r -p "是否现在扫描 WhatsApp 二维码以链接设备？[Y/n]: " ans
    if [[ -z "$ans" || "${ans,,}" == "y" || "${ans,,}" == "yes" ]]; then
      info "正在调起 WhatsApp 扫码登录（若 Gateway 未运行，请先另开终端执行 openclaw gateway）..."
      openclaw channels login --channel whatsapp
    fi
  else
    info "非交互模式：请稍后执行 openclaw channels login --channel whatsapp 扫描二维码"
  fi
}

print_next_steps() {
  echo ""
  green "========== 安装完成 =========="
  echo ""
  yellow "下一步（使用 Minara 作为 LLM）："
  echo "  1. 注册/登录 Minara："
  echo "     minara login"
  echo ""
  echo "  2. 在 Minara 控制台获取 API Key（格式如 sk-minara-xxxx），然后任选一种方式填写："
  echo "     • 方式 A：编辑 $OPENCLAW_ENV，取消注释并填入："
  echo "       MINARA_API_KEY=sk-minara-xxxx"
  echo "     • 方式 B：在 $OPENCLAW_CONFIG 的 skills.entries.minara 下添加 apiKey，"
  echo "       并在 models.providers.minara 中可使用 apiKey 引用环境变量或直接写 key"
  echo ""
  echo "  3. 启动/重启 Gateway（若未运行）："
  echo "     openclaw gateway --port 18789 --verbose"
  echo "     或若已配置 daemon：openclaw gateway start"
  echo ""
  echo "  4. WhatsApp 已默认启用。若尚未扫码链接设备，请执行："
  echo "     openclaw channels login --channel whatsapp"
  echo "     二维码会出现在终端或 Control UI (http://127.0.0.1:18789)"
  echo ""
  echo "  5. 在聊天中切换模型为 Minara（若未设为默认）："
  echo "     /model minara/chat"
  echo ""
  info "OpenClaw 文档: https://docs.openclaw.ai"
  info "Minara 文档:   https://minara.ai/docs"
  echo ""
}

main() {
  # 解析 --dry-run
  for arg in "$@"; do
    if [[ "$arg" == "--dry-run" || "$arg" == "-n" ]]; then
      DRY_RUN=true
      break
    fi
  done

  echo ""
  if [[ "$DRY_RUN" == true ]]; then
    info "===== OpenClaw + Minara 安装脚本 [干跑测试] ====="
    echo ""
    check_node
    local test_dir
    test_dir="$(pwd)/.clawminara-dry-run-$$"
    mkdir -p "$test_dir"
    OPENCLAW_CONFIG="$test_dir/openclaw.json"
    OPENCLAW_ENV="$test_dir/.env"
    OPENCLAW_WORKSPACE="$test_dir/workspace"
    echo "{}" > "$OPENCLAW_CONFIG"
    info "使用临时配置: $OPENCLAW_CONFIG"
    merge_minara_config
    if [[ -f "$OPENCLAW_CONFIG" ]]; then
      green "合并后的配置内容："
      cat "$OPENCLAW_CONFIG" | head -80
      echo ""
      if grep -q 'minara' "$OPENCLAW_CONFIG" 2>/dev/null && grep -q 'whatsapp' "$OPENCLAW_CONFIG" 2>/dev/null; then
        green "干跑测试通过：配置合并正常，未执行任何全局安装。"
      else
        yellow "干跑完成，但合并可能不完整，请检查上方输出。"
      fi
      info "临时目录可手动查看或删除: $test_dir"
    fi
    echo ""
    return 0
  fi

  info "===== OpenClaw + Minara 一键安装 ====="
  echo ""
  check_node
  install_openclaw
  install_minara_cli
  run_onboard
  install_minara_skill
  merge_minara_config
  setup_env_placeholder
  run_whatsapp_qr_login
  print_next_steps
}

main "$@"
