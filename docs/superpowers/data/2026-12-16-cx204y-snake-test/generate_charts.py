#!/usr/bin/env python3
"""Generate publication-grade SVG diagrams and charts for the CX204Y 52-port snake test report.

Follows validated light-surface dataviz palette:
  Surface:       #ffffff
  Primary ink:   #191919
  Secondary ink: #666666
  Gridline:      #e7e7e7
  Axis/baseline: #c2c2c2
  Series 1:      #257de0 (blue)
  Series 2:      #f47230 (orange)
  Series 3:      #00b894 (aqua)
  Status good:   #0aac23 (ink #006c10)
"""

import json
import os

OUT_DIR = "/home/sheldon-qi/sonic-buildimage/docs/superpowers/data/2026-12-16-cx204y-snake-test"
SOAK_8H_JSON = "/home/sheldon-qi/scratch/cx204/snake-test-20261215/r1-afi-soak-8h-status.json"

FONT = 'system-ui, -apple-system, "Segoe UI", Roboto, Helvetica, Arial, sans-serif'
C_BG = "#ffffff"
C_INK = "#191919"
C_SUB = "#666666"
C_GRID = "#e7e7e7"
C_AXIS = "#c2c2c2"
C_CARD = "#f9f9f9"
C_BORDER = "#e0e0e0"
C_S1 = "#257de0"
C_S2 = "#f47230"
C_S3 = "#00b894"
C_GOOD = "#0aac23"
C_GOOD_TXT = "#006c10"
C_MUTED_FILL = "#efefef"
C_MUTED_STROKE = "#cccccc"
C_MUTED_TXT = "#8c8c8c"


def svg_header(w, h):
    return [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">',
        "<style>",
        f'  text {{ font-family: {FONT}; fill: {C_INK}; }}',
        '  .title { font-size: 16px; font-weight: 600; }',
        '  .subtitle { font-size: 12px; fill: #666666; }',
        '  .panel-title { font-size: 13px; font-weight: 600; }',
        '  .axis-label { font-size: 11px; fill: #666666; }',
        '  .tick { font-size: 11px; fill: #666666; font-variant-numeric: tabular-nums; }',
        '  .val-label { font-size: 11px; font-weight: 600; fill: #191919; font-variant-numeric: tabular-nums; }',
        '  .legend { font-size: 11.5px; fill: #191919; }',
        '  .note { font-size: 10.5px; fill: #666666; }',
        '  .port-num { font-size: 8.5px; font-weight: 600; font-variant-numeric: tabular-nums; }',
        "</style>",
        f'<rect x="0" y="0" width="{w}" height="{h}" fill="{C_BG}" rx="6"/>',
    ]


def rounded_top_rect(x, y, w, h, r=4, fill=C_S1):
    if h <= 0:
        return ""
    r = min(r, w / 2.0, h)
    return (
        f'<path d="M {x:.2f} {y + h:.2f} '
        f'L {x:.2f} {y + r:.2f} '
        f'Q {x:.2f} {y:.2f} {x + r:.2f} {y:.2f} '
        f'L {x + w - r:.2f} {y:.2f} '
        f'Q {x + w:.2f} {y:.2f} {x + w:.2f} {y + r:.2f} '
        f'L {x + w:.2f} {y + h:.2f} Z" fill="{fill}"/>'
    )


