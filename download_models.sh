#!/usr/bin/env bash
# Download the model weights that are NOT stored in git.
# Safe to re-run: existing files are verified by sha256 and skipped.
set -euo pipefail

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# ---- sam2.1-tiny (transformers Sam2Model, model.safetensors) ----
# Official facebook repo, non-gated. Revision pinned to the one used in README.
SAM2_URL="https://huggingface.co/facebook/sam2.1-hiera-tiny/resolve/de431c4043854a71d8101e17995dfe596bf101a5/model.safetensors"
SAM2_SHA256="48c14467e5cf9e51870511feb72c89688e82dd74523142c0538b663e193ac2a7"
SAM2_PATH="$project_dir/models/sam2.1-tiny/model.safetensors"

# ---- big-lama (LaMa inpainting, torchscript) ----
BIG_LAMA_URL="https://github.com/enesmsahin/simple-lama-inpainting/releases/download/v0.1.0/big-lama.pt"
BIG_LAMA_SHA256="7ba7aa7ac37a4d41fdbbeba3a2af7ead18058552997e3a3cd1a3b2210c9e6b4c"
BIG_LAMA_PATH="$project_dir/models/big-lama.pt"

fetch() {
    local url="$1" dest="$2" expected="$3" name="$4"
    mkdir -p "$(dirname "$dest")"

    if [ -f "$dest" ]; then
        local actual
        actual="$(sha256sum "$dest" | awk '{print $1}')"
        if [ "$actual" = "$expected" ]; then
            echo "[skip] $name: already present and verified ($dest)"
            return 0
        fi
        echo "[warn] $name: existing file hash mismatch, re-downloading..."
    fi

    echo "[fetch] downloading $name ..."
    curl -fL --retry 3 --retry-delay 2 -o "$dest.tmp" "$url"

    local actual
    actual="$(sha256sum "$dest.tmp" | awk '{print $1}')"
    if [ "$actual" != "$expected" ]; then
        rm -f "$dest.tmp"
        echo "[error] $name: sha256 mismatch!" >&2
        echo "        expected $expected" >&2
        echo "        got      $actual" >&2
        return 1
    fi
    mv "$dest.tmp" "$dest"
    echo "[done] $name: verified and saved to $dest"
}

ok=1
fetch "$BIG_LAMA_URL" "$BIG_LAMA_PATH" "$BIG_LAMA_SHA256" "big-lama.pt" || ok=0
fetch "$SAM2_URL" "$SAM2_PATH" "$SAM2_SHA256" "sam2.1-tiny model.safetensors" || ok=0

if [ "$ok" -ne 0 ]; then
    echo "All model files are in place."
    exit 0
fi
echo "Some downloads failed; fix the network issue and re-run this script." >&2
exit 1
