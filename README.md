# XMRig Proxy Ponder
[![GitHub downloads](https://img.shields.io/github/downloads/NightTTQ/xmrig-proxy/total.svg)](https://github.com/NightTTQ/xmrig-proxy/releases)
[![GitHub release](https://img.shields.io/github/v/release/NightTTQ/xmrig-proxy.svg)](https://github.com/NightTTQ/xmrig-proxy/releases)
[![GitHub release date](https://img.shields.io/github/release-date/NightTTQ/xmrig-proxy.svg)](https://github.com/NightTTQ/xmrig-proxy/releases)
[![GitHub license](https://img.shields.io/github/license/NightTTQ/xmrig-proxy.svg)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/NightTTQ/xmrig-proxy.svg)](https://github.com/NightTTQ/xmrig-proxy/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/NightTTQ/xmrig-proxy.svg)](https://github.com/NightTTQ/xmrig-proxy/forks)

Ponder is based on [XMRig Proxy](https://github.com/xmrig/xmrig-proxy). It groups compatible Stratum clients such as [XMRig Ponder](https://github.com/NightTTQ/xmrig-Ponder) so that multiple miners can share a pool connection.

## Compatibility
Compatible with any pool and any miner that supports NiceHash.

See [Native Stratum](doc/NATIVE_STRATUM.md) for algorithm switching and optional miner capabilities.
By default, a pool rejection of `Low difficulty share` bans the source IP for 24 hours. Behind NAT this affects all miners sharing that address. See [IP bans](doc/IP_BANS.md) before upgrading.

## Download
[Download a release](https://github.com/NightTTQ/xmrig-proxy/releases) or clone `https://github.com/NightTTQ/xmrig-proxy.git` and follow the [build instructions](https://xmrig.com/docs/proxy).

| Package suffix | Platform |
| --- | --- |
| `win64.zip` | Windows x64 |
| `lin64.tar.gz` | Linux x64, Ubuntu 24.04 build |
| `lin-arm64.tar.gz` | Linux ARM64, Ubuntu 24.04 build |
| `lin64-compat.tar.gz` | Linux x64, older glibc systems |
| `mac64.tar.gz` | macOS Apple Silicon |
| `mac64-intel.tar.gz` | macOS Intel |

The standard Linux packages use system OpenSSL 3. The x64 compatibility package links OpenSSL and libuv statically. CI starts it on glibc 2.12 and checks the bundled configuration there.

CI limits the highest glibc symbol version imported by each executable to `GLIBC_2.38` for standard builds and `GLIBC_2.10` for the x64 compatibility build. These limits cover the executable only. The host's shared libraries may have additional requirements.

## Usage
Replace `YOUR_XMR_WALLET` in `config.json` before starting the proxy. The bundled configuration connects to `mine.c3pool.com:13333` and listens on port `3333` on all IPv4 and IPv6 interfaces. Restrict the listening addresses or firewall rules to your miners.

:boom: If you are using Linux and need to manage over **1000 connections**, you must [increase the limits on open files](https://github.com/xmrig/xmrig-proxy/wiki/Ubuntu-setup).

### Offline tests
The offline integration suites build `xmrig-proxy` if needed and use local simulated pools and miners to test capability negotiation, job refreshes, miner grouping, share forwarding and configuration handling.

```
node run_tests.js
```

Useful options:

```
node run_tests.js --binary build/xmrig-proxy --skip-build
node run_tests.js --build-dir build-ci --cmake-generator Ninja
node run_tests.js --build-dir build-notls --cmake-arg -DWITH_TLS=OFF
```

The tests require Node.js, CMake, a C/C++ toolchain, libuv, and OpenSSL unless TLS is disabled.
  
### Options
```
Network:
  -o, --url=URL                 URL of mining server
  -a, --algo=ALGO               mining algorithm https://xmrig.com/docs/algorithms
      --coin=COIN               specify coin instead of algorithm
  -u, --user=USERNAME           username for mining server
  -p, --pass=PASSWORD           password for mining server
  -O, --userpass=U:P            username:password pair for mining server
  -x, --proxy=HOST:PORT         connect through a SOCKS5 proxy
  -k, --keepalive               send keepalived packet for prevent timeout (needs pool support)
      --rig-id=ID               rig identifier for pool-side statistics (needs pool support)
      --tls                     enable SSL/TLS support (needs pool support)
      --tls-fingerprint=HEX     pool TLS certificate fingerprint for strict certificate pinning
      --dns-ipv6                prefer IPv6 records from DNS responses
      --dns-ttl=N               N seconds (default: 30) TTL for internal DNS cache
      --daemon                  use daemon RPC instead of pool for solo mining
      --daemon-zmq-port         daemon's zmq-pub port number (only use it if daemon has it enabled)
      --daemon-poll-interval=N  daemon poll interval in milliseconds (default: 1000)
      --daemon-job-timeout=N    daemon job timeout in milliseconds (default: 15000)
      --self-select=URL         self-select block templates from URL
      --submit-to-origin        also submit solution back to self-select URL
  -r, --retries=N               number of times to retry before switch to backup server (default: 5)
  -R, --retry-pause=N           time to pause between retries (default: 5)
      --user-agent              set custom user-agent string for pool
      --donate-level=N          donate level, default 0%

Options:
  -b, --bind=ADDR               bind to specified address, example "0.0.0.0:3333"
  -m, --mode=MODE               proxy mode: nicehash (default), simple or extra_nonce
      --custom-diff=N           override pool diff
      --custom-diff-stats       calculate stats using custom diff shares instead of pool shares
      --ip-ban-hours=N          pool-triggered source IP ban duration (default 24, 0 disables)
      --reuse-timeout=N         timeout in seconds for reuse pool connections in simple mode
      --no-workers              disable per worker statistics
      --access-password=P       set password to restrict connections to the proxy
      --no-algo-ext             disable "algo" protocol extension
      --algo-perf-same-threshold=N
                                  algo-perf percentage tolerance for grouping miners on one upstream

API:
      --api-worker-id=ID        custom worker-id for API
      --api-id=ID               custom instance ID for API
      --http-host=HOST          bind host for HTTP API (default: 127.0.0.1)
      --http-port=N             bind port for HTTP API
      --http-access-token=T     access token for HTTP API
      --http-no-restricted      enable full remote access to HTTP API (only if access token set)

TLS:
      --tls-bind=ADDR           bind to specified address with enabled TLS
      --tls-gen=HOSTNAME        generate TLS certificate for specific hostname
      --tls-cert=FILE           load TLS certificate chain from a file in the PEM format
      --tls-cert-key=FILE       load TLS certificate private key from a file in the PEM format
      --tls-dhparam=FILE        load DH parameters for DHE ciphers from a file in the PEM format
      --tls-protocols=N         enable specified TLS protocols, example: "TLSv1 TLSv1.1 TLSv1.2 TLSv1.3"
      --tls-ciphers=S           set list of available ciphers (TLSv1.2 and below)
      --tls-ciphersuites=S      set list of available TLSv1.3 ciphersuites

Logging:
  -l, --log-file=FILE           log all output to a file
  -A  --access-log-file=FILE    log all workers access to a file
      --no-color                disable colored output
      --verbose                 verbose output

Misc:
  -c, --config=FILE             load a JSON-format configuration file
  -B, --background              run the proxy in the background
  -V, --version                 output version information and exit
  -h, --help                    display this help and exit
      --dry-run                 test configuration and exit
```

## Donations

The proxy defaults to `donate-level: 0`. The proxy can still forward donation traffic initiated by connected miners.

* XMR: `48edfHu7V9Z84YzzMa6fUueoELZ9ZRXq9VetWzYGzKt52XU5xvqgzYnDK9URnRoJMk1j8nLwEVsaSWJ4fhdUyZijBGUicoD`

## Contacts
* support@xmrig.com
* [X](https://x.com/xmrig_dev)
