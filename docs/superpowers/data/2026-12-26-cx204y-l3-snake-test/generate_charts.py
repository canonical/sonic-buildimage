#!/usr/bin/env python3
"""Generate publication-grade SVG diagrams and charts for the CX204Y 50-port IPv4 L3 snake test report.

Follows validated light-surface dataviz palette (all-pairs CVD >= 12.6, normal >= 23.0):
  Surface:       #ffffff
  Page plane:    #f9f9f9
  Primary ink:   #191919
  Secondary ink: #666666
  Gridline:      #e7e7e7 (solid hairline)
  Axis/baseline: #c2c2c2 (solid hairline)
  Series 1:      #257de0 (blue)
  Series 2:      #f47230 (orange)
  Series 3:      #00b894 (aqua)
  Status good:   #0aac23 (text ink #006c10)
"""

import json
import os
import xml.etree.ElementTree as ET

OUT_DIR = "/home/sheldon-qi/sonic-buildimage/docs/superpowers/data/2026-12-26-cx204y-l3-snake-test"
L3_SWEEP_JSON = "/home/sheldon-qi/scratch/cx204/l3-snake-20261224/l3-afi-snake-50p.json"
L2_SWEEP_JSON = "/home/sheldon-qi/scratch/cx204/snake-test-20261215/r4-afi-snake-50p.json"
L3_SOAK_JSON = "/home/sheldon-qi/scratch/cx204/l3-snake-20261224/l3-afi-soak-50p-status.json"

FONT = 'system-ui, -apple-system, "Segoe UI", Roboto, Helvetica, Arial, sans-serif'
C_BG = "#ffffff"
C_CARD = "#f9f9f9"
C_BORDER = "#e0e0e0"
C_INK = "#191919"
C_SUB = "#666666"
C_GRID = "#e7e7e7"
C_AXIS = "#c2c2c2"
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
        f"  text {{ font-family: {FONT}; fill: {C_INK}; }}",
        "  .title { font-size: 16px; font-weight: 600; }",
        "  .subtitle { font-size: 12px; fill: #666666; }",
        "  .panel-title { font-size: 13px; font-weight: 600; }",
        "  .axis-label { font-size: 11px; fill: #666666; }",
        "  .tick { font-size: 11px; fill: #666666; font-variant-numeric: tabular-nums; }",
        "  .val-label { font-size: 11px; font-weight: 600; fill: #191919; font-variant-numeric: tabular-nums; }",
        "  .legend { font-size: 11.5px; fill: #191919; }",
        "  .note { font-size: 10.5px; fill: #666666; }",
        "  .port-num { font-size: 8.5px; font-weight: 600; font-variant-numeric: tabular-nums; }",
        "  .kpi-label { font-size: 11px; fill: #666666; }",
        "  .kpi-val { font-size: 22px; font-weight: 600; fill: #191919; }",
        "  .kpi-sub { font-size: 10px; fill: #666666; }",
        "</style>",
        f'<rect x="0" y="0" width="{w}" height="{h}" fill="{C_BG}" rx="6"/>',
    ]


def rounded_top_rect(x, y, w, h, r=4, fill=C_S1):
    if h <= 0:
        return ""
    r = min(r, w / 2.0, h)
    return (
        f'<path d="M {x:.2f} {y + h:.2f} '
        f"L {x:.2f} {y + r:.2f} "
        f"Q {x:.2f} {y:.2f} {x + r:.2f} {y:.2f} "
        f"L {x + w - r:.2f} {y:.2f} "
        f"Q {x + w:.2f} {y:.2f} {x + w:.2f} {y + r:.2f} "
        f'L {x + w:.2f} {y + h:.2f} Z" fill="{fill}"/>'
    )


