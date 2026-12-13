set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

alias s := switch
alias t := test
alias b := boot
alias h := home
alias rb := rollback
alias f := flake
alias c := clean
alias up := update
alias ch := check
alias r := repl

# 构建并切换到当前主机完整 NixOS + Home Manager 配置
[group("system")]
switch *args="":
    nh os switch . {{ args }}

# 临时测试当前主机配置 (重启后恢复)
[group("system")]
test *args="":
    nh os test . {{ args }}

# 构建并在下次启动时生效
[group("system")]
boot *args="":
    nh os boot . {{ args }}

# 仅构建当前主机完整配置 (不激活)
[group("system")]
build *args="":
    nh os build . {{ args }}

# 回滚到上一个系统 generation
[group("system")]
rollback:
    sudo nixos-rebuild switch --rollback

# 仅构建并切换当前用户 Home Manager 配置 (无需 sudo，与系统共享同一 profile)
[group("home")]
home *args="":
    nh home switch . {{ args }}

# 仅构建当前用户 Home Manager 配置 (不激活)
[group("home")]
home-build *args="":
    nh home build . {{ args }}

# 重新生成 flake.nix (由 vic/flake-file 维护)
[group("flake")]
flake:
    nix run .#write-flake

# 更新 flake.lock 并自动提交
[group("flake")]
update *inputs="":
    nix flake update {{ inputs }}
    @git add flake.lock
    @git commit -m "chore: update flake lock file" > /dev/null || echo "No lockfile changes to commit"

# 格式化代码 (含 deadnix / statix 自动清理)
[group("flake")]
fmt:
    nix fmt

# 运行 flake 全量检查 (含 flake-file 同步校验、deadnix、statix 与 pre-commit)
[group("flake")]
check:
    nix flake check --show-trace

# 清理 7 天前且保留最近 5 个 generation 的存储 (同时清理 system 与 home-manager profiles)
[confirm("确认清理旧版本并垃圾回收? yes/[no]: ")]
[group("nix")]
clean:
    nh clean all --keep-since 7d --keep 5

# 打开加载本仓库 flake 的 nix repl
[group("nix")]
repl:
    nix repl .

# 查看系统 generation 历史
[group("nix")]
history:
    nix profile history --profile /nix/var/nix/profiles/system
