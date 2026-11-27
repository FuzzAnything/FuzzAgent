FROM ubuntu:24.04

ARG TARGETARCH=x86_64

# Set noninteractive mode for apt-get
ENV DEBIAN_FRONTEND=noninteractive

# Set timezone
ENV TZ=Asia/Shanghai

# Install dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        bash git sudo jq curl wget gzip locales patch \
        build-essential cmake pkg-config lld ninja-build \
        binutils binutils-dev autoconf automake libtool libncurses5-dev libgdbm-dev libnss3-dev liblzma-dev zlib1g-dev libyaml-dev graphviz libgraphviz-dev \
        libicu-dev libcurl4-openssl-dev libssl-dev libsqlite3-dev ruby-dev libreadline-dev libffi-dev libbz2-dev libc++-dev libc++abi-dev libc6-dev libgcc-9-dev tzdata \
        libyaml-dev ca-certificates apt-transport-https gnupg neofetch texinfo tree gnuplot graphviz graphviz-dev tmux  && \
        ln -sf /usr/share/zoneinfo/$TZ /etc/localtime && \
        dpkg-reconfigure -f noninteractive tzdata

# Install secondary dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    lsb-release software-properties-common gnupg pixz

# Locale settings
RUN locale-gen en_US.UTF-8 && update-locale LANG=en_US.UTF-8

# Install llvm
RUN apt-get update && apt-get install -y lsb-release wget software-properties-common gnupg && \
    wget https://apt.llvm.org/llvm.sh && \
    chmod +x llvm.sh && \
    ./llvm.sh 21 all && \
    rm llvm.sh && \
    LLVM_BIN_DIR="/usr/lib/llvm-21/bin" && \
    MASTER_BIN="$LLVM_BIN_DIR/clang" && \
    if [ -f "$MASTER_BIN" ]; then \
        CMD="update-alternatives --install /usr/bin/clang clang $MASTER_BIN 100" && \
        for f in $LLVM_BIN_DIR/*; do \
            TOOL_NAME=$(basename "$f"); \
            if [ "$TOOL_NAME" != "clang" ] && [ -x "$f" ] && [ ! -d "$f" ]; then \
                CMD="$CMD --slave /usr/bin/$TOOL_NAME $TOOL_NAME $f"; \
            fi; \
        done && \
        eval "$CMD"; \
    else \
        echo "Error: $MASTER_BIN not found." && exit 1; \
    fi && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Install AFLplusplus
RUN git clone https://github.com/AFLplusplus/AFLplusplus.git /tmp/AFLplusplus && \
     cd /tmp/AFLplusplus && \
     sed -i 's|^#define USE_COLOR|/* #define USE_COLOR */|g' include/config.h && \
     export LLVM_CONFIG=llvm-config && \
     make all -j$(nproc) && \
     make install && \
     rm -rf /tmp/AFLplusplus

# Install honggfuzz
# RUN git clone https://github.com/google/honggfuzz.git /tmp/honggfuzz && \
#     cd /tmp/honggfuzz && \
#     make -j$(nproc) && \
#     make -j$(nproc) install && \
#     rm -rf /tmp/honggfuzz

# Install code coverage utils
RUN git clone https://chromium.googlesource.com/chromium/src/tools/code_coverage /tmp/code_coverage && \
    cd /tmp/code_coverage && \
    mv coverage_utils.py /usr/local/bin/coverage_utils && \
    sed -i '1i#!/usr/bin/env python3' /usr/local/bin/coverage_utils && \
    chmod +x /usr/local/bin/coverage_utils && \
    mv html_templates/ /usr/local/bin/ && \
    mv static/ /usr/local/bin/

# Install Rust and casr
# Download first so a failed request cannot produce a successful empty-shell layer.
RUN curl --proto '=https' --tlsv1.2 -sSfL --retry 3 https://sh.rustup.rs -o /tmp/rustup-init.sh && \
    sh /tmp/rustup-init.sh -y && \
    rm /tmp/rustup-init.sh && \
    /root/.cargo/bin/rustc --version && \
    /root/.cargo/bin/cargo --version && \
    echo 'source $HOME/.cargo/env' >> ~/.bashrc
