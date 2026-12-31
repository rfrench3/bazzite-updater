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
    cd {{justfile_dir()}}/src/components/controllable
    just install-pkgbuild
    cd {{justfile_dir()}}

# devcontainer
install-fake-pkexec:
    sudo ln -s {{justfile_dir()}}/tests/fake-pkexec.sh /usr/bin/pkexec

# devcontainer
install-fake-rpmostree:
    sudo ln -s {{justfile_dir()}}/tests/fake-rpm-ostree.py /usr/bin/rpm-ostree

# devcontainer
install-fake-bootc:
    sudo ln -s {{justfile_dir()}}/tests/fake-bootc.py /usr/bin/bootc

# devcontainer
brun:
    #!/usr/bin/env bash
    set -eo pipefail
    if ! just potfile; then
        just build
        just potfile
    fi
    just build
    just run

run:
    #!/usr/bin/env bash
    source ./build/prefix.sh
    teal-updater

# host (Requires Fedora 45 distrobox "f45" with all necessary dependencies)
build-f45:
    distrobox enter f45 -- bash -c "\
        cmake -B build_f45 -S . -D_INCLUDE_SUBMODULES=OFF -DCMAKE_INSTALL_PREFIX=\$PWD/build_f45/install-root -D_USE_XDG_CONFIG=ON -G Ninja && \
        cmake --build build_f45 --target install"

# host (Fedora 45-based)
run-f45:
    #!/usr/bin/env bash
    source ./build_f45/prefix.sh
    teal-updater

# host (Fedora 45-based)
brun-f45:
    #!/usr/bin/env bash
    set -eo pipefail
    just build-f45
    source ./build_f45/prefix.sh
    ./build_f45/install-root/bin/teal-updater

# devcontainer
update-submodules:
    git submodule update --init --recursive --remote

# host
terra-rawhide:
    #!/usr/bin/env bash
    podman run --rm --cap-add=SYS_ADMIN --privileged --volume ./packaging/terra:/anda --volume mock_cache:/var/cache/mock --workdir /anda ghcr.io/terrapkg/builder:frawhide anda build -c terra-rawhide-x86_64 teal-updater/pkg
    just terra-post

# host
terra-45:
    #!/usr/bin/env bash
    podman run --rm --cap-add=SYS_ADMIN --privileged --volume ./packaging/terra:/anda --volume mock_cache:/var/cache/mock --workdir /anda ghcr.io/terrapkg/builder:f45 anda build -c terra-45-x86_64 teal-updater/pkg
    just terra-post

# devcontainer, copy src/resources to proper location
symlink-configs:
    #!/usr/bin/env bash
    sudo rm -r /etc/teal-updater
    sudo ln -s {{justfile_dir()}}/src/resources /etc/teal-updater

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
