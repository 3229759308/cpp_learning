# Source this file from ~/.zshrc or ~/.bashrc:
#   source /home/xyh/cpp_learning/.script/env_setup.sh
#
# Automatically activates cpp-* CLI commands ONLY while inside this repository
# (and its subdirectories), and removes them from PATH when leaving.

if [ -n "${ZSH_VERSION:-}" ]; then
    _CPP_LEARNING_SCRIPT_DIR="$(cd -- "$(dirname -- "${(%):-%x}")" && pwd)"
elif [ -n "${BASH_VERSION:-}" ]; then
    _CPP_LEARNING_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
else
    _CPP_LEARNING_SCRIPT_DIR="/home/xyh/cpp_learning/.script"
fi

_CPP_LEARNING_ROOT="$(cd -- "${_CPP_LEARNING_SCRIPT_DIR}/.." && pwd)"
case ":${PATH}:" in
    *":${_CPP_LEARNING_SCRIPT_DIR}:"*) _CPP_LEARNING_ACTIVE=1 ;;
    *) _CPP_LEARNING_ACTIVE=0 ;;
esac

_cpp_learning_add_path() {
    case ":${PATH}:" in
        *":${_CPP_LEARNING_SCRIPT_DIR}:"*) ;;
        *) export PATH="${_CPP_LEARNING_SCRIPT_DIR}:${PATH}" ;;
    esac
}

_cpp_learning_remove_path() {
    if [ -n "${ZSH_VERSION:-}" ]; then
        path=(${path:#${_CPP_LEARNING_SCRIPT_DIR}})
    else
        local _new_path=":${PATH}:"
        _new_path="${_new_path//:${_CPP_LEARNING_SCRIPT_DIR}:/:}"
        _new_path="${_new_path#:}"
        _new_path="${_new_path%:}"
        export PATH="${_new_path}"
    fi
}

if [ -n "${ZSH_VERSION:-}" ]; then
    _cpp_learning_targets() {
        local -aU targets
        targets=(debug release)

        local cm
        while IFS= read -r cm; do
            local t
            while IFS= read -r t; do
                [[ -n "${t}" ]] && targets+=("${t}")
            done < <(sed -n 's/^[[:space:]]*add_executable([[:space:]]*\([A-Za-z0-9_.-]*\).*/\1/p' "${cm}")
        done < <(find "${_CPP_LEARNING_ROOT}/playground" "${_CPP_LEARNING_ROOT}/projects" -name CMakeLists.txt 2>/dev/null)

        compadd -a targets
    }

    _cpp_learning_presets() {
        local -a presets
        presets=(debug release)
        compadd -a presets
    }
fi

_cpp_learning_sync_env() {
    case "${PWD}/" in
        "${_CPP_LEARNING_ROOT}/"*)
            if [ "${_CPP_LEARNING_ACTIVE}" -ne 1 ]; then
                _cpp_learning_add_path
                export CPP_LEARNING_PATH="${_CPP_LEARNING_ROOT}"
                if [ -n "${ZSH_VERSION:-}" ] && (( $+functions[compdef] )); then
                    compdef _cpp_learning_targets cpp-build cpp-run
                    compdef _cpp_learning_presets cpp-clean
                fi
                _CPP_LEARNING_ACTIVE=1
            fi
            ;;
        *)
            if [ "${_CPP_LEARNING_ACTIVE}" -ne 0 ]; then
                _cpp_learning_remove_path
                unset CPP_LEARNING_PATH
                if [ -n "${ZSH_VERSION:-}" ] && (( $+functions[compdef] )); then
                    compdef -d cpp-build cpp-run cpp-clean 2>/dev/null || true
                fi
                hash -r 2>/dev/null || true
                _CPP_LEARNING_ACTIVE=0
            fi
            ;;
    esac
}

if [ -n "${ZSH_VERSION:-}" ]; then
    autoload -Uz add-zsh-hook
    add-zsh-hook chpwd _cpp_learning_sync_env
elif [ -n "${BASH_VERSION:-}" ]; then
    case ";${PROMPT_COMMAND:-};" in
        *";_cpp_learning_sync_env;"*) ;;
        *) PROMPT_COMMAND="_cpp_learning_sync_env${PROMPT_COMMAND:+;${PROMPT_COMMAND}}" ;;
    esac
fi

# Sync once immediately for the initial working directory
_cpp_learning_sync_env
