FROM debian:trixie

ARG pnpm_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG LIBC_MIN
ARG PNPM_RELEASE

RUN mkdir -p /output/usr/bin /output/usr/lib/pnpm /output/usr/share/doc/pnpm \
    /output/usr/share/bash-completion/completions \
    /output/usr/share/fish/vendor_completions.d \
    /output/usr/share/zsh/vendor-completions \
    /output/DEBIAN

# The executable and the node-gyp payload it looks for beside itself (dist/)
COPY ${PNPM_RELEASE}/pnpm /output/usr/lib/pnpm/pnpm
COPY ${PNPM_RELEASE}/dist /output/usr/lib/pnpm/dist
# /usr/bin/pnpm is a small wrapper (keeps the self-update notice off), pn is
# the same command, pnpx and pnx run `pnpm dlx`
COPY debian/pnpm.sh /output/usr/bin/pnpm
COPY debian/pnpx.sh /output/usr/bin/pnpx
RUN ln -s pnpm /output/usr/bin/pn && ln -s pnpx /output/usr/bin/pnx

COPY pnpm-completions/pnpm.bash /output/usr/share/bash-completion/completions/pnpm
COPY pnpm-completions/pnpm.fish /output/usr/share/fish/vendor_completions.d/pnpm.fish
COPY pnpm-completions/_pnpm /output/usr/share/zsh/vendor-completions/_pnpm
RUN ln -s pnpm /output/usr/share/bash-completion/completions/pn && \
    ln -s pnpm.fish /output/usr/share/fish/vendor_completions.d/pn.fish

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/pnpm/
COPY output/changelog.Debian /output/usr/share/doc/pnpm/
COPY output/README.md /output/usr/share/doc/pnpm/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/pnpm/changelog.Debian && \
    gzip -9n /output/usr/share/doc/pnpm/changelog.Debian
RUN sed -i "s/pnpm_VERSION/$pnpm_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control
RUN sed -i "s/LIBC_MIN/$LIBC_MIN/" /output/DEBIAN/control

# A 002 umask on the build host leaks into COPY'd modes: normalise them
RUN chmod -R u=rwX,go=rX /output && \
    chmod 755 /output/usr/lib/pnpm/pnpm /output/usr/bin/pnpm /output/usr/bin/pnpx \
              /output/DEBIAN/postinst

RUN dpkg-deb -Zxz --build --root-owner-group /output /pnpm_${FULL_VERSION}.deb
