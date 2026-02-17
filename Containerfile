# -------- Builder Stage --------
FROM almalinux:8 AS builder

# Enable PowerTools/CRB repo for extra build dependencies
RUN dnf -y install epel-release \
    && dnf -y install 'dnf-command(config-manager)' \
    && dnf config-manager --set-enabled powertools

# Install base build dependencies including GCC Toolset 13 for C++20 support
RUN dnf -y update && \
    dnf -y install \
        git \
        make \
        cmake \
        ninja-build \
        which \
        unzip \
        zip \
        python3 \
        python3-pip \
        curl \
        wget \
        tar \
        xz \
        openssl-devel \
        libstdc++-static \
        patch \
        rsync \
        libtool \
        autoconf \
        libatomic \
        java-11-openjdk-devel \
        gcc-toolset-13-gcc \
        gcc-toolset-13-gcc-c++ \
        gcc-toolset-13-binutils \
        gcc-toolset-13-binutils-gold \
        gcc-toolset-13-libstdc++-devel && \
    dnf clean all

# Enable GCC Toolset 13 environment permanently
ENV PATH=/opt/rh/gcc-toolset-13/root/usr/bin:$PATH \
    LD_LIBRARY_PATH=/opt/rh/gcc-toolset-13/root/usr/lib64:/opt/rh/gcc-toolset-13/root/usr/lib \
    CC=/opt/rh/gcc-toolset-13/root/usr/bin/gcc \
    CXX=/opt/rh/gcc-toolset-13/root/usr/bin/g++

# Install Go (needed for BoringSSL and other build steps)
ENV GO_VERSION=1.22.5
RUN curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz" | tar -C /usr/local -xz
ENV PATH=/usr/local/go/bin:$PATH

# Install Bazelisk (to manage Bazel version — v1.36.4 needs Bazel 7.7.1)
RUN curl -fsSL -o /usr/local/bin/bazel \
    https://github.com/bazelbuild/bazelisk/releases/latest/download/bazelisk-linux-amd64 && \
    chmod +x /usr/local/bin/bazel

# Set Java environment for Bazel
ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk
ENV PATH=$JAVA_HOME/bin:$PATH

# Clone Envoy source at the v1.36.4 tag
WORKDIR /build
RUN git clone --depth 1 --branch v1.36.4 https://github.com/envoyproxy/envoy.git
WORKDIR /build/envoy

# Configure Bazel to use GCC 13 with libstdc++ (C++20 capable)
RUN echo "build --config=gcc" >> user.bazelrc

# Build static Envoy binary and strip debug symbols
RUN bazel build -c opt envoy --jobs=HOST_CPUS-1 && \
    strip -s /build/envoy/bazel-bin/source/exe/envoy-static

# -------- Runtime Stage --------
FROM almalinux:8

# Install minimal runtime dependencies
RUN dnf -y update && \
    dnf -y install \
        ca-certificates \
        libstdc++ \
        openssl && \
    dnf clean all

# Create a non-root user for running Envoy
RUN useradd -r -u 10001 envoy

# Copy static binary from builder stage
COPY --from=builder /build/envoy/bazel-bin/source/exe/envoy-static /usr/local/bin/envoy

# Switch to non-root user
USER envoy

# Default entrypoint
ENTRYPOINT ["/usr/local/bin/envoy"]
CMD ["--help"]