def build_fig1_l3_topology():
    W, H = 1080, 678
    out = svg_header(W, H)

    out.append(
        '<text x="28" y="34" class="title">'
        "50-Port IPv4 L3 Snake Topology: 25 Isolated VRFs, 50 /31 RIFs &amp; Alternating Router MACs</text>"
    )
    out.append(
        '<text x="28" y="54" class="subtitle">'
        "Identical 24× 1G RJ45 + 2× 10G DAC cabling to L2 snake, overlaid with 25 Prestera AC5X hardware IPv4 L3 hops (TTL 64 → 39)</text>"
    )

    # Legend row
    ly = 78
    legend_items = [
        ("rect", C_S1, "#1757ac", "RIF MAC :d7 (Eth51, odd 1G, Eth50)"),
        ("rect", C_S2, "#c85218", "RIF MAC :d8 (even 1G)"),
        ("rect", C_MUTED_FILL, C_MUTED_STROKE, "Unused (Eth49, 52)"),
        ("line", C_S1, "none", "1G RJ45 loop"),
        ("dash", C_S2, "none", "ASIC VRF L3 hop"),
        ("thick", C_S3, "none", "10G DAC (CW / CCW)"),
    ]
    lx = 28
    for kind, col, stroke, label in legend_items:
        if kind == "rect":
            out.append(
                f'<rect x="{lx}" y="{ly - 9}" width="12" height="10" rx="2" '
                f'fill="{col}" stroke="{stroke}" stroke-width="1"/>'
            )
            tx = lx + 17
        elif kind == "line":
            out.append(
                f'<line x1="{lx}" y1="{ly - 4}" x2="{lx + 18}" y2="{ly - 4}" '
                f'stroke="{col}" stroke-width="2.2" stroke-linecap="round"/>'
            )
            tx = lx + 23
        elif kind == "dash":
            out.append(
                f'<line x1="{lx}" y1="{ly - 4}" x2="{lx + 18}" y2="{ly - 4}" '
                f'stroke="{col}" stroke-width="2" stroke-dasharray="4 3" stroke-linecap="round"/>'
            )
            tx = lx + 23
        else:
            out.append(
                f'<line x1="{lx}" y1="{ly - 4}" x2="{lx + 18}" y2="{ly - 4}" '
                f'stroke="{col}" stroke-width="3" stroke-linecap="round"/>'
            )
            tx = lx + 23
        out.append(f'<text x="{tx}" y="{ly}" class="legend">{label}</text>')
        lx = tx + len(label) * 6.0 + 18

    # =========================================================================
    # Card 1: Faceplate + 25-VRF Chain + Novarq 10G Injection
    # =========================================================================
    c1y, c1h = 94, 336
    out.append(
        f'<rect x="24" y="{c1y}" width="{W - 48}" height="{c1h}" rx="8" '
        f'fill="{C_CARD}" stroke="{C_BORDER}" stroke-width="1"/>'
    )
    out.append(
        f'<text x="42" y="{c1y + 24}" class="panel-title">'
        "A. Full 50-Port Front-Panel Chain (48× 1G RJ45 + 2× 10G SFP28, 25 VRFs VrfSn00–VrfSn24)</text>"
    )

    # Top-left summary box (generous width 592px, compact wording inside bounds)
    out.append(
        f'<rect x="42" y="{c1y + 36}" width="592" height="60" rx="6" '
        f'fill="{C_BG}" stroke="{C_BORDER}" stroke-width="1"/>'
    )
    out.append(
        f'<text x="54" y="{c1y + 54}" class="legend" font-weight="600">'
        "Bidirectional Hardware IPv4 Routes (0 VLAN Members in ASIC_DB)</text>"
    )
    out.append(
        f'<text x="54" y="{c1y + 71}" class="note">'
        "CW (198.19.1.0/24): sfp1 → Eth51 → [VrfSn00] → Eth1⇄2 → … → Eth48 → [VrfSn24] → Eth50 → sfp4</text>"
    )
    out.append(
        f'<text x="54" y="{c1y + 87}" class="note">'
        "CCW (198.19.0.0/24): exact reverse  ·  ASIC_DB: 26 VRs · 51 RIFs · 50 Neighs · 50 IPv4 Routes</text>"
    )

    # Top-right Novarq box positioned cleanly above SFP28 bay
    nvx, nvy, nvw, nvh = 650, c1y + 36, 386, 60
    out.append(
        f'<rect x="{nvx}" y="{nvy}" width="{nvw}" height="{nvh}" rx="6" '
        f'fill="{C_BG}" stroke="{C_BORDER}" stroke-width="1"/>'
    )
    out.append(
        f'<text x="{nvx + 12}" y="{nvy + 18}" class="legend" font-weight="600">'
        "Novarq Tactical 1000 v3 (LAN9696 AFI Generator)</text>"
    )
    out.append(
        f'<text x="{nvx + 12}" y="{nvy + 34}" class="note">'
        "Standalone 10G · 999 Mbps/dir L1 · HW MAC RX sink (0 UC CPU)</text>"
    )
    # sfp1 & sfp4 pills inside Novarq box
    s1x, s1y = nvx + 224, nvy + 41
    s4x, s4y = nvx + 306, nvy + 41
    out.append(f'<rect x="{s1x}" y="{s1y}" width="68" height="15" rx="3" fill="{C_S3}"/>')
    out.append(
        f'<text x="{s1x + 34}" y="{s1y + 11}" text-anchor="middle" '
        f'class="port-num" style="fill:#ffffff">sfp1 (CW)</text>'
    )
    out.append(f'<rect x="{s4x}" y="{s4y}" width="68" height="15" rx="3" fill="{C_S3}"/>')
    out.append(
        f'<text x="{s4x + 34}" y="{s4y + 11}" text-anchor="middle" '
        f'class="port-num" style="fill:#ffffff">sfp4 (CCW)</text>'
    )

    # CX204Y Chassis Outline (ample vertical air below Novarq for DAC routing + labels)
    chx, chy, chw, chh = 42, c1y + 148, 994, 152
    out.append(
        f'<rect x="{chx}" y="{chy}" width="{chw}" height="{chh}" rx="6" '
        f'fill="{C_BG}" stroke="{C_AXIS}" stroke-width="1.2"/>'
    )
    out.append(
        f'<text x="{chx + 12}" y="{chy + 17}" class="note" font-weight="600">'
        "Asterfusion CX204Y-48GT-M-S (Prestera AC5X · SONiC Ubuntu 26.04 Rock · MTU 9216)</text>"
    )

    # 24 copper columns (48 ports: top row odd 1..47, bottom row even 2..48)
    x0 = chx + 14
    pitch = 33.8
    pw, ph = 24, 19
    y_top = chy + 44
    y_bot = chy + 98

    # Internal ASIC dashed hops between adjacent columns: even 2k -> odd 2k+1 (VrfSn01 .. VrfSn23)
    for k in range(23):
        cx_even = x0 + k * pitch + pw / 2.0
        cx_odd = x0 + (k + 1) * pitch + pw / 2.0
        out.append(
            f'<path d="M {cx_even + 6:.1f} {y_bot:.1f} '
            f'C {cx_even + 14:.1f} {y_bot - 14:.1f}, {cx_odd - 14:.1f} {y_top + ph + 14:.1f}, {cx_odd - 6:.1f} {y_top + ph:.1f}" '
            f'fill="none" stroke="{C_S2}" stroke-width="1.6" stroke-dasharray="3 2.5"/>'
        )

    # External 1G RJ45 patch loops (odd -> even within same column)
    for k in range(24):
        cx = x0 + k * pitch + pw / 2.0
        out.append(
            f'<line x1="{cx - 4:.1f}" y1="{y_top + ph:.1f}" x2="{cx - 4:.1f}" y2="{y_bot:.1f}" '
            f'stroke="{C_S1}" stroke-width="2" stroke-linecap="round"/>'
        )

    # Draw copper port rectangles
    for k in range(24):
        p_odd = 2 * k + 1
        p_even = 2 * k + 2
        px = x0 + k * pitch
        out.append(
            f'<rect x="{px:.1f}" y="{y_top}" width="{pw}" height="{ph}" rx="3" fill="{C_S1}"/>'
        )
        out.append(
            f'<text x="{px + pw / 2:.1f}" y="{y_top + 13}" text-anchor="middle" '
            f'class="port-num" style="fill:#ffffff">{p_odd}</text>'
        )
        out.append(
            f'<rect x="{px:.1f}" y="{y_bot}" width="{pw}" height="{ph}" rx="3" fill="{C_S2}"/>'
        )
        out.append(
            f'<text x="{px + pw / 2:.1f}" y="{y_bot + 13}" text-anchor="middle" '
            f'class="port-num" style="fill:#ffffff">{p_even}</text>'
        )

    # SFP28 bay on right side of chassis (Eth49..52)
    sfp_x0 = chx + 846
    sfp_w, sfp_h = 46, 22
    sfp_coords = {
        49: (sfp_x0, chy + 42, False),
        51: (sfp_x0 + 58, chy + 42, True),
        50: (sfp_x0, chy + 96, True),
        52: (sfp_x0 + 58, chy + 96, False),
    }
    # Separator line between 1G RJ45 and SFP28 bay
    out.append(
        f'<line x1="{sfp_x0 - 14}" y1="{chy + 24}" x2="{sfp_x0 - 14}" y2="{chy + chh - 14}" '
        f'stroke="{C_GRID}" stroke-width="1"/>'
    )
    # Place SFP28 header at chy + 17 so it sits well above VrfSn00 dashed bus (chy + 30)
    out.append(
        f'<text x="{sfp_x0 + 23}" y="{chy + 17}" text-anchor="middle" class="note" font-weight="600">SFP28 (10G)</text>'
    )

    # VrfSn00 internal dashed bus: Eth51 -> Eth1 (along y = chy + 30)
    p1_cx = x0 + pw / 2.0
    p51_cx = sfp_coords[51][0] + sfp_w / 2.0
    p51_y = sfp_coords[51][1]
    out.append(
        f'<path d="M {p51_cx - 10:.1f} {p51_y:.1f} L {p51_cx - 10:.1f} {chy + 30:.1f} '
        f'L {p1_cx:.1f} {chy + 30:.1f} L {p1_cx:.1f} {y_top:.1f}" '
        f'fill="none" stroke="{C_S2}" stroke-width="1.8" stroke-dasharray="4 3"/>'
    )
    out.append(
        f'<rect x="436" y="{chy + 22}" width="126" height="15" rx="3" fill="{C_BG}"/>'
    )
    out.append(
        f'<text x="499" y="{chy + 33}" text-anchor="middle" class="note">'
        "VrfSn00: Eth51 ↔ Eth1</text>"
    )

    # VrfSn24 internal dashed bus: Eth48 -> Eth50 (along y = chy + 130)
    p48_cx = x0 + 23 * pitch + pw / 2.0
    p50_cx = sfp_coords[50][0] + sfp_w / 2.0
    p50_y = sfp_coords[50][1]
    out.append(
        f'<path d="M {p48_cx:.1f} {y_bot + ph:.1f} L {p48_cx:.1f} {chy + 130:.1f} '
        f'L {p50_cx:.1f} {chy + 130:.1f} L {p50_cx:.1f} {p50_y + sfp_h:.1f}" '
        f'fill="none" stroke="{C_S2}" stroke-width="1.8" stroke-dasharray="4 3"/>'
    )
    out.append(
        f'<text x="{(p48_cx + p50_cx) / 2:.1f}" y="{chy + 144}" text-anchor="middle" class="note">'
        "VrfSn24</text>"
    )

    # Draw SFP28 ports
    for pnum, (sx, sy, active) in sfp_coords.items():
        if active:
            out.append(
                f'<rect x="{sx}" y="{sy}" width="{sfp_w}" height="{sfp_h}" rx="3" fill="{C_S1}"/>'
            )
            out.append(
                f'<text x="{sx + sfp_w / 2}" y="{sy + 14}" text-anchor="middle" '
                f'class="port-num" style="fill:#ffffff">Eth{pnum}</text>'
            )
        else:
            out.append(
                f'<rect x="{sx}" y="{sy}" width="{sfp_w}" height="{sfp_h}" rx="3" '
                f'fill="{C_MUTED_FILL}" stroke="{C_MUTED_STROKE}" stroke-width="1"/>'
            )
            out.append(
                f'<text x="{sx + sfp_w / 2}" y="{sy + 14}" text-anchor="middle" '
                f'class="port-num" style="fill:{C_MUTED_TXT}">Eth{pnum}</text>'
            )

    # 10G DAC connections from Novarq sfp1 -> Eth51 and sfp4 -> Eth50 (clean, zero collisions)
    s1_cx = s1x + 34
    s4_cx = s4x + 34
    y_dac1 = chy - 28
    y_dac4 = chy - 11
    rail_x = chx + chw - 16
    out.append(
        f'<path d="M {s1_cx:.1f} {s1y + 15:.1f} L {s1_cx:.1f} {y_dac1:.1f} '
        f'L {p51_cx + 8:.1f} {y_dac1:.1f} L {p51_cx + 8:.1f} {p51_y:.1f}" '
        f'fill="none" stroke="{C_S3}" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    out.append(
        f'<text x="{s1_cx - 10:.1f}" y="{y_dac1 + 4:.1f}" text-anchor="end" class="note">'
        "10G DAC: sfp1 ↔ Eth51</text>"
    )
    out.append(
        f'<path d="M {s4_cx:.1f} {s4y + 15:.1f} L {s4_cx:.1f} {y_dac4:.1f} '
        f'L {rail_x:.1f} {y_dac4:.1f} L {rail_x:.1f} {chy + 80:.1f} '
        f'L {p50_cx:.1f} {chy + 80:.1f} L {p50_cx:.1f} {p50_y:.1f}" '
        f'fill="none" stroke="{C_S3}" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    out.append(
        f'<text x="{s1_cx - 10:.1f}" y="{y_dac4 + 4:.1f}" text-anchor="end" class="note">'
        "10G DAC: sfp4 ↔ Eth50</text>"
    )

    # 88E1780 clock-cascade PHY group brackets below chassis (concise, zero overlap)
    by = chy + chh + 6
    for c_start, c_end, lbl in (
        (4, 7, "88E1780 cascade (Eth9–16)"),
        (20, 23, "88E1780 cascade (Eth41–48)"),
    ):
        bx1 = x0 + c_start * pitch
        bx2 = x0 + c_end * pitch + pw
        out.append(
            f'<path d="M {bx1:.1f} {by} L {bx1:.1f} {by + 5} L {bx2:.1f} {by + 5} L {bx2:.1f} {by}" '
            f'fill="none" stroke="{C_AXIS}" stroke-width="1.2"/>'
        )
        out.append(
            f'<text x="{(bx1 + bx2) / 2:.1f}" y="{by + 18}" text-anchor="middle" class="note">{lbl}</text>'
        )
    out.append(
        f'<text x="{x0 + 13.7 * pitch:.1f}" y="{by + 18}" text-anchor="middle" class="note">'
        "VrfSn01–23: even (:d8) ↔ next odd (:d7)</text>"
    )

    # =========================================================================
    # Card 2: Per-Hop IPv4 Packet Walk & Alternating Router MAC Mechanism
    # =========================================================================
    c2y, c2h = 446, 204
    out.append(
        f'<rect x="24" y="{c2y}" width="{W - 48}" height="{c2h}" rx="8" '
        f'fill="{C_CARD}" stroke="{C_BORDER}" stroke-width="1"/>'
    )
    out.append(
        f'<text x="42" y="{c2y + 24}" class="panel-title">'
        "B. Per-Hop IPv4 Routing Walk &amp; Alternating RIF MAC Mechanism (CW Direction; CCW Is Exact Mirror)</text>"
    )

    # 5 stage boxes across x=42..1038
    sy = c2y + 44
    sh = 82
    boxes = [
        (42, 134, C_S3, "Novarq sfp1", "TX CW · 999 Mbps", "198.19.0.1 → 1.1", "SMAC 02:aa:…:01"),
        (256, 152, C_S1, "VrfSn00 (Hop 1)", "Eth51 :d7 → Eth1 :d7", "LPM 198.19.1.0/24", "NH 198.18.0.2 → :d8"),
        (492, 152, C_S2, "VrfSn01 (Hop 2)", "Eth2 :d8 → Eth3 :d7", "SMAC :d7 ≠ DMAC :d8", "NH 198.18.0.4 → :d8"),
        (726, 148, C_S1, "VrfSn24 (Hop 25)", "Eth48 :d8 → Eth50 :d7", "After VrfSn02–23", "NH 198.18.0.51 → 02:bb"),
        (950, 88, C_S3, "Novarq sfp4", "HW MAC RX", "0 UC CPU", "TTL 39 ✓"),
    ]
    for bx, bw, accent, l1, l2, l3, l4 in boxes:
        out.append(
            f'<rect x="{bx}" y="{sy}" width="{bw}" height="{sh}" rx="6" '
            f'fill="{C_BG}" stroke="{C_BORDER}" stroke-width="1"/>'
        )
        out.append(f'<rect x="{bx}" y="{sy}" width="{bw}" height="5" rx="2" fill="{accent}"/>')
        cx = bx + bw / 2.0
        out.append(f'<text x="{cx:.1f}" y="{sy + 23}" text-anchor="middle" class="legend" font-weight="600">{l1}</text>')
        out.append(f'<text x="{cx:.1f}" y="{sy + 40}" text-anchor="middle" class="note">{l2}</text>')
        out.append(f'<text x="{cx:.1f}" y="{sy + 55}" text-anchor="middle" class="note">{l3}</text>')
        out.append(f'<text x="{cx:.1f}" y="{sy + 70}" text-anchor="middle" class="note">{l4}</text>')

    # Arrows between stage boxes
    arrows = [
        (176, 256, C_S3, "10G DAC", "DMAC :d7", "TTL 64"),
        (408, 492, C_S1, "1G RJ45", ":d7 → :d8", "TTL 63"),
        (644, 726, C_S2, "×23 VRFs", ":d7 ↔ :d8", "TTL 62→40"),
        (874, 950, C_S3, "10G DAC", ":d7 → 02:bb", "TTL 39"),
    ]
    ay = sy + sh / 2.0
    for x1, x2, col, top1, top2, bot1 in arrows:
        mid = (x1 + x2) / 2.0
        out.append(
            f'<line x1="{x1 + 4}" y1="{ay:.1f}" x2="{x2 - 8}" y2="{ay:.1f}" '
            f'stroke="{col}" stroke-width="2" stroke-linecap="round"/>'
        )
        out.append(
            f'<polygon points="{x2 - 2},{ay:.1f} {x2 - 10},{ay - 4.5:.1f} {x2 - 10},{ay + 4.5:.1f}" fill="{col}"/>'
        )
        out.append(f'<text x="{mid:.1f}" y="{ay - 19:.1f}" text-anchor="middle" class="note" font-weight="600">{top1}</text>')
        out.append(f'<text x="{mid:.1f}" y="{ay - 7:.1f}" text-anchor="middle" class="note">{top2}</text>')
        out.append(f'<text x="{mid:.1f}" y="{ay + 16:.1f}" text-anchor="middle" class="note">{bot1}</text>')

    # Explanation strip at bottom of Card 2 (properly closed <text> tags)
    out.append(
        f'<rect x="42" y="{c2y + 142}" width="996" height="46" rx="5" '
        f'fill="{C_BG}" stroke="{C_BORDER}" stroke-width="1"/>'
    )
    out.append(
        f'<text x="54" y="{c2y + 160}" class="note">'
        "Why alternating :d7 / :d8 RIF MACs are required on Prestera AC5X: if adjacent routed hops share the base switch MAC (:d7), egress L3 rewrite produces SMAC == DMAC == :d7 and the</text>"
    )
    out.append(
        f'<text x="54" y="{c2y + 177}" class="note">'
        "next hop drops on Eth2. Assigning :d8 to even copper RIFs keeps SMAC ≠ DMAC on every RJ45 loop — confirmed by capture (TTL 64 → 39, valid IPv4/UDP checksums).</text>"
    )

    out.append(
        f'<text x="28" y="{H - 10}" class="note">'
        "Runtime overlay (setup.py apply 25): /etc/sonic/config_db.json retains saved L2 VLAN config untouched; rollback via setup.py restore. Base MAC: 60:eb:5a:01:92:d7, alt MAC: 60:eb:5a:01:92:d8.</text>"
    )
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig1-l3-vrf-topology.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def build_fig2_l3_vs_l2_framesizes():
    l3 = json.load(open(L3_SWEEP_JSON))["trials"]
    l2 = json.load(open(L2_SWEEP_JSON))["trials"]
    by_lbl_3 = {t["label"]: t for t in l3}
    by_lbl_2 = {t["label"]: t for t in l2}

    keys = ["64B_60s", "256B_10s", "512B_10s", "1518B_10s", "9000B_10s"]
    cats = ["64 B", "256 B", "512 B", "1518 B", "9000 B"]

    def extract(by_lbl, is_l3):
        gbps, mpps, wm = [], [], []
        for k in keys:
            t = by_lbl[k]
            nv, cx = t["novarq"], t["cx204y"]
            gbps.append((cx["agg_l2_bytes"] * 8.0 / nv["elapsed_s"]) / 1e9)
            if is_l3:
                mpps.append(cx["l3_mpps"])
            else:
                seq = nv["sfp1_flow"]["seq_actual"]
                mpps.append((seq * 50.0) / nv["elapsed_s"] / 1e6)
            wm.append(cx["max_q0_wm_bytes"])
        return gbps, mpps, wm

    gbps_3, mpps_3, wm_3 = extract(by_lbl_3, True)
    gbps_2, mpps_2, wm_2 = extract(by_lbl_2, False)

    W, H = 1040, 444
    out = svg_header(W, H)

    out.append(
        '<text x="28" y="34" class="title">'
        "50-Port IPv4 L3 vs. L2 Hardware Line-Rate Parity Across Frame Sizes (999 Mbps/Dir AFI)</text>"
    )
    out.append(
        '<text x="28" y="54" class="subtitle">'
        "All 48× 1G + 2× 10G active together (99.90 Gbps L1) — 25-hop IPv4 routing matches L2 throughput identically with ≤ 384 B Q0 buffer occupancy</text>"
    )

    # Legend (2 categorical series, validated slots 1 & 2)
    ly = 80
    out.append(f'<rect x="28" y="{ly - 9}" width="12" height="10" rx="2" fill="{C_S1}"/>')
    out.append(
        f'<text x="46" y="{ly}" class="legend">'
        "50-Port IPv4 L3 (25 VRFs · 25 L3 hops · 0 loss · 0/50 mismatches)</text>"
    )
    out.append(f'<rect x="524" y="{ly - 9}" width="12" height="10" rx="2" fill="{C_S2}"/>')
    out.append(
        f'<text x="542" y="{ly}" class="legend">'
        "50-Port L2 Baseline (25 VLANs · 25 L2 hops · 0 loss · 0/50 mismatches)</text>"
    )

    def draw_grouped_panel(px, py, pw, ph, ptitle, unit, v1, v2, ymax, yticks, label_mode, ref_line=None, extra_notes=None):
        out.append(f'<text x="{px}" y="{py - 12}" class="panel-title">{ptitle}</text>')
        ml, mr, mt, mb = 44, 10, 22, 44
        gx, gy = px + ml, py + mt
        gw, gh = pw - ml - mr, ph - mt - mb

        # Solid hairline gridlines & baseline
        for yt in yticks:
            yy = gy + gh - (yt / ymax) * gh
            stroke = C_AXIS if yt == 0 else C_GRID
            out.append(f'<line x1="{gx}" y1="{yy:.1f}" x2="{gx + gw}" y2="{yy:.1f}" stroke="{stroke}" stroke-width="1"/>')
            out.append(f'<text x="{gx - 8}" y="{yy + 4:.1f}" text-anchor="end" class="tick">{yt}</text>')
        out.append(f'<text x="{gx - 8}" y="{gy - 10}" text-anchor="end" class="axis-label">{unit}</text>')

        if ref_line is not None:
            rval, rtxt = ref_line
            ry = gy + gh - (rval / ymax) * gh
            out.append(
                f'<line x1="{gx}" y1="{ry:.1f}" x2="{gx + gw}" y2="{ry:.1f}" '
                f'stroke="{C_SUB}" stroke-width="1.5" stroke-dasharray="6 4"/>'
            )
            out.append(f'<text x="{gx + 4}" y="{ry - 6:.1f}" text-anchor="start" class="note">{rtxt}</text>')

        n = len(cats)
        slot = gw / n
        bw = 15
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

            if label_mode == "endpoints_equal" and i in (0, 4):
                lbl = f"{v1[i]:.1f}" if v1[i] >= 10 else f"{v1[i]:.2f}"
                out.append(
                    f'<text x="{cx:.1f}" y="{min(y1, y2) - 6:.1f}" text-anchor="middle" class="val-label">{lbl}</text>'
                )
            elif label_mode == "wm":
                if i == 1:
                    out.append(f'<text x="{cx:.1f}" y="{gy + gh - 6:.1f}" text-anchor="middle" class="note">0 / 0</text>')
                elif i == 0:
                    out.append(f'<text x="{cx:.1f}" y="{min(y1, y2) - 6:.1f}" text-anchor="middle" class="val-label">384</text>')
                elif i == 4:
                    out.append(f'<text x="{x1 + bw / 2:.1f}" y="{y1 - 6:.1f}" text-anchor="middle" class="val-label">384</text>')
                    out.append(f'<text x="{x2 + bw / 2:.1f}" y="{y2 - 6:.1f}" text-anchor="middle" class="val-label">512</text>')

        if extra_notes:
            for nx, ny, anchor, txt in extra_notes:
                out.append(f'<text x="{nx}" y="{ny}" text-anchor="{anchor}" class="note">{txt}</text>')

        out.append(
            f'<text x="{gx + gw / 2:.1f}" y="{gy + gh + 38}" text-anchor="middle" class="axis-label">Frame Size (L2 incl. FCS)</text>'
        )

    draw_grouped_panel(
        28, 122, 316, 266,
        "A. Aggregate L2 Goodput", "Gbps",
        gbps_3, gbps_2, 118, [0, 25, 50, 75, 100], "endpoints_equal",
        ref_line=(99.90, "99.90 Gbps L1 (50-port ceiling)"),
    )
    draw_grouped_panel(
        366, 122, 316, 266,
        "B. AC5X Hardware Forwarding Rate", "Mpps",
        mpps_3, mpps_2, 88, [0, 20, 40, 60, 80], "endpoints_equal",
        extra_notes=[
            (670, 194, "end", "64 B (60 s): L3 74.34 vs L2 74.33 Mpps"),
            (670, 209, "end", "148.7 Mpps RX+TX · zero L3 penalty"),
        ],
    )
    draw_grouped_panel(
        704, 122, 316, 266,
        "C. Peak Q0 Shared Buffer Watermark", "Bytes",
        wm_3, wm_2, 768, [0, 128, 256, 384, 512, 640], "wm",
        extra_notes=[
            (1008, 160, "end", "L3 max: 384 B (3 cells) vs L2: 512 B (4 cells)"),
            (1008, 175, "end", "0 Q0 drops (&lt; 0.1% of 559 KB threshold)"),
        ],
    )

    out.append(
        f'<text x="28" y="{H - 12}" class="note">'
        "Source: l3-afi-snake-50p.json (1.150 TB agg. L2, 5.594B L3 hops) &amp; r4-afi-snake-50p.json. "
        "64 B: 60 s run (64 B 10 s watermark: 0 B for both L3 and L2); 256–9000 B: 10 s sweep.</text>"
    )
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig2-l3-vs-l2-framesizes.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def build_fig3_l3_soak_26h():
    d = json.load(open(L3_SOAK_JSON))
    cps = d["checkpoints"]
    fin = d["final"]

    W, H = 980, 776
    out = svg_header(W, H)

    out.append(
        '<text x="28" y="34" class="title">'
        "26.6-Hour Continuous 50-Port 64 B IPv4 L3 Soak Telemetry (320 Checkpoints)</text>"
    )
    out.append(
        '<text x="28" y="54" class="subtitle">'
        "284.84B frames · 7.121T ASIC L3 hops · 911.50 TB agg. L2 · 0 loss · 0 errors · 0 Q0 drops · 0/50 mismatches · VERDICT: PASS</text>"
    )

    # Top 4 KPI Stat Tiles (proportional figures on large values; no tabular-nums)
    tiles = [
        ("Continuous duration", "26h 36m", "95,774 s · 320 checkpoints · user stop", C_S1),
        ("Verified ASIC L3 hops", "7.12T", "284.84B frames injected · 0 loss", C_S1),
        ("Aggregate 50-port L2", "911.5 TB", "74.35 Mpps L3 · 148.7 Mpps port RX+TX", C_S1),
        ("Peak Q0 buffer / verdict", "384 B · PASS", "0 Q0 drops · 0/50 port mismatches", C_GOOD),
    ]
    tw = 220
    tgap = 14
    ty = 68
    th = 64
    for i, (lbl, val, sub, acc) in enumerate(tiles):
        tx0 = 28 + i * (tw + tgap)
        out.append(
            f'<rect x="{tx0}" y="{ty}" width="{tw}" height="{th}" rx="6" '
            f'fill="{C_CARD}" stroke="{C_BORDER}" stroke-width="1"/>'
        )
        out.append(f'<rect x="{tx0}" y="{ty + 10}" width="3.5" height="{th - 20}" rx="1.5" fill="{acc}"/>')
        out.append(f'<text x="{tx0 + 13}" y="{ty + 19}" class="kpi-label">{lbl}</text>')
        val_style = f' style="fill:{C_GOOD_TXT}"' if acc == C_GOOD else ""
        out.append(f'<text x="{tx0 + 13}" y="{ty + 43}" class="kpi-val"{val_style}>{val}</text>')
        out.append(f'<text x="{tx0 + 13}" y="{ty + 57}" class="kpi-sub">{sub}</text>')

    # Legend for Panels B & C (2 categorical series)
    ly = 156
    out.append(f'<line x1="28" y1="{ly - 4}" x2="46" y2="{ly - 4}" stroke="{C_S1}" stroke-width="2.5" stroke-linecap="round"/>')
    out.append(f'<text x="52" y="{ly}" class="legend">CX204Y-48GT-M-S (AC5X / Host)</text>')
    out.append(f'<line x1="288" y1="{ly - 4}" x2="306" y2="{ly - 4}" stroke="{C_S2}" stroke-width="2.5" stroke-linecap="round"/>')
    out.append(f'<text x="312" y="{ly}" class="legend">Novarq Tactical 1000 v3 (LAN9696 / Host)</text>')

    gx, gw = 82, 766
    max_h = 27.0
    xticks = [0, 4, 8, 12, 16, 20, 24]

    def tx(h):
        return gx + (h / max_h) * gw

    def draw_ts_panel(py, ph, ptitle, ymin, ymax, yticks, series_list, show_xlabels=False, ref_line=None):
        # Unit embedded in panel title so zero collision with y-axis ticks
        out.append(f'<text x="28" y="{py - 14}" class="panel-title">{ptitle}</text>')
        gy, gh = py, ph

        def ty_map(v):
            return gy + gh - ((v - ymin) / (ymax - ymin)) * gh

        # Solid hairline horizontal gridlines
        for yt in yticks:
            yy = ty_map(yt)
            stroke = C_AXIS if yt == ymin else C_GRID
            out.append(f'<line x1="{gx}" y1="{yy:.1f}" x2="{gx + gw}" y2="{yy:.1f}" stroke="{stroke}" stroke-width="1"/>')
            lbl = f"{yt:,}" if yt >= 1000 else str(yt)
            out.append(f'<text x="{gx - 8}" y="{yy + 4:.1f}" text-anchor="end" class="tick">{lbl}</text>')

        if ref_line is not None:
            rval, rtxt = ref_line
            ry = ty_map(rval)
            out.append(
                f'<line x1="{gx}" y1="{ry:.1f}" x2="{gx + gw}" y2="{ry:.1f}" '
                f'stroke="{C_SUB}" stroke-width="1.5" stroke-dasharray="6 4"/>'
            )
            out.append(f'<text x="{gx + gw - 4}" y="{ry + 13:.1f}" text-anchor="end" class="note">{rtxt}</text>')

        for s in series_list:
            pts = s["pts"]
            col = s["color"]
            path_d = " ".join(
                f"{'M' if i == 0 else 'L'} {tx(h):.1f} {ty_map(v):.1f}"
                for i, (h, v) in enumerate(pts)
            )
            if s.get("wash"):
                wash_d = path_d + f" L {tx(pts[-1][0]):.1f} {gy + gh:.1f} L {tx(pts[0][0]):.1f} {gy + gh:.1f} Z"
                out.append(f'<path d="{wash_d}" fill="{col}" fill-opacity="0.09"/>')
            out.append(
                f'<path d="{path_d}" fill="none" stroke="{col}" stroke-width="2" '
                f'stroke-linejoin="round" stroke-linecap="round"/>'
            )
            ex, ey = tx(pts[-1][0]), ty_map(pts[-1][1])
            out.append(
                f'<circle cx="{ex:.1f}" cy="{ey:.1f}" r="4.5" fill="{col}" stroke="{C_BG}" stroke-width="2"/>'
            )
            label_y = ey + s.get("label_dy", 4)
            if s.get("leader"):
                out.append(
                    f'<line x1="{ex + 7:.1f}" y1="{ey:.1f}" x2="{ex + 18:.1f}" y2="{label_y - 3:.1f}" '
                    f'stroke="{C_AXIS}" stroke-width="1"/>'
                )
                lx_txt = ex + 22
            else:
                lx_txt = ex + 10
            out.append(f'<text x="{lx_txt:.1f}" y="{label_y:.1f}" class="val-label">{s["end_label"]}</text>')

        if show_xlabels:
            for xt in xticks:
                xx = tx(xt)
                out.append(f'<text x="{xx:.1f}" y="{gy + gh + 18}" text-anchor="middle" class="tick">{xt}h</text>')
            xend = tx(fin["elapsed_h"])
            out.append(f'<line x1="{xend:.1f}" y1="{gy + gh}" x2="{xend:.1f}" y2="{gy + gh + 4}" stroke="{C_AXIS}" stroke-width="1"/>')
            out.append(f'<text x="{xend:.1f}" y="{gy + gh + 18}" text-anchor="middle" class="tick">26.6h</text>')
            out.append(
                f'<text x="{gx + gw / 2:.1f}" y="{gy + gh + 38}" text-anchor="middle" class="axis-label">Elapsed Soak Time (Hours)</text>'
            )

    # Panel A: Steady-state L1 rate across 319 five-minute checkpoints
    rate_pts = [(c["elapsed_s"] / 3600.0, c["cw_mbps"]) for c in cps[1:]]
    draw_ts_panel(
        198, 126,
        "A. Bidirectional L1 Rate (Mbps/dir · CW &amp; CCW Identical, 319 Five-Minute Intervals)",
        990, 1005, [990, 995, 1000, 1005],
        [{"pts": rate_pts, "color": C_S1, "wash": True, "end_label": "999.31 Mbps"}],
        show_xlabels=False,
        ref_line=(999.0, "999.0 Mbps target"),
    )
    out.append(
        f'<text x="{gx + 10}" y="286" class="note">'
        "Steady-state range: CW 999.22–999.42 · CCW 999.21–999.42 Mbps (avg 999.31 Mbps/dir, 74.35 Mpps L3, zero drift)</text>"
    )

    # Panel B: Thermals across all 320 checkpoints
    ac5x_pts = [(c["elapsed_s"] / 3600.0, c["ac5x_c"]) for c in cps]
    nv_pts = [(c["elapsed_s"] / 3600.0, c["nv_c"]) for c in cps]
    draw_ts_panel(
        372, 146,
        "B. Switch &amp; Generator Thermals (°C · Continuous 74.35 Mpps 64 B IPv4 L3 Load)",
        20, 70, [20, 30, 40, 50, 60, 70],
        [
            {"pts": nv_pts, "color": C_S2, "end_label": "55.5°C"},
            {"pts": ac5x_pts, "color": C_S1, "end_label": "38.5°C"},
        ],
        show_xlabels=False,
    )
    out.append(
        f'<text x="{gx + 10}" y="390" class="note">'
        "Novarq LAN9696: 55.0–59.9°C (live peak 60.1°C, mean 56.2°C)  ·  CX204Y AC5X: 38.0–40.5°C (mean 39.3°C, fans 3480–3780 RPM)</text>"
    )

    # Panel C: Available Host Memory across all 320 checkpoints
    cx_mem_pts = [(c["elapsed_s"] / 3600.0, c["cx_mem_avail_mb"]) for c in cps]
    nv_mem_pts = [(c["elapsed_s"] / 3600.0, c["nv_mem_avail_mb"]) for c in cps]
    draw_ts_panel(
        566, 134,
        "C. Available Host Memory (MB · Zero Memory Leak Over 26.6 Hours)",
        1400, 2000, [1400, 1600, 1800, 2000],
        [
            {"pts": nv_mem_pts, "color": C_S2, "end_label": "1,822 MB", "label_dy": -6, "leader": True},
            {"pts": cx_mem_pts, "color": C_S1, "end_label": "1,766 MB", "label_dy": 14, "leader": True},
        ],
        show_xlabels=True,
    )
    out.append(
        f'<text x="{gx + 10}" y="680" class="note">'
        "CX204Y periodic band: 1,622–1,918 MB (mean 1,818 MB, post-drain 1,707 MB)  ·  Novarq: 1,822–1,832 MB (mean 1,824 MB)</text>"
    )

    out.append(
        f'<text x="28" y="{H - 12}" class="note">'
        "Source: l3-afi-soak-50p-status.json (2026-12-25 01:24Z → 2026-12-26 04:01Z) · "
        "Novarq UC CPU = 0 (5,852 LLDP MC) · FDMA IRQs = 150,501 (~1.57/s) · CX204Y dmesg = 0.</text>"
    )
    out.append("</svg>")
    path = os.path.join(OUT_DIR, "fig3-l3-soak-26h-telemetry.svg")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    return path


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for fn in (build_fig1_l3_topology, build_fig2_l3_vs_l2_framesizes, build_fig3_l3_soak_26h):
        p = fn()
        ET.parse(p)  # Strictly verify well-formed XML
        print("WROTE & XML-OK:", p)


if __name__ == "__main__":
    main()
