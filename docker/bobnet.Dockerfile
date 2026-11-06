# bobnet image: one image, every harness. Which npm tools get baked in comes from
# BOBNET_NPM_PACKAGES in .env (passed as the NPM_PACKAGES build arg).

FROM node:22-bookworm

ARG USER_ID=1000
ARG GROUP_ID=1000

# --- base tooling + the gh CLI from GitHub's own apt repo ---------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
      git jq ripgrep curl openssl ca-certificates ncurses-term procps util-linux tmux \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
       -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
       > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update && apt-get install -y gh \
    && rm -rf /var/lib/apt/lists/*

# Herdr is a native binary; resolve its stable release only during image builds.
RUN case "$(dpkg --print-architecture)" in \
      amd64) asset=herdr-linux-x86_64 ;; \
      arm64) asset=herdr-linux-aarch64 ;; \
      *) exit 1 ;; \
    esac \
 && release="$(curl -fsSL https://api.github.com/repos/herdrdev/herdr/releases/latest | jq -er .tag_name)" \
 && curl -fSL --retry 3 "https://github.com/herdrdev/herdr/releases/download/$release/$asset" -o /usr/local/bin/herdr \
 && chmod 755 /usr/local/bin/herdr \
 && herdr --version

# firstmate's native tools: treehouse (worktrees) and no-mistakes (delivery),
# latest releases resolved only during image builds, like Herdr.
RUN arch="$(dpkg --print-architecture)" \
 && for tool in treehouse no-mistakes; do \
      tag="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/kunchenguid/$tool/releases/latest")" \
      && tag="${tag##*/}" \
      && case "$tool" in \
           treehouse) file="treehouse-v${tag#v}-linux-$arch.tar.gz" ;; \
           no-mistakes) file="no-mistakes-$tag-linux-$arch.tar.gz" ;; \
         esac \
      && curl -fsSL --retry 3 "https://github.com/kunchenguid/$tool/releases/download/$tag/$file" \
         | tar xz -C /usr/local/bin "$tool" \
      && chmod 755 "/usr/local/bin/$tool" || exit 1; \
    done \
 && treehouse --version && no-mistakes --version

# --- live tokens for gh and git -----------------------------------------------
# token-broker keeps one token per account in /run/bobnet/tokens. Installation
# tokens expire after an hour but sessions outlive that, so both re-read the
# right one (by the repo's owner) on every invocation. A session without
# tokens has no GitHub access.
RUN mv /usr/bin/gh /usr/bin/gh-real
COPY bobnet-token.sh /usr/local/bin/bobnet-token
COPY git-credential.sh /usr/local/bin/bobnet-git-credential
COPY gh-wrapper.sh /usr/bin/gh
RUN chmod 755 /usr/local/bin/bobnet-token /usr/local/bin/bobnet-git-credential /usr/bin/gh \
 && git config --system credential."https://github.com".helper /usr/local/bin/bobnet-git-credential \
 && git config --system credential."https://github.com".useHttpPath true \
 && git config --system url."https://github.com/".insteadOf git@github.com: \
 && git config --system --add url."https://github.com/".insteadOf ssh://git@github.com/ \
 && git config --system --add safe.directory /work

# --- non-root user matching the host ------------------------------------------
# Named volumes mount over these paths. Docker seeds a new volume from the
# image's directory, ownership included, so they must exist and be ours.
RUN if ! getent group "$GROUP_ID" >/dev/null; then groupadd -g "$GROUP_ID" agent; fi \
 && if ! getent passwd "$USER_ID" >/dev/null; then useradd -u "$USER_ID" -g "$GROUP_ID" -d /home/bobnet -s /bin/bash agent; fi \
 && mkdir -p /home/bobnet/.config/herdr /opt/npm-extras \
 && chown -R "$USER_ID:$GROUP_ID" /home/bobnet /opt/npm-extras

# --- npm tools from .env --------------------------------------------------------
# Late in the file so editing the list doesn't redo the layers above.
ARG NPM_PACKAGES=""
RUN if [ -n "$NPM_PACKAGES" ]; then npm install -g --no-fund --no-audit $NPM_PACKAGES; fi

COPY entrypoint.sh /usr/local/bin/entrypoint
RUN chmod 755 /usr/local/bin/entrypoint

USER $USER_ID:$GROUP_ID

# Updates are build-managed, so silence in-container update attempts.
ENV DISABLE_AUTOUPDATER=1
ENV NO_UPDATE_NOTIFIER=1
# Runtime extras (BOBNET_NPM_EXTRAS) land here and win over baked versions.
ENV PATH=/opt/npm-extras/bin:$PATH

# Lavish: the entrypoint binds it to the container's address (it treats
# 0.0.0.0 as loopback-only). The port is published on host loopback under the
# same number (LAVISH_AXI_PORT, from bin/bobnet), so localhost links just work.
ENV LAVISH_AXI_LINK_HOST=localhost
ENV LAVISH_AXI_NO_OPEN=1
# Per container: concurrent sessions would otherwise share one state.json in
# the bobnet-home volume, and a Lavish server dies with its container anyway.
ENV LAVISH_AXI_STATE_DIR=/tmp/lavish-axi

WORKDIR /work
ENTRYPOINT ["entrypoint"]
CMD ["bash"]
