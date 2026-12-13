"""Share a warm Boat builder between Nova invocations on this Mac."""
import fcntl
import ipaddress
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time


BOAT = Path.home() / ".ascii/bin/boat"
ROOT = Path.home() / ".ssh/nova-boat"
CURRENT = ROOT / "current"
TTL = 2 * 60 * 60


def boat(*args):
    # `new` streams JSONL; its last event identifies the ready machine.
    output = subprocess.check_output([BOAT, "--no-update", "--json", *args], text=True)
    return json.loads(output.strip().splitlines()[-1])


def client_address():
    # The API can see our IPv6 address even when the SSH gateway is IPv4-only.
    return str(ipaddress.IPv4Address(subprocess.check_output([
        "/usr/bin/curl", "-4fsS", "--max-time", "10", "https://api.ipify.org",
    ], text=True).strip()))


def connect(host):
    subprocess.run(["/usr/bin/ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=5",
                    host, "command -v git && command -v rsync"],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)


def start(lease, directory):
    directory.mkdir(mode=0o700, parents=True)
    key = directory / "key"
    subprocess.run(["/usr/bin/ssh-keygen", "-q", "-t", "ed25519", "-N", "",
                    "-C", lease, "-f", key], check=True)
    address = client_address()
    result = boat("new", "--name", lease, "--label", f"nova-lease={lease}",
                  "--ttl", str(TTL), "--no-env", "--no-snapshots", "--no-monitoring",
                  "--allow-from", address)
    sandbox = result["id"]
    info = boat("info", sandbox)["sandbox"]
    host, _, port = (info.get("sshEndpoint") or "").rpartition(":")
    host = ipaddress.ip_address(host.strip("[]") or info["ip"])
    port = int(port or 22)

    # Use the authenticated API to exchange only public keys before SSH.
    public = key.with_suffix(".pub").read_text().strip()
    setup = boat("exec", sandbox, "--", "sh", "-ec", """
        umask 077
        mkdir -p "$HOME/.ssh"
        printf '%s\\n' "$1" >> "$HOME/.ssh/authorized_keys"
        cat /etc/ssh/ssh_host_ed25519_key.pub
    """, "sh", public)
    if not setup["success"]:
        raise RuntimeError(setup["stderr"])
    kind, data, *_ = setup["stdout"].split()
    if kind != "ssh-ed25519" or not re.fullmatch(r"[A-Za-z0-9+/]+=*", data):
        raise ValueError("unexpected sandbox host key")
    (directory / "known_hosts").write_text(f"{lease} {kind} {data}\n")
    config = directory / "config.tmp"
    config.write_text(f"""Host {lease}
  HostName {host}
  Port {port}
  User user
  IdentityFile ~/.ssh/nova-boat/{lease}/key
  IdentitiesOnly yes
  AddKeysToAgent no
  HostKeyAlias {lease}
  UserKnownHostsFile ~/.ssh/nova-boat/{lease}/known_hosts
  StrictHostKeyChecking yes
  ControlMaster auto
  ControlPath ~/.ssh/boat-{lease}
  ControlPersist 60s
""")
    config.replace(directory / "config")
    connect(lease)
    (directory / "id").write_text(sandbox)


def validate(lease):
    if not re.fullmatch(r"nova-[a-z2-7]{26}", lease):
        raise ValueError("invalid Nova lease ID")
    return lease


def active(directory):
    # Never replace a VM on an SSH timeout or a Boat API error alone.
    result = boat("list", "--label", f"nova-lease={directory.name}", "--filter", "rp")
    return any(vm["id"] == (directory / "id").read_text() for vm in result["sandboxes"])


def remove(directory):
    result = boat("delete", "--yes", "--label", f"nova-lease={directory.name}")
    if result["failures"]:
        raise RuntimeError(result["failures"])
    CURRENT.unlink(missing_ok=True)
    if directory.exists():
        shutil.rmtree(directory)


def renew(directory):
    marker = directory / "id"
    boat("extend", marker.read_text(), "--ttl", str(TTL))
    marker.touch()


def reuse(directory):
    if not (directory / "id").exists():
        return False  # Interrupted initial setup.
    # Avoid contacting a recycled address after the previous VM has expired.
    age = time.time() - (directory / "id").stat().st_mtime
    if age >= TTL and not active(directory):
        return False
    try:
        connect(directory.name)
    except subprocess.CalledProcessError:
        if not active(directory):
            return False
        # The laptop may have moved networks. Replace, don't accumulate, IPs.
        boat("network", "set", (directory / "id").read_text(),
             "--allow-from", client_address(), "--wait")
        connect(directory.name)
    if age >= TTL / 2:
        renew(directory)
    return True


def busy(directory):
    for marker in directory.glob("using-*"):
        try:
            os.kill(int(marker.read_text()), 0)
        except (ProcessLookupError, ValueError):
            marker.unlink()
        else:
            return True
    return False


def manage(action, lease=None):
    directory = ROOT / validate(CURRENT.read_text()) if CURRENT.exists() else None
    if action == "create":
        if directory and not reuse(directory):
            remove(directory)
            directory = None
        if not directory:
            directory = ROOT / lease
            # Record the unique label before starting so a cancelled create
            # can be reclaimed by Nova's matching destroy hook.
            CURRENT.write_text(lease)
            start(lease, directory)
        (directory / f"using-{lease}").write_text(str(os.getppid()))
        print(directory.name)
    elif directory and action == "destroy":
        if not (directory / "id").exists():
            if directory.name == lease:
                remove(directory)
            return
        marker = directory / f"using-{lease}"
        if marker.exists():
            marker.unlink()
            if not busy(directory):
                renew(directory)
    elif action in ("status", "stop"):
        if not directory:
            print("No Boat builder")
        elif action == "stop":
            if busy(directory):
                raise RuntimeError("Boat builder still in use by Nova")
            remove(directory)
            print("Boat builder removed")
        elif not (directory / "id").exists() or not active(directory):
            print("Boat builder expired or incomplete")
        else:
            marker = directory / "id"
            minutes = max(0, int((marker.stat().st_mtime + TTL - time.time()) / 60))
            state = "busy" if busy(directory) else "warm"
            print(f"{marker.read_text()} {state}, about {minutes} minutes remaining")


if __name__ == "__main__":
    os.umask(0o077)
    args = sys.argv[1:]
    if not ((len(args) == 1 and args[0] in ("status", "stop")) or
            (len(args) == 2 and args[0] in ("create", "destroy"))):
        sys.exit("usage: nova-boat status | stop")
    try:
        if len(args) == 2:
            validate(args[1])
        ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
        with (ROOT / "lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            manage(*args)
    except subprocess.CalledProcessError as exc:
        sys.exit(exc.stderr.decode().strip() if exc.stderr else str(exc))
    except (OSError, ValueError, RuntimeError, KeyError) as exc:
        sys.exit(f"boat {args[0]}: {exc}")
