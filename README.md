<h1 align="center">◆ Monet</h1>

<p align="center">
  <b>A terminal upload, download, and bandwidth viewer for Linux and macOS.</b><br>
  Live transfer rates, open sockets, per-app usage, round-trip time and interface stats, in one keyboard-driven dashboard.<br>
  One small binary. No dependencies. No root.
</p>

<p align="center">
  <img src="docs/images/overview.png" alt="Monet overview: download, upload, socket and round-trip readouts above a mirrored traffic waveform, connection history and the busiest apps" width="900">
</p>

## Why Monet

- **See which app is using your bandwidth.** Transfers are ranked by connection, remote IP or app, with live upload/download rates and session totals.
- **Eight views, one keypress each.** Overview, links, sockets, system, flows, analytics, latency and an event log.
- **Charts that read at a glance.** Download rises above the axis and upload falls below it; braille or block charts, your choice.
- **Nothing to install around it.** Monet is built only on the Rust standard library and runs as your regular user.
- **Fits the terminal you have.** Truecolor, 256-color, 16-color or no color; layouts adapt from 32×10 up.
- **Scriptable.** `monet --once` prints a JSON snapshot, and piped output becomes a plain text report.

## Install

### Quick install (Linux and macOS)

```sh
curl -fsSL https://raw.githubusercontent.com/Hexopan-Lab/monet/main/install.sh | sh
```

Pass `-v VERSION` or `-d DIR` (or set `MONET_VERSION` / `MONET_INSTALL_DIR`) to customize the install:

```sh
curl -fsSL https://raw.githubusercontent.com/Hexopan-Lab/monet/main/install.sh | sh -s -- -d ~/.local/bin
```

