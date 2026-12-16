# nxc_sweep

Multi-protocol credential sweep via [NetExec](https://github.com/Pennyw0rth/NetExec).
Takes one set of credentials and tries them across all (or a selected subset of)
supported protocols in a single pass.

## Disclaimer

> **This tool is intended for use only against systems you own or have explicit
> written authorization to test.** Unauthorized access to computer systems is
> illegal in most jurisdictions (e.g., CFAA, Computer Misuse Act, etc.).
> The author assumes no liability for misuse. Use responsibly.

## Prerequisites

- **NetExec** installed and in your `$PATH` (`nxc` or `netexec` command)
  ```bash
  # Kali / Parrot
  sudo apt install netexec 

  # Other distros
  pipx install git+https://github.com/Pennyw0rth/NetExec

--
## Usage
```bash
└─$ ./nxc_sweep.sh                                                                                                        
                                   █   █ █   █  ████      ████ █   █ █████ █████ ████ 
                                   ██  █  █ █  █         █     █   █ █     █     █   █
                                   █ █ █   █   █          ███  █ █ █ ████  ████  ████ 
                                   █  ██   █   █             █ █ █ █ █     █     █    
                                   █   █  █ █  █             █ ██ ██ █     █     █    
                                   █   █ █   █  ████     ████  █   █ █████ █████ █    
                                       multi-protocol credential sweep via netexec
                                                by: Amine Hanafi (Gh0s1h)

Usage:
  ./nxc_sweep.sh <target> -u <user> (-p <pass> | -H <hash>) [options] [-- extra netexec args]

Required:
  <target>          IP address or hostname
  -u <user>         Username
  -p <pass>         Password
  -H <hash>         NT hash, not required if password provided 

Options:
  -P "<protocol>"   Space-separated protocol list to try
                    (default: ftp rdp ldap mssql wmi winrm ssh nfs smb vnc)
  -v                Verbose: show full netexec output per protocol,
  -h                Show this help
  -- <args>         Everything after -- is passed straight through to
                    netexec on every protocol call, e.g. -- -x whoami

Environment:
  NXC_TIMEOUT=<sec> Per-protocol timeout before killing the attempt
                    (default: 15)

Examples:
  ./nxc_sweep.sh <target> -u <user> -p <password>
  ./nxc_sweep.sh <target> -u <user> -H <NT hash>
  ./nxc_sweep.sh <target> -u <user> -p <password> -P "smb winrm mssql"
  ./nxc_sweep.sh <target> -u <user> -p <password> -v
  ./nxc_sweep.sh <target> -u <user> -p <password> -- -x whoami
  NXC_TIMEOUT=30 ./nxc_sweep.sh <target> -u <user> -p <password>

```
