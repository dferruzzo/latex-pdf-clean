FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Runtime helpers used by TeX tools:
#  - ghostscript: epstopdf / EPS figures
#  - python3-pygments: minted (requires -shell-escape)
#  - make, git: common in LaTeX build setups (latexmkrc, gitinfo2)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    ca-certificates \
    fontconfig \
    ghostscript \
    git \
    make \
    perl \
    python3-pygments \
    wget \
    xz-utils \
    tar \
    && rm -rf /var/lib/apt/lists/*

# Install TeX Live from the official CTAN network (latest release).
#  - bin/current: architecture-independent path to the binaries (x86_64/aarch64)
#  - the LuaTeX font cache is pre-built in TEXMFSYSVAR so lualatex does not
#    rebuild it on every container run
ENV PATH="/opt/texlive/bin/current:${PATH}"

WORKDIR /tmp
RUN wget -qO- https://mirror.ctan.org/systems/texlive/tlnet/install-tl-unx.tar.gz \
    | tar -xz && \
    install_dir="$(find . -maxdepth 1 -type d -name 'install-tl-*' | head -n 1)" && \
    printf '%s\n' \
      "selected_scheme scheme-full" \
      "TEXDIR /opt/texlive" \
      "TEXMFLOCAL /opt/texlive/texmf-local" \
      "TEXMFSYSCONFIG /opt/texlive/texmf-config" \
      "TEXMFSYSVAR /opt/texlive/texmf-var" \
      "option_doc 0" \
      "option_src 0" \
      > /tmp/texlive.profile && \
    ./${install_dir}/install-tl -profile /tmp/texlive.profile && \
    ln -s "$(find /opt/texlive/bin -mindepth 1 -maxdepth 1 -type d | head -n 1)" /opt/texlive/bin/current && \
    tlmgr update --self --all && \
    rm -rf /tmp/*

RUN TEXMFVAR=/opt/texlive/texmf-var luaotfload-tool --update --force && \
    chmod -R a+rX /opt/texlive/texmf-var

# Make TeX Live fonts visible to fontconfig (needed by xelatex/fontspec).
RUN cp /opt/texlive/texmf-var/fonts/conf/texlive-fontconfig.conf /etc/fonts/conf.d/09-texlive.conf && \
    fc-cache -fs

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint
RUN chmod 755 /usr/local/bin/docker-entrypoint

WORKDIR /data
ENTRYPOINT ["docker-entrypoint"]
CMD []
