set shell := ["bash", "-eu", "-c"]
set script-interpreter := ["bash", "-eu"]

export II_DIR := env("II_DIR", "")
export GREETER_DIR := env("GREETER_DIR", "")
export GPGKEY := env("GPGKEY", `cut -d: -f1 pkgs/eon-keyring/eon-trusted 2>/dev/null || true`)

root := justfile_directory()
export REPO := root / "repo/x86_64"
export DB := REPO / "eon.db.tar.zst"
export CHROOT := root / "build/chroot"
export PACMAN_CONF := root / "build/pacman.conf"
ii_pin := `sed -n 's/^_commit=.*:-\([0-9a-f]*\)}$/\1/p' pkgs/eon-ii/PKGBUILD`
ii_venv_pin := `cut -d= -f2 < <(grep '^_commit=' pkgs/eon-ii-venv/PKGBUILD)`

host_pkgs := "eon-release eon-keyring eon-base ttf-google-sans-flex otf-space-grotesk eon-ii-compat eon-ii eon-greeter eon-installer eon-desktop"
host_build := 'PKGDEST="$REPO" makepkg -fcd --noconfirm'
chroot_build := 'PKGDEST="$REPO" makechrootpkg -c -u -r "$CHROOT"'

all: pinned ii pkgs iso

[private]
[script]
pacman-conf:
    profile=profiles/desktop/pacman.conf
    if [[ -f "$PACMAN_CONF" && ! "$profile" -nt "$PACMAN_CONF" && ! justfile -nt "$PACMAN_CONF" ]]; then
        exit 0
    fi
    mkdir -p build
    temp=$(mktemp build/pacman.conf.XXXXXX)
    trap 'rm -f "$temp"' EXIT
    sed "s|^\[core\]$|[eon]\nSigLevel = Never\nServer = file://$REPO\n\n[core]|" "$profile" > "$temp"
    if [[ -d "$CHROOT/root" ]]; then
        sudo install -m644 "$temp" "$CHROOT/root/etc/pacman.conf"
    fi
    chmod 644 "$temp"
    mv -f "$temp" "$PACMAN_CONF"

[private]
repo-db:
    @if [[ ! -f "$DB" ]]; then mkdir -p "$REPO" && repo-add -q "$DB"; fi

chroot: pacman-conf repo-db
    @if [[ ! -d "$CHROOT/root" ]]; then mkdir -p "$CHROOT" build/src && sudo mkarchroot -C "$PACMAN_CONF" "$CHROOT/root" base-devel; fi

[script]
pinned: chroot
    mkdir -p -m700 build/gnupg
    key_home="$PWD/build/gnupg"
    GNUPGHOME="$key_home" gpg -q --import pkgs/keys/*.asc
    while read -r src ref args; do
        case "$src" in *://*) url=$src ;; *) url=https://aur.archlinux.org/$src.git ;; esac
        dir=build/pinned/$(basename "$url" .git)
        [[ "$(cat "$dir.done" 2>/dev/null)" != "$ref $args" ]] || continue
        [[ -d "$dir" ]] || git clone -q "$url" "$dir"
        git -C "$dir" fetch -q --tags
        git -C "$dir" checkout -q "$ref"
        if [[ -d "$dir/keys/pgp" ]]; then
            GNUPGHOME="$key_home" gpg -q --import "$dir"/keys/pgp/*.asc
        fi
        (cd "$dir" && GNUPGHOME="$key_home" {{ chroot_build }} ${args:+-- $args})
        "{{ just_executable() }}" repo
        printf '%s\n' "$ref $args" > "$dir.done"
    done < pkgs/pinned.txt
    "{{ just_executable() }}" repo

[script]
update-pins:
    temp=$(mktemp pkgs/pinned.txt.XXXXXX)
    trap 'rm -f "$temp"' EXIT
    while read -r src ref args; do
        case "$src" in *://*) url=$src ;; *) url=https://aur.archlinux.org/$src.git ;; esac
        latest=$(git ls-remote "$url" HEAD | awk '$2 == "HEAD" { print $1; exit }')
        [[ -n "$latest" ]] || { echo "Could not resolve $src" >&2; exit 1; }
        printf '%s %s%s\n' "$src" "$latest" "${args:+ $args}" >> "$temp"
    done < pkgs/pinned.txt
    ii_latest=$(git ls-remote https://github.com/Vercixx/illogical-impulse.git HEAD | awk '$2 == "HEAD" { print $1; exit }')
    greeter_latest=$(git ls-remote https://github.com/Vercixx/ii-greeter.git HEAD | awk '$2 == "HEAD" { print $1; exit }')
    [[ -n "$ii_latest" && -n "$greeter_latest" ]] || { echo 'Could not resolve upstream pins' >&2; exit 1; }
    sed -i "s/:-[[:xdigit:]]*}/:-$ii_latest}/" pkgs/eon-ii/PKGBUILD
    sed -i "s/^_commit=.*/_commit=$ii_latest/" pkgs/eon-ii-venv/PKGBUILD
    sed -i "s/:-[[:xdigit:]]*}/:-$greeter_latest}/" pkgs/eon-greeter/PKGBUILD
    mv -f "$temp" pkgs/pinned.txt

