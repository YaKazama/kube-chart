#!/usr/bin/env bash
# @author: Ya Kazama <kazamaya.y@gmail.com>
# @date  : 2026-12-28 21:05:27
# @assisted: AI (GitHub Copilot)
#
# 打包并发布 Helm Chart：通过 --url 上传到 Nginx 上传/下载站点或 Docker Registry，
# 配合 --ngx-k 或站点用户名和密码认证。
# 参考 release/v1.34 分支的 auto-publish.sh。

set -euo pipefail

HELM_BIN="${HELM_BIN:-helm}"

_PKG_DIR=""

function cleanup() {
    if [[ -n "${_PKG_DIR}" && -d "${_PKG_DIR}" ]]; then
        rm -rf "${_PKG_DIR}"
    fi
}

function parse_login() {
    local login="$1"
    if [[ "${login}" != *:* || -z "${login%%:*}" || -z "${login#*:}" ]]; then
        echo "凭据格式必须为 USER:PASS。" >&2
        exit 1
    fi
}

function parse_chart_field() {
    local field="$1"
    sed -n "s/^${field}:[[:space:]]*//p" Chart.yaml | head -n 1 | sed 's/[[:space:]]*#.*$//' | tr -d '"'
}

function parse_positional_args() {
    if [[ "$#" -gt 1 ]]; then
        echo "仅支持指定一个 Helm Chart 目录。" >&2
        exit 1
    fi
    _FOLDER="${1:-}"
}

function show_version() {
    if [[ "${_VERSION}" == "True" ]]; then
        echo "version: ${__version__}"
        exit 0
    fi
}

function check_options() {
    if [[ -z "${_FOLDER}" ]]; then
        Usage
    fi
    if [[ -z "${_URL}" ]]; then
        echo "发布地址未指定，--url 参数必填！" >&2
        exit 1
    fi
    case "${_URL}" in
        oci://*|http://*|https://*) ;;
        *)
            echo "--url 仅支持 http://、https:// 或 oci:// 地址。" >&2
            exit 1
            ;;
    esac
}

function normalize_options() {
    if [[ -n "${_AUTH}" ]]; then
        parse_login "${_AUTH}"
    fi
    _URL="${_URL%/}"
    if [[ "${_URL}" == oci://* ]]; then
        local remote="${_URL#oci://}"
        if [[ "${remote}" != */* || -z "${remote%%/*}" || -z "${remote#*/}" ]]; then
            echo "OCI 发布地址需包含仓库路径，例如 oci://registry.example.com/charts。" >&2
            exit 1
        fi
    fi
}

function package_chart() {
    cd "${_FOLDER}" || exit 1

    command -v "${HELM_BIN}" >/dev/null 2>&1 || {
        echo "command: helm not found, please install it first." >&2
        exit 1
    }
    [[ -f "Chart.yaml" ]] || {
        echo "Chart.yaml missing." >&2
        exit 1
    }

    _CHART_NAME="$(parse_chart_field name)"
    _CHART_VERSION="$(parse_chart_field version)"
    [[ -n "${_CHART_NAME}" && -n "${_CHART_VERSION}" ]] || {
        echo "Chart.yaml 缺少 name 或 version。" >&2
        exit 1
    }

    # -u: 本地未执行 helm dependency update 时仍可完成打包
    "${HELM_BIN}" package . -u -d "${_PKG_DIR}" >/dev/null || exit 1
    _PACKAGE="${_PKG_DIR}/${_CHART_NAME}-${_CHART_VERSION}.tgz"
    [[ -f "${_PACKAGE}" ]] || {
        echo "helm package 未生成 ${_PACKAGE}。" >&2
        exit 1
    }
}

function publish_nginx() {
    cd "${_PKG_DIR}" || exit 1

    local -a get_args=(-fsS)
    local -a put_args=(-fsS -XPUT)
    if [[ -n "${_AUTH}" ]]; then
        get_args+=(-u "${_AUTH}")
        put_args+=(-u "${_AUTH}")
    fi
    if [[ -n "${_NGX_K}" ]]; then
        put_args+=(-H "NGX-K: ${_NGX_K}")
    fi

    if curl "${get_args[@]}" -o index.yaml "${_URL}/index.yaml" 2>/dev/null; then
        "${HELM_BIN}" repo index --merge index.yaml --url "${_URL}" .
    else
        "${HELM_BIN}" repo index . --url "${_URL}"
    fi

    curl "${put_args[@]}" "${_URL}/upload/${_CHART_NAME}-${_CHART_VERSION}.tgz" --data-binary "@${_PACKAGE}"
    curl "${put_args[@]}" "${_URL}/upload/index.yaml" --data-binary @index.yaml
}

function publish_registry() {
    local registry="${_URL#oci://}"
    registry="${registry%%/*}"

    if [[ -n "${_AUTH}" ]]; then
        printf '%s' "${_AUTH#*:}" | "${HELM_BIN}" registry login "${registry}" -u "${_AUTH%%:*}" --password-stdin
    fi
    "${HELM_BIN}" push "${_PACKAGE}" "${_URL}"
}

function publish() {
    case "${_URL}" in
        oci://*) publish_registry ;;
        *)       publish_nginx    ;;
    esac
}

function main() {
    if [[ -z "${1:-}" || "${1:-}" =~ ^(-h|--help)$ ]]; then Usage; fi

    # default values
    local __version__="v0.1.0"
    local _VERSION="False"
    local _FOLDER=""
    local _URL=""
    local _AUTH=""
    local _NGX_K=""
    local _CHART_NAME=""
    local _CHART_VERSION=""
    local _PACKAGE=""

    local ARGS
    local ARGS_SHORT='hu:a:k:V'
    local ARGS_LONG='help,version,url:,auth:,ngx-k:'
    ARGS=$(getopt -o "${ARGS_SHORT}" --long "${ARGS_LONG}" -n "$0" -- "$@")
    eval set -- "${ARGS}"

    while :
    do
        case "$1" in
            -h|--help)              Usage                         ;;
            -V|--version)           _VERSION="True";    shift 1   ;;
            -u|--url)               _URL="$2";          shift 2   ;;
            -a|--auth)              _AUTH="$2";         shift 2   ;;
            -k|--ngx-k)             _NGX_K="$2";        shift 2   ;;
            --)                     shift;              break     ;;
            *)                      Usage                         ;;
        esac
    done

    # positional args
    parse_positional_args "$@"

    # display version
    show_version

    # setting: check or set default value
    check_options
    normalize_options

    # execute
    _PKG_DIR="$(mktemp -d)"
    trap cleanup EXIT
    package_chart
    publish

    echo "Published ${_CHART_NAME}-${_CHART_VERSION}.tgz"
}

function Usage() {
    echo "Features: "
    echo "  打包并发布 Helm Chart 到 Nginx 上传/下载站点或 Docker Registry"
    echo ""
    echo "Usage: bash $0 <Helm Chart> [Flags]"
    echo ""
    echo "Flags:"
    echo "  -u, --url <URL>               发布地址：http(s):// 为 Nginx 站点，oci://<registry>/<repository> 为 Docker Registry"
    echo "  -a, --auth <USER:PASS>        上传用户名和密码"
    echo "  -k, --ngx-k <TOKEN>           Nginx 上传时使用的自定义请求头 NGX-K 值"
    echo ""
    echo "Global Flags:"
    echo "  -h, --help                    help info"
    echo "  -V, --version                 show version"
    exit 0
}

# main
main "$@"
