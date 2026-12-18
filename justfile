default:
    just --list

# generate new translations template
potfile:
    cmake --build build --target potfile

# devcontainer
build:
    cmake -B build -S . -D_INCLUDE_SUBMODULES=OFF -DCMAKE_INSTALL_PREFIX=$PWD/build/install-root -D_USE_XDG_CONFIG=ON -G Ninja
    cmake --build build --target install

# devcontainer
install-controllable:
    #!/usr/bin/env bash
    cd /workspaces/bazzite-updater/src/components/controllable
    just install-pkgbuild
    cd /workspaces/bazzite-updater

# devcontainer
install-fake-pkexec:
    sudo ln -s /workspaces/bazzite-updater/tests/fake-pkexec.sh /usr/bin/pkexec

# devcontainer
install-fake-rpmostree:
    sudo ln -s /workspaces/bazzite-updater/tests/fake-rpm-ostree.py /usr/bin/rpm-ostree

# devcontainer
install-fake-bootc:
    sudo ln -s /workspaces/bazzite-updater/tests/fake-bootc.py /usr/bin/bootc

# devcontainer
brun:
    #!/usr/bin/env bash
    set -eo pipefail
    just potfile
    just build
    just run

run:
    #!/usr/bin/env bash
    source ./build/prefix.sh
    bazzite-updater

# host (Requires Fedora44 distrobox with all necessary dependencies)
build-f45:
    distrobox enter f45 -- bash -c "\
        cmake -B build_bazzite -S . -D_INCLUDE_SUBMODULES=OFF -DCMAKE_INSTALL_PREFIX=\$PWD/build_bazzite/install-root -D_USE_XDG_CONFIG=ON -G Ninja && \
        cmake --build build_bazzite --target install"

# host (Bazzite)
run-f45:
    #!/usr/bin/env bash
    source ./build_bazzite/prefix.sh
    bazzite-updater

# host (Bazzite)
brun-f45:
    #!/usr/bin/env bash
    set -eo pipefail
    just build-f45
    source ./build_bazzite/prefix.sh
    ./build_bazzite/install-root/bin/bazzite-updater

# # devcontainer
# test:
#     just build
#     ctest --test-dir build --output-on-failure

# devcontainer
update-submodules:
    git submodule update --init --recursive --remote

# host
build-terra:
    #!/usr/bin/env bash
    podman run --rm --cap-add=SYS_ADMIN --privileged --volume ./packaging/terra:/anda --volume mock_cache:/var/cache/mock --workdir /anda ghcr.io/terrapkg/builder:frawhide anda build -c terra-rawhide-x86_64 bazzite-updater/pkg
    just terra-post

# host
build-terra-45:
    #!/usr/bin/env bash
    podman run --rm --cap-add=SYS_ADMIN --privileged --volume ./packaging/terra:/anda --volume mock_cache:/var/cache/mock --workdir /anda ghcr.io/terrapkg/builder:f45 anda build -c terra-45-x86_64 bazzite-updater/pkg
    just terra-post

# devcontainer, copy src/resources to proper location
symlink-configs:
    #!/usr/bin/env bash
    sudo rm -r /etc/bazzite-updater
    sudo ln -s /workspaces/bazzite-updater/src/resources /etc/bazzite-updater

[private]
output:
    mkdir -p output

[private]
clear-output:
    rm output/*

[private]
terra-post:
    #!/usr/bin/env bash
    mkdir -p ./output
    mv ./packaging/terra/anda-build/rpm/rpms/* ./output
    rm -r ./packaging/terra/anda-build