[script]
ii: chroot
    if [[ -z "$II_DIR" ]]; then
        [[ -d build/ii ]] || git clone -q https://github.com/Vercixx/illogical-impulse.git build/ii
        git -C build/ii fetch -q
        git -C build/ii checkout -q "{{ ii_pin }}"
    fi
    for dir in "${II_DIR:-build/ii}"/sdata/dist-arch/*/; do
        case "$(basename "$dir")" in
            illogical-impulse-microtex-git) continue ;;
            illogical-impulse-quickshell-git) (cd "$dir" && {{ chroot_build }}) ;;
            *) (cd "$dir" && {{ host_build }}) ;;
        esac
    done
    (cd pkgs/illogical-impulse-microtex-git && {{ chroot_build }})
    "{{ just_executable() }}" repo

[script]
pkgs: chroot
    if [[ ! -f pkgs/eon-keyring/eon.gpg ]]; then
        echo 'No signing key yet. Run: just GPGKEY=<key-id> keyring' >&2
        exit 1
    fi
    build_env=("SRCDEST=$PWD/build/src")
    if [[ -n "$II_DIR$GREETER_DIR" ]]; then
        build_env=("SRCDEST=$PWD/build/src-dev")
    fi
    if [[ -n "$II_DIR" ]]; then
        ii_commit=$(git -C "$II_DIR" rev-parse HEAD)
        build_env+=("EON_II_URL=file://$(realpath "$II_DIR")" "EON_II_COMMIT=$ii_commit")
    fi
    if [[ -n "$GREETER_DIR" ]]; then
        greeter_commit=$(git -C "$GREETER_DIR" rev-parse HEAD)
        build_env+=("EON_GREETER_URL=file://$(realpath "$GREETER_DIR")" "EON_GREETER_COMMIT=$greeter_commit")
    fi
    for pkg in {{ host_pkgs }}; do
        (cd "pkgs/$pkg" && PKGDEST="$REPO" env "${build_env[@]}" makepkg -fcd --noconfirm)
    done
    (cd pkgs/eon-ii-venv && {{ chroot_build }})
    "{{ just_executable() }}" repo

[script]
repo: repo-db
    if [[ -n "$GPGKEY" ]]; then
        for pkg in "$REPO"/*.pkg.tar.zst; do
            [[ "$pkg.sig" -nt "$pkg" ]] || gpg --yes --detach-sign --no-armor -u "$GPGKEY" "$pkg"
        done
        sign=(--sign --key "$GPGKEY")
    else
        sign=()
    fi
    ordered=$(ls -tr -- "$REPO"/*.pkg.tar.zst)
    mapfile -t packages <<< "$ordered"
    repo-add -q -R "${sign[@]}" "$DB" "${packages[@]}"

[script]
signed:
    for file in "$REPO"/*.pkg.tar.zst "$DB"; do
        if [[ ! "$file.sig" -nt "$file" ]]; then
            echo "Missing or stale signature: $file. Run: just repo" >&2
            exit 1
        fi
    done

obs-sources:
    bash obs/stage "{{ ii_pin }}" "{{ ii_venv_pin }}"

publish: obs-sources
    bash obs/submit

[script]
iso: pacman-conf signed
    shopt -s nullglob
    cache=()
    for pkg in "$REPO"/*.pkg.tar.zst; do
        cache+=("/var/cache/pacman/pkg/${pkg##*/}")
    done
    sudo rm -rf work build/profile "${cache[@]}"
    cp -a profiles/desktop build/profile
    sudo mkarchiso -v -C "$PACMAN_CONF" -w work -o out build/profile

run:
    run_archiso -u -i "$(ls -t out/*.iso | head -1)"

installer-mock:
    rm -rf build/installer
    mkdir -p build/installer
    cp -r pkgs/eon-installer/qml/. build/installer/
    ln -s "$(realpath -m "${GREETER_DIR:-$HOME/dev/ii-greeter}")/modules" build/installer/modules
    ln -s "$(realpath -m "${GREETER_DIR:-$HOME/dev/ii-greeter}")/services" build/installer/services
    EON_INSTALLER_BACKEND="$PWD/pkgs/eon-installer/backend/mock_install.py" qs -p build/installer

audit:
    mkdir -p build
    curl -sfL "https://raw.githubusercontent.com/Vercixx/illogical-impulse/{{ ii_pin }}/sdata/uv/requirements.txt" -o build/requirements.txt
    uvx pip-audit --no-deps --disable-pip -r build/requirements.txt

keyring:
    @test -n "$GPGKEY" || { echo 'Set GPGKEY=<key-id>' >&2; exit 1; }
    gpg --export "$GPGKEY" > pkgs/eon-keyring/eon.gpg
    gpg --with-colons --fingerprint "$GPGKEY" | awk -F: '/^fpr/ { print $10 ":4:"; exit }' > pkgs/eon-keyring/eon-trusted

clean:
    sudo rm -rf work
    rm -rf out build/profile build/installer build/pinned build/requirements.txt

distclean: clean
    sudo rm -rf build repo