ENV PATH="/root/.cargo/bin:${PATH}"
RUN cargo install -F dojo casr

# Install Ruby
# RUN git clone https://github.com/rbenv/rbenv.git ~/.rbenv && \
    # cd ~/.rbenv && src/configure && make -j$(nproc) -C src && \
    # echo 'export PATH="$HOME/.rbenv/bin:$PATH"' >> ~/.bashrc && \
    # echo 'eval "$(rbenv init -)"' >> ~/.bashrc && \
    # . ~/.bashrc

# Initialize Git
RUN git config --global user.email "example@example.com" && \
    git config --global user.name "example"

# Add `ls` alias
RUN echo "alias ls='ls -F'" >> ~/.bashrc


RUN curl -LsSf https://astral.sh/uv/install.sh | sh && \
    /root/.local/bin/uv python install 3.12 

ENV PATH="/root/.local/bin:${PATH}"
ENV PATH="/root/FuzzAgent/.venv/bin:${PATH}"
ENV CMAKE_LIBRARY_PATH="/usr/lib/x86_64-linux-gnu"
    

# Clean the environment variables
ENV DEBIAN_FRONTEND=dialog


# For easy debug (tmux and pwndbg)
RUN cd /root && git clone --single-branch https://github.com/gpakosz/.tmux.git && \
    ln -s -f .tmux/.tmux.conf && \
    cp .tmux/.tmux.conf.local .

RUN git clone https://github.com/pwndbg/pwndbg.git /tmp/pwndbg
RUN git -C /tmp/pwndbg submodule update --init --recursive
RUN cd /tmp/pwndbg && ./setup.sh


# Install later dependencies
RUN apt-get install -y --no-install-recommends \
    bubblewrap rsync yasm

# Install Golang dependencies
RUN wget https://go.dev/dl/go1.25.1.linux-amd64.tar.gz && \
    tar -C /usr/local -xzf go1.25.1.linux-amd64.tar.gz && \
    rm go1.25.1.linux-amd64.tar.gz 

ENV PATH=$PATH:/usr/local/go/bin
ENV GOPATH=/go
ENV PATH=$PATH:$GOPATH/bin

RUN go install github.com/boyter/scc/v3@latest

# Install HarnessMinimizer and its patched reduction engine separately from
# FuzzAgent's project environment, which is synchronized when the agent starts.
# docker/build.sh resolves daily-test to an exact commit before every build.
# Changing this argument invalidates the checkout cache when the branch advances.
ARG HARNESSMINIMIZER_REF
ARG HARNESSMINIMIZER_BUILD_JOBS=2
RUN printf '%s' "$HARNESSMINIMIZER_REF" | grep -Eq '^[0-9a-f]{40}$' && \
    git init /opt/HarnessMinimizer && \
    git -C /opt/HarnessMinimizer remote add origin https://github.com/FuzzAnything/HarnessMinimizer.git && \
    git -C /opt/HarnessMinimizer fetch --depth 1 --no-tags origin "$HARNESSMINIMIZER_REF" && \
    git -C /opt/HarnessMinimizer checkout --detach FETCH_HEAD && \
    test "$(git -C /opt/HarnessMinimizer rev-parse HEAD)" = "$HARNESSMINIMIZER_REF" && \
    uv sync --project /opt/HarnessMinimizer --frozen && \
    /opt/HarnessMinimizer/.venv/bin/python /opt/HarnessMinimizer/tools/treereduce/install.py --jobs "$HARNESSMINIMIZER_BUILD_JOBS" && \
    /opt/HarnessMinimizer/.tools/bin/treereduce-c --harnessminimizer-supervisor-version
LABEL org.fuzzanything.harnessminimizer.commit=$HARNESSMINIMIZER_REF
ENV HARNESSMINIMIZER_PYTHON="/opt/HarnessMinimizer/.venv/bin/python" \
    HARNESSMINIMIZER_TREEREDUCE="/opt/HarnessMinimizer/.tools/bin/treereduce-c"

# We Must mapping our source code to this path in the container (DEV Phase)
WORKDIR /root/FuzzAgent

#ENTRYPOINT ["python", "main.py"]
