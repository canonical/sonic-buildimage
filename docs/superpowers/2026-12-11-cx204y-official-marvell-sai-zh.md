# CX204Y 如何从厂商 SAI 切到官方 Marvell SAI

CX204Y 跑到 SONiC 登录后，还需要让交换芯片和实际端口工作。原装 AsterNOS 的 Marvell SAI 带了该板的初始化逻辑。Resolute 使用官方 Marvell `mrvllibsai`，由我们在各 HwSKU 的 ASK XML 中提供板级信息。48GT 上最难定位的问题出现在 `syncd` 已经运行之后：电口 9–16 和 41–48 两组一直不起链路。 [48GT SAI 提交](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f)

## 为什么不用原厂的两版 SAI

| 原厂版本 | 在 Resolute 上的限制 |
| --- | --- |
| **AsterNOS V5.2R018P02，`mrvllibsai` 1.6.3** | 这是实测 48GT 的出厂版本。`libsai.so` 直接依赖 Python 2.7，并引用 Python 2 专有符号。它也早于 SAI 1.12 开始的 ABI 兼容范围。移植需要额外维护旧运行时并单独验证与当前 `syncd` 的兼容性。该版本没有检测到 6.1 那套逐台授权机制。 |
| **AsterNOS V6.1R006P002，`mrvllibsai` 1.16.1-2** | 这个版本较新，但厂商头文件修改了部分标准枚举的数值，例如 VLAN 优先级标签模式。仅凭 `1.16.1` 版本号无法保证与官方 SAI 头文件编译的 `syncd` 兼容。它还直接依赖 Python 3.11，并在初始化时检查与设备序列号绑定的厂商授权。48GT 的 A/B 对照镜像使用本机原厂授权与临时兼容改动后验证了端口行为。要把同一镜像交付给其他设备，仍须逐台落实授权，并维护这些运行时和接口差异。 |

因此，两版厂商库都适合用来核对板级行为，尤其是原厂怎样设置 PHY 时钟。Resolute 的构建选用 Marvell 发布的 `mrvllibsai 1.17.1-13`，由 HwSKU 提供板级配置。各机型使用同一官方库，随镜像交付签好的 ASK XML 即可，省去了 AsterNOS 6.1 的逐台授权部署。 [Resolute SAI 包选择](https://github.com/canonical/sonic-buildimage/blob/15c16b6d82/platform/marvell-prestera/sai.mk) · [AsterNOS 6.1 SAI 头文件](https://github.com/asterfusion/asternos_sai/tree/release/V6.1R006)

## 官方 SAI 从哪里知道这块板怎么接线

SONiC 的 `syncd` 调用 SAI 创建交换芯片对象。官方库的 `hwId=AC5XRD` 加载路径没有选出适用于 CX204Y 的内置板表。沿用上游 AC5X 参考板的目录布局，`sai.profile` 的 `switchProfile` 指向 CX204Y HwSKU 的入口 XML，再由入口引用另外三份文件。这样板级差异留在平台配置里，48GT 和 24GT 都可以复用官方库。 [上游参考与 48GT 接入](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f)

| 文件 | 配置内容 |
| --- | --- |
| SAI XML | 逻辑端口集合和 SAI 层策略，引用另外三份 XML |
| Board XML | 板级接线、PHY 地址和 MDIO 总线、LED 与 PHY 寄存器初始化 |
| PP XML | 包处理器初始化，包括 156.25 MHz 的 SerDes 参考时钟 |
| L1 XML | 端口的物理层模式和 25G SerDes 发送参数 |

每份 XML 都附带官方库校验的 `.md5` 文件。这些文件是带密钥的签名产物，普通的 `md5sum` 无法生成它们。仓库保存 XML 和配套签名，重新生成时需要仓库之外的工具。`port_config.ini` 则供 SONiC 生成默认端口配置，必须与 XML 的端口和 lane 对应，并通过 SONiC 的 YANG 校验。我们移除了厂商扩展的 `media_type` 列，把 RJ45 和光模块笼型交由平台 API 提供。 [XML 与端口配置设计](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md)

## 为什么只有两组电口不通

实验镜像使用官方库时，其余 32 个电口正常，同一台机器用原装 AsterNOS 时受影响的端口也能起链路。对照 PHY 和 ASIC 状态后，定位到 88E1780 的时钟级联：第一条 MDIO 总线上的 PHY 给第二条总线上的 PHY 提供时钟。厂商库在板级初始化中打开所需的时钟输出，官方库的初始化没有这一步。缺时钟的 PHY 组无法建立同 AC5X 之间的串行链路。 [根因与真机对照](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md)

ASK schema 没有专门的时钟级联字段，因此使用 Board XML 现有的 `phy-led-regs-list` 寄存器初始化机制打开时钟输出。SAI 在 `create_switch` 中复位 PHY 之后执行这次写入，运行时端口轮询随后才开始。 [48GT SAI 提交](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f)

## 为什么把修复留在 Board XML

- **用 `LD_PRELOAD` 补官方库的初始化。** 调试期用 shim 验证了时钟配置能使端口恢复，但它依赖库的内部符号或偏移，需要随 SAI 二进制版本维护。
- **开机后再写 PHY 寄存器。** 运行时写入可用于验证，但下一次 `create_switch` 会复位 PHY。外部写寄存器还可能撞上端口轮询的 PHY 页切换。Board XML 让写入随每次 PHY 初始化一起执行。 [方案与验证记录](specs/2026-12-07-resolute-cx204y-onboard-fixes-design-zh.md)

## 验证范围

48GT 上做了三次 `swss` 重启、21 分钟观察和一次整机重启，检查 PHY 时钟状态，并在受影响组的端口上确认实际收发。四个 25G 口采用 `autoneg off`，电口保留 `autoneg on`。光口使用官方 SAI 时，打开自协商会启用 Clause 73，10G 光口对端不会完成这条协商。真机也验证了将 25G 口手工改为 10G 时可保留 `fec none` 并起链路。24GT 使用同一生成方式和独立签名配置，缩减为 24 个电口加 4 个上联口。此处的真机验证结论来自 48GT。 [48GT 验证](https://github.com/canonical/sonic-buildimage/commit/435cc1e77f) · [24GT 配置](https://github.com/canonical/sonic-buildimage/commit/9f95492181)
