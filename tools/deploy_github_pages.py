#!/usr/bin/env python3
"""Publish exported Web files as a single root commit, replacing gh-pages history."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BRANCH = "gh-pages"


def git(directory, *args, timeout=180):
    result = subprocess.run(
        ["git", "-C", str(directory), "-c", "core.hooksPath=/dev/null", *args],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout,
    )
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip())
    return result.stdout.strip()


def github_repository(remote_url):
    match = re.fullmatch(
        r"(?:git@github\.com:|https://github\.com/|ssh://git@github\.com/)"
        r"([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+?)(?:\.git)?/?", remote_url,
    )
    if not match:
        raise RuntimeError("部署目标必须是 GitHub 仓库的 SSH 或 HTTPS 地址。")
    return match.group(1), match.group(2)


def prepare_site(output, stage):
    manifest = json.loads((output / "buffsolo-build.json").read_text())
    if not (manifest.get("platform") == "web" and manifest.get("mode") == "release"
            and manifest.get("pack_checks_passed") is True
            and manifest.get("debug_tools_enabled") is False
            and manifest.get("threads") is False):
        raise RuntimeError("仅发布已通过资源包检查的单线程 Web release 构建。")
    for name in ("index.html", "index.js", "index.wasm", "index.pck"):
        if not (output / name).is_file() or (output / name).stat().st_size == 0:
            raise RuntimeError(f"缺少导出文件：{name}")
    total = 0
    for path in output.iterdir():
        # Godot's export is flat; never copy arbitrary files or source folders.
        if path.is_symlink() or not path.is_file() or not (
            path.name == "buffsolo-build.json" or path.name.startswith("index.")
        ):
            raise RuntimeError(f"导出目录中有非预期文件，请重新构建：{path.name}")
        size = path.stat().st_size
        if size >= 100 * 1024 * 1024:
            raise RuntimeError(f"文件超过 GitHub 普通 Git 的 100 MiB 限制：{path.name}")
        total += size
        shutil.copy2(path, stage / path.name)
    if total >= 1024 ** 3:
        raise RuntimeError("站点超过 GitHub Pages 的 1 GiB 限制。")
    (stage / ".nojekyll").touch()
    return total


def publish_site(site, remote_url, author_name, author_email):
    with tempfile.TemporaryDirectory(prefix="buffsolo-pages-git-") as temporary:
        checkout = Path(temporary)
        git(checkout, "init", "--quiet", "--initial-branch", BRANCH)
        git(checkout, "config", "user.name", author_name)
        git(checkout, "config", "user.email", author_email)
        git(checkout, "remote", "add", "origin", remote_url)
        existing = git(checkout, "ls-remote", "--heads", "origin", f"refs/heads/{BRANCH}")
        expected_head = ""
        cname = None
        if existing:
            git(checkout, "fetch", "--depth=1", "origin", f"refs/heads/{BRANCH}")
            expected_head = git(checkout, "rev-parse", "FETCH_HEAD")
            git(checkout, "checkout", "--quiet", "-B", BRANCH, "FETCH_HEAD")
            if not (checkout / "buffsolo-build.json").is_file():
                raise RuntimeError("远端 gh-pages 已有其他内容，未覆盖；请先确认现有站点用途。")
            if (checkout / "CNAME").is_file():
                cname = (checkout / "CNAME").read_bytes()
            git(checkout, "rm", "-r", "--ignore-unmatch", ".")
        for path in site.iterdir():
            shutil.copy2(path, checkout / path.name)
        if cname is not None:
            (checkout / "CNAME").write_bytes(cname)
        git(checkout, "add", "--all")
        # No parent (-p): even an unchanged build replaces old multi-commit
        # history with one root commit containing only the current site.
        tree = git(checkout, "write-tree")
        commit = git(checkout, "commit-tree", tree, "-m", "Deploy BuffSolo Web release")
        # Replace history, but reject if another deployment changed the remote
        # after we fetched it. An empty expectation also protects branch creation.
        lease = f"--force-with-lease=refs/heads/{BRANCH}:{expected_head}"
        print("覆盖 gh-pages：仅保留本次 Web 构建的一个提交…", flush=True)
        git(checkout, "push", lease, "origin", f"{commit}:refs/heads/{BRANCH}", timeout=600)


def main():
    parser = argparse.ArgumentParser(description="本机构建 Web release 并部署到 GitHub Pages 分支")
    parser.add_argument("--skip-build", action="store_true", help="使用现有 build/web-release，不重新构建")
    parser.add_argument("--dry-run", action="store_true", help="构建并检查发布内容，不连接远端、不上传")
    parser.add_argument("--remote", default="pages", help="目标 Git remote 名称，默认 pages（公开试玩仓库）")
    args = parser.parse_args()
    remote_url = git(ROOT, "remote", "get-url", "--push", args.remote)
    owner, repo = github_repository(remote_url)
    if not args.skip_build:
        subprocess.run([sys.executable, str(ROOT / "tools/build_web.py"), "--mode", "release"], check=True)
    with tempfile.TemporaryDirectory(prefix="buffsolo-pages-site-") as temporary:
        site = Path(temporary)
        total = prepare_site(ROOT / "build/web-release", site)
        print(f"发布内容：Web release，{total / 1024 / 1024:.1f} MiB；目标：{owner}/{repo} 的 {BRANCH} 分支", flush=True)
        if args.dry_run:
            print("检查通过；未上传。")
            return
        author_name = git(ROOT, "config", "user.name")
        author_email = git(ROOT, "config", "user.email")
        if not author_name or not author_email:
            raise RuntimeError("请先配置 Git user.name 和 user.email。")
        publish_site(site, remote_url, author_name, author_email)
    url = f"https://{owner}.github.io/" + ("" if repo.lower() == f"{owner.lower()}.github.io" else f"{repo}/")
    print(f"分支已上传，Pages 上线状态请在仓库 Actions 中查看。\n默认试玩地址（部署成功后）：{url}")
    print(f"首次需打开 https://github.com/{owner}/{repo}/settings/pages")
    print("选择 Deploy from a branch → gh-pages → /(root) → Save。私有仓库需套餐支持 Pages。")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"Pages 部署失败：{error}", file=sys.stderr)
        sys.exit(1)