Prebuilt packages and binaries are also published on [GitHub Releases](https://github.com/Hexopan-Lab/monet/releases/latest) with a `SHA256SUMS` file.

### Linux (Debian, Ubuntu)

Download the `.deb` for `x86_64` or `aarch64` from the latest release:

```sh
sudo apt install ./monet-*-linux-x86_64.deb     # use aarch64 on ARM64
monet
```

### Linux (Fedora, RHEL, Rocky, AlmaLinux, openSUSE)

Download the `.rpm` for `x86_64` or `aarch64` from the latest release:

```sh
sudo dnf install ./monet-*-linux-x86_64.rpm     # or: sudo rpm -i ./monet-*-linux-x86_64.rpm
monet
```

### Linux (any distro, static binary)

Download the `.tar.gz` for `x86_64` or `aarch64` from the latest release:

```sh
tar -xzf monet-*-linux-x86_64.tar.gz
sudo install -m 0755 monet /usr/local/bin/monet
monet
```

### macOS (Apple Silicon and Intel)

Download `monet-*-macos-aarch64.tar.gz` (Apple Silicon) or `monet-*-macos-x86_64.tar.gz` (Intel) from the latest release:

```sh
tar -xzf monet-*-macos-aarch64.tar.gz           # use x86_64 on Intel Macs
sudo install -m 0755 monet /usr/local/bin/monet
monet
```

### Verify downloads

```sh
sha256sum -c --ignore-missing SHA256SUMS        # macOS: shasum -a 256 -c --ignore-missing SHA256SUMS
```

### From source, anywhere

Rust 1.74 or newer is all you need. The build works offline.

```sh
./scripts/build.sh && ./monet
```

Run Monet as your regular user in a UTF-8 terminal with `stty` available.

## Usage

```sh
monet                    # open the dashboard
monet --interval 500     # sample every 500 ms (250–10000, default 1000)
monet --no-color         # keep the layout, drop the colors (NO_COLOR works too)
monet --no-motion        # start without animation; useful over slow SSH
monet --once             # print one JSON snapshot and exit
monet | cat              # redirected output prints a plain interface report
```

## Views

| Key | View | What it shows |
| --- | --- | --- |
| `1` | Overview | Download, upload, socket and TCP round-trip readouts, the mirrored traffic waveform, connection history and the busiest apps |
| `2` | Links | A card per interface: live rates, sparklines, totals, packets/s, errors and drops, MAC, MTU, speed and addresses |
| `3` | Sockets | Connection history, a state breakdown and a scrollable table with endpoints, state, process, PID and live rate |
| `4` | System | Host details, DNS resolvers, collection notices, IPv4 routes and protocol counters |
| `5` | Flows | The busiest transfers with live meters and session totals; group, sort and inspect them |
| `6` | Analytics | Current, average, 95th percentile, peak and session volume; packets/s, faults, volume per link and link utilization |
| `7` | Latency | Mean TCP round-trip and retransmit history, RTT histogram, TCP states, top remote ports, sockets by process and slowest peers |
| `8` | Events | New remote connections and listeners, link changes, errors and drops, and traffic spikes |

<table>
  <tr>
    <td width="50%"><img src="docs/images/flows.png" alt="Flows view: connections ranked by transfer rate with their owning process"><br><sub><b>5 · Flows</b> — which app is uploading or downloading, and how fast</sub></td>
    <td width="50%"><img src="docs/images/sockets.png" alt="Sockets view: connection history, state breakdown and the socket table"><br><sub><b>3 · Sockets</b> — every socket with its owner and live rate</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/analytics.png" alt="Analytics view: bandwidth summary, packet charts, faults and link utilization"><br><sub><b>6 · Analytics</b> — averages, percentiles, peaks and volume</sub></td>
    <td><img src="docs/images/latency.png" alt="Latency view: round-trip history, RTT histogram, TCP states and slowest peers"><br><sub><b>7 · Latency</b> — round-trip times and retransmits</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/links.png" alt="Links view: one card per network interface"><br><sub><b>2 · Links</b> — one card per interface</sub></td>
    <td><img src="docs/images/events.png" alt="Event log: connections, listeners, link changes, faults and spikes"><br><sub><b>8 · Events</b> — what changed, and when</sub></td>
  </tr>
  <tr>
    <td><img src="docs/images/system.png" alt="System view: host details, DNS resolvers, routes and protocol counters"><br><sub><b>4 · System</b> — host, DNS, routes and counters</sub></td>
    <td><img src="docs/images/flow-detail.png" alt="Transfer detail: endpoints, live rate, session bytes, round-trip time and retransmits"><br><sub><b>Enter</b> in Flows — inspect one transfer</sub></td>
  </tr>
</table>

Small terminals get compact layouts, and long views scroll with a position readout in the footer:

<p align="center">
  <img src="docs/images/compact.png" alt="Monet in a 64 by 20 terminal" width="460">
</p>

The screenshots show a scripted demo session with documentation-range addresses, not a real machine.

## Keys

| Key | Action |
| --- | --- |
| `1` – `8` | Switch view |
| `[` / `]` | Cycle the interface the charts follow, including loopback |
| `↑` / `↓` or `k` / `j` | Scroll the view or move the selection (`PgUp` / `PgDn` jump ten rows) |
| `c` | Switch between braille and block charts |
| `m` | Turn motion (the light sweep, pulse and shimmer) on or off |
| `p` or `Space` | Pause or resume sampling |
| `?` | Show every key; any key closes the panel |
| `q` or `Ctrl+C` | Quit |

In **Flows**:

| Key | Action |
| --- | --- |
| `d` / `u` / `t` | Sort by download, upload or their total |
| `g` | Group by connection, remote IP or process |
| `b` | Switch between live bytes per second and session bytes |
| `l` | Include loopback when other interfaces exist |
| `Enter` | Inspect the selected row: endpoints, process and PID, byte counters, round-trip time and retransmits |

<p align="center">
  <img src="docs/images/help.png" alt="The key reference panel over the overview" width="700">
</p>

## How it measures

**Linux.** Interface totals come from the kernel counters in `/proc/net/dev`. Sockets come from `/proc/net`, and per-connection bytes, round-trip times and retransmits come from TCP socket diagnostics (`SOCK_DIAG`) in the current network namespace. Per-connection download is received TCP data; upload is TCP data acknowledged by the peer. Process ownership depends on Linux permissions, so other users' sockets may show no owner, and it refreshes every five seconds. If the environment blocks socket diagnostics, Monet shows the error and keeps the interface charts.

**macOS.** Per-connection bytes, round-trip times, retransmit counts and owning processes come from `nettop`; interface counters from `netstat -ibdn`; link details from `ifconfig -a`. Processes are shown by app name, so browser and Electron helpers count toward their app. Flows include TCP and QUIC. The headline download and upload count only the interfaces that carry the default route, which keeps bridges and most VPN setups from counting the same traffic twice. Idle tunnels and peer-to-peer links are hidden. macOS may hide hardware (MAC) addresses, in which case those fields stay blank.

**Everywhere.**

- The aggregate chart excludes loopback unless loopback is the only interface. Select a physical interface with `[` / `]` to measure that link alone, since virtual interfaces can count the same traffic twice.
- Interface charts include UDP and network overhead; per-connection accounting covers TCP (and QUIC on macOS).
- Session bytes are the deltas observed while sampling. Transfers that start and end between two samples can be missed, and up to 4,096 recently closed connections that moved data are kept.
- Charts keep 300 samples and scale to the peak in their visible window. The event log keeps the latest 500 entries.
- A spike is at least 1 MiB/s and four times the recent average. Errors and drops are logged at most once a minute per interface.
- Link utilization needs an interface that reports its speed, which Wi-Fi often does not.

## Development

```sh
cargo test --offline --locked      # unit and layout tests
./scripts/build.sh                 # release build to ./monet
python3 tests/smoke.py             # drives the real binary through a pseudo-terminal
```

Print every view as text for a quick visual check, on this machine or with the scripted demo session:

```sh
cargo test --offline preview -- --ignored --nocapture
MONET_PREVIEW_DEMO=1 MONET_PREVIEW=120x36 cargo test --offline preview -- --ignored --nocapture
```

Regenerate the README images (needs Chrome or Chromium, and Pillow):

```sh
python3 scripts/screenshots.py
```

Package a built target locally into `dist/` with `./scripts/package-release.sh <target-triple>`. Releases are built and published automatically by GitHub Actions when a `v*` tag is pushed.

## Sponsor

If Monet is useful to you, you can [sponsor its development](https://github.com/sponsors/abedinia).

## License

MIT. See [LICENSE](LICENSE).