def build_fig1_cabling():
    W, H = 1080, 1054
    out = svg_header(W, H)

    out.append(f'<text x="28" y="34" class="title">Physical Cabling and L2 VLAN Snake Topology (Two-Round 52-Port &amp; Full 50-Port Simultaneous)</text>')
    out.append(f'<text x="28" y="54" class="subtitle">Novarq Tactical 1000 v3 (LAN9696 AFI) drives bidirectional traffic through 26 ports/round (R1/R2) or 50 ports simultaneously (48× 1G + 2× 10G)</text>')

    # Legend row — spaced to fit well within W=1080
    ly = 78
    legend_items = [
        ("rect", C_S1, "#1757ac", "Active port"),
        ("rect", C_MUTED_FILL, C_MUTED_STROKE, "Inactive port"),
        ("line", C_S1, "none", "External RJ45 1G patch loop"),
        ("dash", C_S2, "none", "Internal ASIC untagged VLAN hop"),
        ("thick", C_S3, "none", "10G SFP+ DAC (CW / CCW)"),
    ]
    lx = 28
    for kind, col, stroke, label in legend_items:
        if kind == "rect":
            out.append(f'<rect x="{lx}" y="{ly - 9}" width="12" height="10" rx="2" fill="{col}" stroke="{stroke}" stroke-width="1"/>')
        elif kind == "line":
            out.append(f'<line x1="{lx}" y1="{ly - 4}" x2="{lx + 18}" y2="{ly - 4}" stroke="{col}" stroke-width="2.2" stroke-linecap="round"/>')
        elif kind == "dash":
            out.append(f'<line x1="{lx}" y1="{ly - 4}" x2="{lx + 18}" y2="{ly - 4}" stroke="{col}" stroke-width="2" stroke-dasharray="4 3" stroke-linecap="round"/>')
        elif kind == "thick":
            out.append(f'<line x1="{lx}" y1="{ly - 4}" x2="{lx + 18}" y2="{ly - 4}" stroke="{col}" stroke-width="3" stroke-linecap="round"/>')
        tx = lx + (18 if kind == "rect" else 24)
        out.append(f'<text x="{tx}" y="{ly}" class="legend">{label}</text>')
        lx = tx + len(label) * 6.4 + 20

    def draw_round_card(y0, round_num, title_str, subtitle_str, active_copper_range, sfp_map, cascade_ranges):
        ch = 296
        out.append(f'<rect x="24" y="{y0}" width="{W - 48}" height="{ch}" rx="8" fill="{C_CARD}" stroke="{C_BORDER}" stroke-width="1"/>')
        out.append(f'<text x="42" y="{y0 + 26}" class="panel-title">{title_str}</text>')
        out.append(f'<text x="42" y="{y0 + 44}" class="note">{subtitle_str}</text>')

        # Novarq box (left)
        nx, ny, nw, nh = 42, y0 + 62, 176, 212
        out.append(f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="6" fill="{C_BG}" stroke="{C_AXIS}" stroke-width="1.2"/>')
        out.append(f'<text x="{nx + 12}" y="{ny + 22}" class="val-label">Novarq Tactical 1000 v3</text>')
        out.append(f'<text x="{nx + 12}" y="{ny + 38}" class="note">LAN9696 ASIC · AFI Kernel</text>')
        out.append(f'<text x="{nx + 12}" y="{ny + 54}" class="note">Standalone ports (no bridge)</text>')
        out.append(f'<text x="{nx + 12}" y="{ny + 70}" class="note">Zero-CPU hardware RX sink</text>')

        s1y = ny + 114
        s4y = ny + 162
        for py, pname, tag in [(s1y, "sfp1", "10G AFI TX/RX"), (s4y, "sfp4", "10G AFI TX/RX")]:
            out.append(f'<rect x="{nx + 104}" y="{py - 11}" width="64" height="22" rx="3" fill="{C_S3}"/>')
            out.append(f'<text x="{nx + 136}" y="{py + 3}" text-anchor="middle" style="font-size:11px;font-weight:600;fill:#ffffff;">{pname}</text>')
            out.append(f'<text x="{nx + 12}" y="{py + 3}" class="note">{tag}</text>')

        # CX204Y Chassis box (right)
        cx, cy, cw, ch_box = 282, y0 + 62, 756, 212
        out.append(f'<rect x="{cx}" y="{cy}" width="{cw}" height="{ch_box}" rx="6" fill="{C_BG}" stroke="{C_AXIS}" stroke-width="1.2"/>')
        out.append(f'<text x="{cx + 14}" y="{cy + 22}" class="val-label">Asterfusion CX204Y-48GT-M-S (DUT — SONiC Ubuntu 26.04 Rock · Official Marvell SAI)</text>')
        out.append(f'<text x="{cx + 14}" y="{cy + 38}" class="note">Front panel: 48× 1G RJ45 (odd top / even bottom) + 4× 25G SFP28 (configured 10G, FEC none, autoneg off, MTU 9216)</text>')

        pw, ph = 20, 18
        top_y = cy + 92
        bot_y = cy + 132
        port_pos = {}

        for col in range(24):
            bank_gap = 14 if col >= 12 else 0
            px = cx + 16 + col * 24 + bank_gap
            p_odd = col * 2 + 1
            p_even = col * 2 + 2
            port_pos[p_odd] = (px + pw / 2.0, top_y + ph / 2.0, px, top_y)
            port_pos[p_even] = (px + pw / 2.0, bot_y + ph / 2.0, px, bot_y)

            for pnum, py in [(p_odd, top_y), (p_even, bot_y)]:
                active = active_copper_range[0] <= pnum <= active_copper_range[1]
                fill = C_S1 if active else C_MUTED_FILL
                stroke = "#1757ac" if active else C_MUTED_STROKE
                tfill = "#ffffff" if active else C_MUTED_TXT
                out.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="3" fill="{fill}" stroke="{stroke}" stroke-width="0.9"/>')
                out.append(f'<text x="{px + pw/2:.1f}" y="{py + 12.2:.1f}" text-anchor="middle" class="port-num" style="fill:{tfill};">{pnum}</text>')

        # Bank headers cleanly placed at cy + 56 (well above Vlan1000 dashed line at top_y - 16 = cy + 76)
        b1_x = (port_pos[1][0] + port_pos[23][0]) / 2.0
        b2_x = (port_pos[25][0] + port_pos[47][0]) / 2.0
        out.append(f'<text x="{b1_x:.1f}" y="{cy + 56}" text-anchor="middle" class="note">Ports 1–24</text>')
        out.append(f'<text x="{b2_x:.1f}" y="{cy + 56}" text-anchor="middle" class="note">Ports 25–48</text>')

        # Draw external RJ45 patch loops
        for p_odd in range(active_copper_range[0], active_copper_range[1], 2):
            x_mid = port_pos[p_odd][0]
            out.append(f'<line x1="{x_mid:.1f}" y1="{top_y + ph}" x2="{x_mid:.1f}" y2="{bot_y}" stroke="{C_S1}" stroke-width="2.6"/>')

        # Draw internal ASIC VLAN hops (even -> next odd)
        for p_even in range(active_copper_range[0] + 1, active_copper_range[1], 2):
            p_next = p_even + 1
            x1 = port_pos[p_even][0] + 4
            y1 = bot_y
            x2 = port_pos[p_next][0] - 4
            y2 = top_y + ph
            out.append(f'<path d="M {x1:.1f} {y1:.1f} C {x1:.1f} {(y1+y2)/2:.1f}, {x2:.1f} {(y1+y2)/2:.1f}, {x2:.1f} {y2:.1f}" fill="none" stroke="{C_S2}" stroke-width="1.7" stroke-dasharray="3.5 2.5"/>')

        # Draw SFP28 block (49, 50, 51, 52)
        sx0 = cx + 622
        sfp_coords = {
            49: (sx0, top_y),
            51: (sx0 + 58, top_y),
            50: (sx0, bot_y),
            52: (sx0 + 58, bot_y),
        }
        sw, sh = 48, 22
        active_sfps = set(sfp_map.values())
        out.append(f'<text x="{sx0 + 53}" y="{cy + 56}" text-anchor="middle" class="note">SFP28 (10G)</text>')
        for pnum, (spx, spy) in sfp_coords.items():
            active = pnum in active_sfps
            fill = C_S3 if active else C_MUTED_FILL
            stroke = "#00876c" if active else C_MUTED_STROKE
            tfill = "#ffffff" if active else C_MUTED_TXT
            out.append(f'<rect x="{spx}" y="{spy - 2}" width="{sw}" height="{sh}" rx="3" fill="{fill}" stroke="{stroke}" stroke-width="1"/>')
            out.append(f'<text x="{spx + sw/2:.1f}" y="{spy + 12.5:.1f}" text-anchor="middle" style="font-size:10px;font-weight:600;fill:{tfill};">Eth{pnum}</text>')

        # Highlight 88E1780 clock-cascade group(s) cleanly below ports
        for c_start, c_end in cascade_ranges:
            x_cs = port_pos[c_start][2] - 2
            x_ce = port_pos[c_end][2] + pw + 2
            by = bot_y + ph + 10
            out.append(f'<path d="M {x_cs} {by - 3} L {x_cs} {by} L {x_ce} {by} L {x_ce} {by - 3}" fill="none" stroke="{C_SUB}" stroke-width="1.1"/>')
            out.append(f'<text x="{(x_cs + x_ce)/2:.1f}" y="{by + 13}" text-anchor="middle" class="note">Ports {c_start}–{c_end} (88E1780 cascade)</text>')

        # Internal entry/exit VLAN hops routed cleanly without colliding with any text
        if round_num == 1:
            x_e = sfp_coords[49][0] + 24
            x_1 = port_pos[1][0]
            vy_top = top_y - 16
            out.append(f'<path d="M {x_1:.1f} {top_y} L {x_1:.1f} {vy_top} L {x_e:.1f} {vy_top} L {x_e:.1f} {top_y - 2}" fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{(port_pos[23][0] + port_pos[25][0])/2:.1f}" y="{vy_top - 4}" text-anchor="middle" class="note">Vlan1000 (Eth49 ↔ Eth1)</text>')

            x_x = sfp_coords[52][0] + 24
            y_x = sfp_coords[52][1] + sh - 2
            x_24 = port_pos[24][0]
            vy_bot = bot_y + ph + 34
            out.append(f'<path d="M {x_24:.1f} {bot_y + ph} L {x_24:.1f} {vy_bot} L {x_x:.1f} {vy_bot} L {x_x:.1f} {y_x}" fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{(x_24 + x_x)/2:.1f}" y="{vy_bot + 14}" text-anchor="middle" class="note">Vlan1001 (Eth24 ↔ Eth52)</text>')
        elif round_num == 2:
            x_25 = port_pos[25][0]
            vy_top = top_y - 16
            x_turn = sfp_coords[50][0] - 10
            out.append(f'<path d="M {x_25:.1f} {top_y} L {x_25:.1f} {vy_top} L {x_turn:.1f} {vy_top} L {x_turn:.1f} {bot_y + 9} L {sfp_coords[50][0]:.1f} {bot_y + 9}" fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{(x_25 + x_turn)/2:.1f}" y="{vy_top - 4}" text-anchor="middle" class="note">Vlan1000 (Eth50 ↔ Eth25)</text>')

            x_48 = port_pos[48][0]
            vy_bot = bot_y + ph + 34
            x_right = sfp_coords[51][0] + sw + 8
            out.append(f'<path d="M {x_48:.1f} {bot_y + ph} L {x_48:.1f} {vy_bot} L {x_right:.1f} {vy_bot} L {x_right:.1f} {top_y + 9} L {sfp_coords[51][0] + sw:.1f} {top_y + 9}" fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{(sfp_coords[50][0] + x_right)/2 - 12:.1f}" y="{vy_bot + 14}" text-anchor="middle" class="note">Vlan1001 (Eth48 ↔ Eth51)</text>')
        else:
            x_1 = port_pos[1][0]
            x_51 = sfp_coords[51][0] + 24
            vy_top = top_y - 16
            out.append(f'<path d="M {x_1:.1f} {top_y} L {x_1:.1f} {vy_top} L {x_51:.1f} {vy_top} L {x_51:.1f} {top_y - 2}" fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{(port_pos[23][0] + port_pos[25][0])/2:.1f}" y="{vy_top - 4}" text-anchor="middle" class="note">Vlan100 (Eth51 ↔ Eth1)</text>')

            x_48 = port_pos[48][0]
            x_50 = sfp_coords[50][0] + 24
            y_50 = sfp_coords[50][1] + sh - 2
            vy_bot = bot_y + ph + 34
            out.append(f'<path d="M {x_48:.1f} {bot_y + ph} L {x_48:.1f} {vy_bot} L {x_50:.1f} {vy_bot} L {x_50:.1f} {y_50}" fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{sfp_coords[50][0] + 44:.1f}" y="{vy_bot + 14}" text-anchor="middle" class="note">Vlan124 (Eth48 ↔ Eth50)</text>')

        # 2× 10G SFP+ DAC cables
        if round_num == 1:
            dac_pairs = [(s1y, "sfp1 ↔ Eth49", C_S3), (s4y, "sfp4 ↔ Eth52", C_S3)]
        else:
            dac_pairs = [(s1y, "sfp1 ↔ Eth51", C_S3), (s4y, "sfp4 ↔ Eth50", C_S3)]
        for py, dlabel, col in dac_pairs:
            out.append(f'<line x1="{nx + 168}" y1="{py}" x2="{cx}" y2="{py}" stroke="{col}" stroke-width="3"/>')
            out.append(f'<polygon points="{cx},{py} {cx-7},{py-4} {cx-7},{py+4}" fill="{col}"/>')
            out.append(f'<polygon points="{nx+168},{py} {nx+175},{py-4} {nx+175},{py+4}" fill="{col}"/>')
            out.append(f'<text x="{(nx + 168 + cx)/2:.1f}" y="{py - 7}" text-anchor="middle" style="font-size:9.5px;font-weight:600;fill:#191919;">{dlabel}</text>')

    draw_round_card(
        96, 1,
        "Round 1 — Copper Ports Ethernet1–24 + Uplinks Ethernet49, Ethernet52 (26 Active Ports)",
        "CW flow: sfp1 → Eth49 → [Vlan1000] → Eth1 ═ Eth2 → [Vlan101] → … → Eth23 ═ Eth24 → [Vlan1001] → Eth52 → sfp4 (CCW exact reverse)",
        (1, 24), {"sfp1": 49, "sfp4": 52}, [(9, 16)]
    )
    draw_round_card(
        410, 2,
        "Round 2 — Copper Ports Ethernet25–48 + Uplinks Ethernet50, Ethernet51 (26 Active Ports)",
        "CW flow: sfp1 → Eth51 → [Vlan1001] → Eth48 ═ Eth47 → [Vlan111] → … → Eth26 ═ Eth25 → [Vlan1000] → Eth50 → sfp4 (CCW exact reverse)",
        (25, 48), {"sfp1": 51, "sfp4": 50}, [(41, 48)]
    )
    draw_round_card(
        724, 3,
        "Full 50-Port Simultaneous Snake — All Copper Ports Ethernet1–48 + Uplinks Ethernet50, Ethernet51 (50 Active Ports)",
        "CW flow: sfp1 → Eth51 → [Vlan100] → Eth1 ═ Eth2 → [Vlan101] → … → Eth47 ═ Eth48 → [Vlan124] → Eth50 → sfp4 (24× RJ45 loops + 25 VLANs)",
        (1, 48), {"sfp1": 51, "sfp4": 50}, [(9, 16), (41, 48)]
    )

    out.append(f'<text x="28" y="{H - 12}" class="note">Note: Each external 1G RJ45 cable pairs an odd/even port (1↔2, 3↔4, …); isolated untagged VLANs pair each even port to the next odd port (2↔3, 4↔5, …). No L2 loop is formed.</text>')
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig1-cabling-topology.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def build_fig2_1g_framesizes():
    W, H = 980, 390
    out = svg_header(W, H)

    out.append(f'<text x="28" y="34" class="title">26-Port 1G Snake Forwarding Rate and L2 Goodput by Frame Size</text>')
    out.append(f'<text x="28" y="54" class="subtitle">CX204Y-48GT-M-S aggregate across 26 active ports (RFC 2544 64 B – 1518 B + 9000 B Jumbo) — 100% line rate, 0 drops</text>')

    sizes = ["64 B", "128 B", "256 B", "512 B", "1024 B", "1280 B", "1518 B", "9000 B"]
    # Measured Round 1 RFC 2544 wire-speed (1000.0 Mbps/dir) aggregate across 26 ports:
    # Packet rate = 26 ports * 2 dirs * fps_1g (in Mpps)
    # 64B: 1.4881 * 52 = 77.38; 128B: 0.8446 * 52 = 43.92; 256B: 0.4529 * 52 = 23.55;
    # 512B: 0.2350 * 52 = 12.22; 1024B: 0.1197 * 52 = 6.23; 1280B: 0.0962 * 52 = 5.00;
    # 1518B: 0.08127 * 52 = 4.23; 9000B: 0.01386 * 52 = 0.72
    mpps_vals = [77.38, 43.92, 23.55, 12.22, 6.23, 5.00, 4.23, 0.72]
    # Measured L2 goodput (Gbps, 26 ports summed, from actual measured agg_26p_L2 * 8 / dur):
    # 64B: 297.00 GB / 60s * 8 = 39.60; 128B: 84.16 / 15 * 8 = 44.89; 256B: 90.25 / 15 * 8 = 48.13;
    # 512B: 93.62 / 15 * 8 = 49.93; 1024B: 95.39 / 15 * 8 = 50.87; 1280B: 95.74 / 15 * 8 = 51.06;
    # 1518B: 384.65 / 60 * 8 = 51.29; 9000B: 388.41 / 60 * 8 = 51.79
    gbps_vals = [39.60, 44.89, 48.13, 49.93, 50.87, 51.06, 51.29, 51.79]

    def draw_col_panel(px, py, pw, ph, ptitle, unit, vals, ymax, yticks, label_idxs, ref_line=None):
        out.append(f'<text x="{px}" y="{py - 12}" class="panel-title">{ptitle}</text>')
        ml, mr, mt, mb = 44, 14, 16, 44
        gx, gy = px + ml, py + mt
        gw, gh = pw - ml - mr, ph - mt - mb

        # Gridlines (solid hairline)
        for yt in yticks:
            yy = gy + gh - (yt / ymax) * gh
            stroke = C_AXIS if yt == 0 else C_GRID
            out.append(f'<line x1="{gx}" y1="{yy:.1f}" x2="{gx + gw}" y2="{yy:.1f}" stroke="{stroke}" stroke-width="1"/>')
            out.append(f'<text x="{gx - 8}" y="{yy + 4:.1f}" text-anchor="end" class="tick">{yt}</text>')
        out.append(f'<text x="{gx - 8}" y="{gy - 6}" text-anchor="end" class="axis-label">{unit}</text>')

        if ref_line is not None:
            rval, rtxt = ref_line
            ry = gy + gh - (rval / ymax) * gh
            out.append(f'<line x1="{gx}" y1="{ry:.1f}" x2="{gx + gw}" y2="{ry:.1f}" stroke="{C_SUB}" stroke-width="1" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{gx + 4}" y="{ry - 6:.1f}" text-anchor="start" class="note">{rtxt}</text>')

        # Bars (thin <= 24px, rounded top 4px, square baseline)
        n = len(sizes)
        slot = gw / n
        bw = 22
        for i, (sz, val) in enumerate(zip(sizes, vals)):
            cx = gx + (i + 0.5) * slot
            bh = (val / ymax) * gh
            bx = cx - bw / 2.0
            by = gy + gh - bh
            out.append(rounded_top_rect(bx, by, bw, bh, r=4, fill=C_S1))
            out.append(f'<text x="{cx:.1f}" y="{gy + gh + 18}" text-anchor="middle" class="tick">{sz}</text>')
            if i in label_idxs:
                lbl = f"{val:.1f}" if val >= 10 else f"{val:.2f}"
                out.append(f'<text x="{cx:.1f}" y="{by - 6:.1f}" text-anchor="middle" class="val-label">{lbl}</text>')

        out.append(f'<text x="{gx + gw/2:.1f}" y="{gy + gh + 38}" text-anchor="middle" class="axis-label">Ethernet Frame Size (L2 incl. 4 B FCS)</text>')

    draw_col_panel(
        28, 96, 452, 260,
        "A. Aggregate Packet Rate (26 Ports Summed)", "Mpps",
        mpps_vals, 85, [0, 20, 40, 60, 80], {0, 6, 7},
    )
    out.append(f'<text x="466" y="132" text-anchor="end" class="note">64 B stresses forwarding pipeline 107× harder</text>')
    out.append(f'<text x="466" y="146" text-anchor="end" class="note">in packets/s than 9000 B Jumbo</text>')

    draw_col_panel(
        508, 96, 444, 260,
        "B. Aggregate L2 Goodput (26 Ports Summed)", "Gbps",
        gbps_vals, 60, [0, 10, 20, 30, 40, 50, 60], {0, 7},
        ref_line=(52.0, "52.0 Gbps L1 wire ceiling (26× 2 Gbps)"),
    )

    out.append(f'<text x="28" y="{H - 12}" class="note">Source: Round 1 RFC 2544 wire-speed sweep (r1-rfc2544.log); Round 1 and Round 2 AFI sweeps (64/256/512/1518/9000 B at 999 Mbps L1) match within 0.1%.</text>')
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig2-1g-snake-framesizes.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def build_fig3_10g():
    W, H = 980, 400
    out = svg_header(W, H)

    out.append(f'<text x="28" y="34" class="title">10G SFP28 Uplinks Full-Duplex Verification (All 4 Uplinks, 60 s per Frame Size)</text>')
    out.append(f'<text x="28" y="54" class="subtitle">Round 1 Eth49/52 (Bridge Ring, 10,000 Mbps/dir) vs. Round 2 Eth50/51 (LAN9696 AFI, 9,990 Mbps/dir) — 0 drops, exact 1:1 match</text>')

    # Legend (2 categorical series)
    ly = 80
    out.append(f'<rect x="28" y="{ly - 9}" width="12" height="10" rx="2" fill="{C_S1}"/>')
    out.append(f'<text x="46" y="{ly}" class="legend">Round 1: Eth49 / Eth52 (Bridge Ring, 10,000 Mbps/dir)</text>')
    out.append(f'<rect x="410" y="{ly - 9}" width="12" height="10" rx="2" fill="{C_S2}"/>')
    out.append(f'<text x="428" y="{ly}" class="legend">Round 2: Eth50 / Eth51 (LAN9696 AFI, 9,990 Mbps/dir)</text>')

    cats = ["64 B", "1518 B", "9000 B"]
    gb_r1 = [228.46, 295.98, 299.19]
    gb_r2 = [228.34, 295.80, 299.02]
    mpps_r1 = [29.76, 1.63, 0.28]
    mpps_r2 = [29.73, 1.62, 0.28]

    def draw_grouped_panel(px, py, pw, ph, ptitle, unit, v1, v2, ymax, yticks, label_idxs):
        out.append(f'<text x="{px}" y="{py - 12}" class="panel-title">{ptitle}</text>')
        ml, mr, mt, mb = 44, 14, 16, 44
        gx, gy = px + ml, py + mt
        gw, gh = pw - ml - mr, ph - mt - mb

        for yt in yticks:
            yy = gy + gh - (yt / ymax) * gh
            stroke = C_AXIS if yt == 0 else C_GRID
            out.append(f'<line x1="{gx}" y1="{yy:.1f}" x2="{gx + gw}" y2="{yy:.1f}" stroke="{stroke}" stroke-width="1"/>')
            out.append(f'<text x="{gx - 8}" y="{yy + 4:.1f}" text-anchor="end" class="tick">{yt}</text>')
        out.append(f'<text x="{gx - 8}" y="{gy - 6}" text-anchor="end" class="axis-label">{unit}</text>')

        n = len(cats)
        slot = gw / n
        bw = 22
        gap = 2  # 2px surface gap between adjacent bars
        for i, cat in enumerate(cats):
            cx = gx + (i + 0.5) * slot
            x1 = cx - bw - gap / 2.0
            x2 = cx + gap / 2.0
            h1 = (v1[i] / ymax) * gh
            h2 = (v2[i] / ymax) * gh
            y1 = gy + gh - h1
            y2 = gy + gh - h2
            out.append(rounded_top_rect(x1, y1, bw, h1, r=4, fill=C_S1))
            out.append(rounded_top_rect(x2, y2, bw, h2, r=4, fill=C_S2))
            out.append(f'<text x="{cx:.1f}" y="{gy + gh + 18}" text-anchor="middle" class="tick">{cat}</text>')
            if i in label_idxs:
                f1 = f"{v1[i]:.1f}" if v1[i] >= 10 else f"{v1[i]:.2f}"
                f2 = f"{v2[i]:.1f}" if v2[i] >= 10 else f"{v2[i]:.2f}"
                # Avoid overlap when both bars are almost identical height: place clean combined label centered
                if abs(v1[i] - v2[i]) / ymax < 0.03:
                    top_y = min(y1, y2) - 6
                    out.append(f'<text x="{cx:.1f}" y="{top_y:.1f}" text-anchor="middle" class="val-label">{f1} / {f2}</text>')
                else:
                    out.append(f'<text x="{x1 + bw/2:.1f}" y="{y1 - 6:.1f}" text-anchor="middle" class="val-label">{f1}</text>')
                    out.append(f'<text x="{x2 + bw/2:.1f}" y="{y2 - 6:.1f}" text-anchor="middle" class="val-label">{f2}</text>')

        out.append(f'<text x="{gx + gw/2:.1f}" y="{gy + gh + 38}" text-anchor="middle" class="axis-label">Ethernet Frame Size (L2 incl. 4 B FCS)</text>')

    draw_grouped_panel(
        28, 120, 448, 244,
        "A. 60-Second Aggregate L2 Volume (2 Ports Summed)", "GB",
        gb_r1, gb_r2, 340, [0, 100, 200, 300], {0, 2},
    )
    draw_grouped_panel(
        504, 120, 448, 244,
        "B. Bidirectional Packet Rate (2 Ports Summed)", "Mpps",
        mpps_r1, mpps_r2, 35, [0, 10, 20, 30], {0, 2},
    )

    out.append(f'<text x="28" y="{H - 12}" class="note">Source: r1-10g-fullduplex.log (823.63 GB total) and r2-10g-afi-fullduplex.log (823.16 GB total; Novarq FDMA IRQs: 88–156 per 60 s run).</text>')
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig3-10g-fullduplex.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def build_fig4_soak8h():
    d = json.load(open(SOAK_8H_JSON))
    cps = d["checkpoints"]
    W, H = 980, 672
    out = svg_header(W, H)

    out.append(f'<text x="28" y="34" class="title">8-Hour 64 B Stability Soak Telemetry (Round 1: 26 Ports, 85.67B Frames, 142.55 TB L2)</text>')
    out.append(f'<text x="28" y="54" class="subtitle">97 five-minute checkpoints from 14:22 to 22:22 UTC — 0 drops, 0 errors, 0 exact-count mismatches across all 26 CX204Y ports</text>')

    ly = 80
    out.append(f'<line x1="28" y1="{ly - 4}" x2="46" y2="{ly - 4}" stroke="{C_S1}" stroke-width="2.4" stroke-linecap="round"/>')
    out.append(f'<text x="52" y="{ly}" class="legend">CX204Y-48GT-M-S (DUT — AC5X / SONiC Rock)</text>')
    out.append(f'<line x1="378" y1="{ly - 4}" x2="396" y2="{ly - 4}" stroke="{C_S2}" stroke-width="2.4" stroke-linecap="round"/>')
    out.append(f'<text x="402" y="{ly}" class="legend">Novarq Tactical 1000 v3 (LAN9696 AFI Generator)</text>')

    gx, gw = 76, 788  # generous 116px right margin for direct end labels
    xmax = 8.0
    xticks = [0, 1, 2, 3, 4, 5, 6, 7, 8]

    def tx(h):
        return gx + (h / xmax) * gw

    def draw_ts_panel(py, ph, ptitle, unit, ymin, ymax, yticks, series_list, show_xlabels=False):
        out.append(f'<text x="28" y="{py - 16}" class="panel-title">{ptitle}</text>')
        gy = py + 12
        gh = ph - 26

        def ty(v):
            return gy + gh - ((v - ymin) / (ymax - ymin)) * gh

        for xt in xticks:
            xx = tx(xt)
            out.append(f'<line x1="{xx:.1f}" y1="{gy}" x2="{xx:.1f}" y2="{gy + gh}" stroke="#f2f2f2" stroke-width="1"/>')

        for yt in yticks:
            yy = ty(yt)
            stroke = C_AXIS if yt == ymin else C_GRID
            out.append(f'<line x1="{gx}" y1="{yy:.1f}" x2="{gx + gw}" y2="{yy:.1f}" stroke="{stroke}" stroke-width="1"/>')
            lbl = f"{yt:,}" if yt >= 1000 else str(yt)
            out.append(f'<text x="{gx - 8}" y="{yy + 4:.1f}" text-anchor="end" class="tick">{lbl}</text>')
        out.append(f'<text x="{gx - 8}" y="{gy - 10}" text-anchor="end" class="axis-label">{unit}</text>')

        for s in series_list:
            pts = s["pts"]
            col = s["color"]
            path_d = " ".join(
                f"{'M' if i == 0 else 'L'} {tx(h):.1f} {ty(v):.1f}"
                for i, (h, v) in enumerate(pts)
            )
            if s.get("wash"):
                wash_d = path_d + f" L {tx(pts[-1][0]):.1f} {gy + gh:.1f} L {tx(pts[0][0]):.1f} {gy + gh:.1f} Z"
                out.append(f'<path d="{wash_d}" fill="{col}" fill-opacity="0.09"/>')
            out.append(f'<path d="{path_d}" fill="none" stroke="{col}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>')
            ex, ey = tx(pts[-1][0]), ty(pts[-1][1])
            out.append(f'<circle cx="{ex:.1f}" cy="{ey:.1f}" r="4.5" fill="{col}" stroke="{C_BG}" stroke-width="2"/>')
            dy = s.get("label_dy", 4)
            out.append(f'<text x="{ex + 10:.1f}" y="{ey + dy:.1f}" class="val-label">{s["end_label"]}</text>')

        if show_xlabels:
            for xt in xticks:
                xx = tx(xt)
                out.append(f'<text x="{xx:.1f}" y="{gy + gh + 18}" text-anchor="middle" class="tick">{xt}h</text>')
            out.append(f'<text x="{gx + gw/2:.1f}" y="{gy + gh + 38}" text-anchor="middle" class="axis-label">Elapsed Soak Time (Hours)</text>')

    rate_pts = [(c["elapsed_s"] / 3600.0, c["cw_mbps"]) for c in cps[1:]]
    draw_ts_panel(
        122, 134,
        "A. Bidirectional L1 Rate (CW &amp; CCW Identical — Steady State)", "Mbps/dir",
        990, 1005, [990, 995, 1000, 1005],
        [{"pts": rate_pts, "color": C_S1, "wash": True, "end_label": "999.31 Mbps"}],
        show_xlabels=False,
    )
    out.append(f'<text x="{gx + 10}" y="206" class="note">Range across 96 five-minute intervals: 999.30 – 999.32 Mbps (1.4871 Mpps/dir, zero throughput drift)</text>')

    ac5x_pts = [(c["elapsed_s"] / 3600.0, c["ac5x_c"]) for c in cps]
    nv_pts = [(c["elapsed_s"] / 3600.0, c["nv_c"]) for c in cps]
    draw_ts_panel(
        294, 150,
        "B. Switch Thermals (Continuous 77.3 Mpps 64 B Load)", "°C",
        20, 70, [20, 30, 40, 50, 60, 70],
        [
            {"pts": nv_pts, "color": C_S2, "end_label": "55.6°C"},
            {"pts": ac5x_pts, "color": C_S1, "end_label": "36.0°C"},
        ],
        show_xlabels=False,
    )
    out.append(f'<text x="{gx + 10}" y="324" class="note">Novarq LAN9696 peak 56.3°C  ·  CX204Y AC5X peak 37.0°C (High TH 75°C, Crit 95°C)</text>')

    cx_mem_pts = [(c["elapsed_s"] / 3600.0, c["cx_mem_avail_mb"]) for c in cps]
    nv_mem_pts = [(c["elapsed_s"] / 3600.0, c["nv_mem_avail_mb"]) for c in cps]
    draw_ts_panel(
        482, 140,
        "C. Available Host Memory (No Memory Leak Over 8 Hours)", "MB",
        1400, 2000, [1400, 1600, 1800, 2000],
        [
            {"pts": nv_mem_pts, "color": C_S2, "end_label": "1,849 MB", "label_dy": -4},
            {"pts": cx_mem_pts, "color": C_S1, "end_label": "1,828 MB", "label_dy": 12},
        ],
        show_xlabels=True,
    )

    out.append(f'<text x="28" y="{H - 12}" class="note">Source: r1-afi-soak-8h-status.json (final post-drain CX204Y MemAvailable: 1,841.2 MB; Novarq FDMA IRQs: 66,310 total ≈ 2.3/s control traffic, CPU load 0.00).</text>')
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig4-soak-8h-telemetry.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def build_fig5_50port_snake():
    W, H = 980, 418
    out = svg_header(W, H)

    out.append(f'<text x="28" y="34" class="title">Full 50-Port Simultaneous Snake vs. 26-Port Half-Bank (999 Mbps/Dir AFI)</text>')
    out.append(f'<text x="28" y="54" class="subtitle">All 48× 1G RJ45 + 2× 10G SFP28 active simultaneously (99.90 Gbps L1 aggregate) — 0 drops, 0 mismatches, peak Q0 watermark ≤ 512 B</text>')

    ly = 80
    out.append(f'<rect x="28" y="{ly - 9}" width="12" height="10" rx="2" fill="{C_S1}"/>')
    out.append(f'<text x="46" y="{ly}" class="legend">50-Port Simultaneous (Eth1–48 + Eth50/51 · 25 VLAN hops · 99.90 Gbps L1)</text>')
    out.append(f'<rect x="526" y="{ly - 9}" width="12" height="10" rx="2" fill="{C_S2}"/>')
    out.append(f'<text x="544" y="{ly}" class="legend">26-Port Half-Bank (13 VLAN hops · 51.95 Gbps L1)</text>')

    cats = ["64 B", "256 B", "512 B", "1518 B", "9000 B"]
    # Measured from r4-afi-snake-50p.json (50p) and r3-afi-snake-20261216.json (26p); 64 B from 60 s run, 256–9000 B from 10 s sweep
    gbps_50 = [76.12, 92.37, 95.84, 98.32, 99.35]
    gbps_26 = [39.58, 48.03, 49.84, 51.12, 51.66]
    # AC5X ASIC L2 forwarding decisions/sec (25 VLAN hops * 2 dirs for 50p; 13 VLAN hops * 2 dirs for 26p)
    mpps_50 = [74.33, 22.55, 11.70, 4.05, 0.69]
    mpps_26 = [38.65, 11.73, 6.08, 2.10, 0.36]

    def draw_grouped_panel(px, py, pw, ph, ptitle, unit, v1, v2, ymax, yticks, label_idxs, ref_line=None):
        out.append(f'<text x="{px}" y="{py - 12}" class="panel-title">{ptitle}</text>')
        ml, mr, mt, mb = 44, 14, 16, 44
        gx, gy = px + ml, py + mt
        gw, gh = pw - ml - mr, ph - mt - mb

        for yt in yticks:
            yy = gy + gh - (yt / ymax) * gh
            stroke = C_AXIS if yt == 0 else C_GRID
            out.append(f'<line x1="{gx}" y1="{yy:.1f}" x2="{gx + gw}" y2="{yy:.1f}" stroke="{stroke}" stroke-width="1"/>')
            out.append(f'<text x="{gx - 8}" y="{yy + 4:.1f}" text-anchor="end" class="tick">{yt}</text>')
        out.append(f'<text x="{gx - 8}" y="{gy - 6}" text-anchor="end" class="axis-label">{unit}</text>')

        if ref_line is not None:
            rval, rtxt = ref_line
            ry = gy + gh - (rval / ymax) * gh
            out.append(f'<line x1="{gx}" y1="{ry:.1f}" x2="{gx + gw}" y2="{ry:.1f}" stroke="{C_SUB}" stroke-width="1" stroke-dasharray="4 3"/>')
            out.append(f'<text x="{gx + 4}" y="{ry - 6:.1f}" text-anchor="start" class="note">{rtxt}</text>')

        n = len(cats)
        slot = gw / n
        bw = 22
        gap = 2
        for i, cat in enumerate(cats):
            cx = gx + (i + 0.5) * slot
            x1 = cx - bw - gap / 2.0
            x2 = cx + gap / 2.0
            h1 = (v1[i] / ymax) * gh
            h2 = (v2[i] / ymax) * gh
            y1 = gy + gh - h1
            y2 = gy + gh - h2
            out.append(rounded_top_rect(x1, y1, bw, h1, r=4, fill=C_S1))
            out.append(rounded_top_rect(x2, y2, bw, h2, r=4, fill=C_S2))
            out.append(f'<text x="{cx:.1f}" y="{gy + gh + 18}" text-anchor="middle" class="tick">{cat}</text>')
            if i in label_idxs:
                f1 = f"{v1[i]:.1f}" if v1[i] >= 10 else f"{v1[i]:.2f}"
                f2 = f"{v2[i]:.1f}" if v2[i] >= 10 else f"{v2[i]:.2f}"
                if abs(v1[i] - v2[i]) / ymax < 0.05:
                    out.append(f'<text x="{cx:.1f}" y="{min(y1, y2) - 6:.1f}" text-anchor="middle" class="val-label">{f1} / {f2}</text>')
                else:
                    out.append(f'<text x="{x1 + bw/2:.1f}" y="{y1 - 6:.1f}" text-anchor="middle" class="val-label">{f1}</text>')
                    out.append(f'<text x="{x2 + bw/2:.1f}" y="{y2 - 6:.1f}" text-anchor="middle" class="val-label">{f2}</text>')

        out.append(f'<text x="{gx + gw/2:.1f}" y="{gy + gh + 38}" text-anchor="middle" class="axis-label">Ethernet Frame Size (L2 incl. 4 B FCS)</text>')

    draw_grouped_panel(
        28, 120, 448, 250,
        "A. Aggregate L2 Goodput (All Active Ports Summed)", "Gbps",
        gbps_50, gbps_26, 115, [0, 25, 50, 75, 100], {0, 4},
        ref_line=(99.90, "99.90 Gbps L1 (50-port ceiling)"),
    )
    draw_grouped_panel(
        504, 120, 448, 250,
        "B. AC5X Hardware L2 Forwarding Rate (ASIC Hops/s)", "Mpps",
        mpps_50, mpps_26, 85, [0, 20, 40, 60, 80], {0, 4},
    )
    out.append(f'<text x="938" y="156" text-anchor="end" class="note">64 B 50-port steady state: 74.33 Mpps ASIC</text>')
    out.append(f'<text x="938" y="170" text-anchor="end" class="note">(148.67 Mpps port RX+TX) · Q0 max wm 384 B</text>')

    out.append(f'<text x="28" y="{H - 12}" class="note">Source: r4-afi-snake-50p.json (1.15 TB agg. L2, 5.59B VLAN hops, Q0 wm 0–512 B) &amp; r3-afi-snake-20261216.json. 64 B: 60 s run; 256–9000 B: 10 s.</text>')
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig5-50port-full-snake.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fn in (build_fig1_cabling, build_fig2_1g_framesizes, build_fig3_10g, build_fig4_soak8h, build_fig5_50port_snake):
        p = fn()
        print("WROTE", p)


if __name__ == "__main__":
    main()
