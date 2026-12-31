# How the CX204Y moved from the vendor SAI to Marvell's official SAI

Reaching the SONiC login prompt leaves the switch ASIC and front-panel ports to bring up. The Marvell SAI shipped in factory AsterNOS includes initialization for this board. Resolute uses Marvell's official `mrvllibsai` and supplies board data in the ASK XML for each HwSKU. On the 48GT, the hardest issue surfaced after `syncd` was already running: copper ports 9–16 and 41–48 never came up. [48GT SAI commit](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f)

## Why we use neither factory SAI version

| Factory version | Constraints on Resolute |
| --- | --- |
| **AsterNOS V5.2R018P02, `mrvllibsai` 1.6.3** | This is the version shipped on the 48GT we tested. Its `libsai.so` directly depends on Python 2.7 and references Python 2-specific symbols. It also predates the SAI ABI compatibility range starting at 1.12. Porting it would require maintaining a legacy runtime and independently validating compatibility with the current `syncd`. We found no evidence of the per-device licensing mechanism used by 6.1. |
| **AsterNOS V6.1R006P002, `mrvllibsai` 1.16.1-2** | The newer vendor headers change some standard enum values, including the VLAN priority-tagged mode. The `1.16.1` version alone gives no assurance of compatibility with a `syncd` built against the official SAI headers. The binary directly depends on Python 3.11, and initialization checks a vendor license tied to the device serial number. The 48GT A/B comparison used the unit's factory license and temporary compatibility changes to verify port behavior. Shipping the same image to other units would require per-device license provisioning and continued maintenance of the runtime and interface differences. |

Both vendor builds provide useful board references, especially for how the factory software configures the PHY clock. Resolute builds with Marvell's published `mrvllibsai 1.17.1-13` and supplies board settings through the HwSKU. The board variants share the official library and ship the signed ASK XML with the image, avoiding the AsterNOS 6.1 per-device license provisioning step. [Resolute SAI package selection](https://github.com/canonical/sonic-buildimage/blob/15c16b6d82/platform/marvell-prestera/sai.mk) · [AsterNOS 6.1 SAI headers](https://github.com/asterfusion/asternos_sai/tree/release/V6.1R006)

## How the official SAI learns the board wiring

SONiC's `syncd` calls SAI to create the switch object. The official library's `hwId=AC5XRD` path does not select a built-in board table for the CX204Y. Following the upstream AC5X reference board layout, `switchProfile` in `sai.profile` points to the entry XML in the CX204Y HwSKU, which in turn references three other files. This puts board-specific data in the platform configuration and lets the 48GT and 24GT use the same official library. [Upstream reference and 48GT integration](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f)

| File | Contents |
| --- | --- |
| SAI XML | Logical port set and SAI policy. References the other three XML files |
| Board XML | Board wiring, PHY addresses and MDIO buses, LED and PHY register initialization |
| PP XML | Packet processor initialization, including the 156.25 MHz SerDes reference clock |
| L1 XML | Physical-layer port modes and 25G SerDes transmit settings |

The official library verifies the `.md5` file alongside each XML. These are keyed signing artifacts that `md5sum` cannot produce. The repository carries the XML files and their signatures. Regeneration requires tools outside the repository. SONiC uses `port_config.ini` to generate its default port configuration, so it must match the XML's ports and lanes and pass SONiC's YANG validation. We removed the vendor-specific `media_type` column and use the platform API to report RJ45 and transceiver cage types. [XML and port configuration design](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

## Why only two groups of copper ports stayed down

The other 32 copper ports worked with the official library, and the affected ports linked on the same hardware under factory AsterNOS. Comparing the PHY and ASIC state identified the 88E1780 clock cascade. PHYs on the first MDIO bus supply a clock to PHYs on the second. The vendor library enables that clock output during board initialization. The official library leaves it unset, so the affected PHY groups cannot establish their serial link to the AC5X. [Root cause and hardware comparisons](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

The ASK schema has no dedicated clock cascade field. Board XML uses the existing `phy-led-regs-list` register initialization mechanism to enable the clock output. SAI applies the write inside `create_switch`, after the PHY reset and before runtime port polling starts. [48GT SAI commit](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f)

## Why the fix belongs in Board XML

- **Patch the official library's initialization with `LD_PRELOAD`.** A shim confirmed that configuring the clock brought the ports back. It depended on internal symbols or offsets and would need maintenance across SAI binary versions.
- **Write the PHY registers after boot.** Runtime writes helped verify the diagnosis. The next `create_switch` resets the PHY, and an external register write can race PHY page selection during port polling. Board XML applies the setting as part of each PHY initialization. [Design and validation record](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-en.md)

## Validation scope

The 48GT tests included three `swss` restarts, a 21-minute observation period and a full reboot. We checked the PHY clock state and confirmed traffic on a port in an affected group. The four 25G ports use `autoneg off`, and the copper ports keep `autoneg on`. On the optical ports, enabling autonegotiation with the official SAI uses Clause 73, which the 10G optical peer did not complete. Hardware testing also confirmed that manually setting a 25G port to 10G with `fec none` preserved that FEC setting and brought up the link. The 24GT uses separate signed files generated the same way for its 24 copper ports and four uplinks. The hardware validation described here is from the 48GT. [48GT validation](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f) · [24GT configuration](https://github.com/canonical/sonic-buildimage/commit/9f95492181)
