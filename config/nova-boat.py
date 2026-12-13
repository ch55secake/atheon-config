"""Nova create/destroy hooks for short-lived Boat builders."""
import ipaddress
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys


BOAT = Path.home() / ".ascii/bin/boat"


def boat(*args):
    # `new` streams JSONL; its last event identifies the ready machine.
    output = subprocess.check_output([BOAT, "--no-update", "--json", *args], text=True)
    return json.loads(output.strip().splitlines()[-1])


def create(lease, directory):
    directory.mkdir(mode=0o700, parents=True)
    key = directory / "key"
    subprocess.run(["/usr/bin/ssh-keygen", "-q", "-t", "ed25519", "-N", "",
                    "-C", lease, "-f", key], check=True)
    # The API can see our IPv6 address even when the SSH gateway is IPv4-only.
    address = ipaddress.IPv4Address(subprocess.check_output([
        "/usr/bin/curl", "-4fsS", "--max-time", "10", "https://api.ipify.org",
    ], text=True).strip())
    result = boat("new", "--name", lease, "--label", f"nova-lease={lease}",
                  "--ttl", "3600", "--no-env", "--no-snapshots", "--no-monitoring",
                  "--allow-from", str(address))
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
  ControlPath ~/.ssh/boat-%C
  ControlPersist 15s
""")
    config.replace(directory / "config")
    subprocess.run(["/usr/bin/ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
                    lease, "command -v git && command -v rsync"],
                   check=True, stdout=subprocess.DEVNULL)
    print(lease)


def destroy(lease, directory):
    try:
        result = boat("delete", "--yes", "--label", f"nova-lease={lease}")
        if result["failures"]:
            raise RuntimeError(result["failures"])
    finally:
        if directory.exists():
            shutil.rmtree(directory)


if __name__ == "__main__":
    os.umask(0o077)
    action, lease = sys.argv[1:]
    if not re.fullmatch(r"nova-[a-z2-7]{26}", lease):
        sys.exit("invalid Nova lease ID")
    directory = Path.home() / ".ssh/nova-boat" / lease
    try:
        {"create": create, "destroy": destroy}[action](lease, directory)
    except (OSError, ValueError, RuntimeError, KeyError, subprocess.CalledProcessError) as exc:
        sys.exit(f"boat {action} {lease}: {exc}")
