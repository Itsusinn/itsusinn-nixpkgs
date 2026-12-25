{ lib
, writeShellScriptBin
, proton-ge-bin
, python3
, coreutils
, findutils
, gnugrep
, gnused
, gawk
, steam-run-free
}:

let
  # 不把 /tmp 隔离到私有 tmpfs，让 --prefix /tmp/... 等路径与宿主一致。
  steam-run = steam-run-free.override { privateTmp = false; };
in
writeShellScriptBin "proton-ge" ''
  set -euo pipefail

  export PATH="${lib.makeBinPath [ python3 coreutils findutils gnugrep gnused gawk ]}:''${PATH:-}"

  proton="${proton-ge-bin.steamcompattool}/proton"
  prefix="''${PROTON_GE_PREFIX:-$HOME/.local/share/proton/prefixes/default}"
  client="''${STEAM_COMPAT_CLIENT_INSTALL_PATH:-$HOME/.local/share/Steam}"

  usage() {
    echo "用法: proton-ge [--prefix <目录>] <程序.exe> [参数...]"
    echo
    echo "环境变量:"
    echo "  PROTON_GE_PREFIX                 默认前缀目录（默认 ~/.local/share/proton/prefixes/default）"
    echo "  STEAM_COMPAT_CLIENT_INSTALL_PATH Steam 安装目录（默认 ~/.local/share/Steam）"
    echo "  PROTON_LOG=1                     写入 Proton 日志到 ~/steam-<appid>.log"
  }

  while [ "$#" -gt 0 ]; do
    case "$1" in
      -p|--prefix)
        if [ "$#" -lt 2 ]; then
          echo "proton-ge: --prefix 需要一个目录参数" >&2
          exit 2
        fi
        prefix="$2"
        shift 2
        ;;
      --prefix=*)
        prefix="''${1#--prefix=}"
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      --)
        shift
        break
        ;;
      *)
        break
        ;;
    esac
  done

  if [ "$#" -eq 0 ]; then
    usage >&2
    exit 2
  fi

  mkdir -p "$prefix"
  export STEAM_COMPAT_DATA_PATH="$prefix"
  export STEAM_COMPAT_CLIENT_INSTALL_PATH="$client"
  # Proton 假定宿主提供 Steam Linux Runtime 的图形/音频/Vulkan 共享库；
  # 直接运行会连 Python 导入时加载 libvulkan.so.1 都失败。通过 steam-run-free
  # 在 Steam 同款 FHS 环境中启动 Proton。
  exec ${lib.getExe steam-run} "$proton" run "$@"
''
