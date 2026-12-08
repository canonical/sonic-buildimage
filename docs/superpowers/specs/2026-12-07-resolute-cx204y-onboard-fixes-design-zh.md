# CX204Y 机上修复写回分支——设计

- 日期：2026-12-07
- 分支：`feat/resolute-cx204y`，当前在 `52d98300a0`
- 目标硬件：星融 CX204Y-48GT-M-S——Marvell AlleyCat5X（98DX3510-A1），arm64，48 × 1G 电口 + 4 × 25G SFP28，4 GB 内存，eMMC
- 相关文档：[Asterfusion CX204Y-48GT on Resolute SONiC](2026-10-29-resolute-asterfusion-cx204y-design-zh.md)
- 英文版是唯一的权威版本；中文版（本文件）是翻译

## 1. 目标与范围

分支上次推送之后，镜像在一台真机上跑了起来，但修复都是在机器上直接做的：换了 SAI、换了 XML、改了设备文件、打了设备树二进制补丁、替换了一个平台 Python 文件。这些全都没进分支。目标是：下一次构建经干净 ONIE 安装之后能直接启动、初始化 ASIC、所有端口起链路，不需要在机器上做任何修补。

**范围内**——八项改动，每一项都已在真机验证：

1. 设备目录收敛到真实存在的那一个 HwSKU。
2. 改用官方 Marvell SAI，由我们签名的 ASK XML 驱动，其中包含 PHY 时钟级联的修复。
3. 修正 `port_config.ini`。
4. 修正 `installer.conf` 里的内核命令行。
5. 设备树里 eMMC DMA 节点去掉 `dma-coherent`。
6. 实现 `Chassis.get_port_or_cage_type()`。
7. 平台不带健康配置时跳过 `system-health.service`。
8. 让 I2C 总线卡住不再打死机器，并且能自己恢复。

**范围外：**让 U-Boot 2018.03 能引导 7.0 内核的三处内核 EFI stub 补丁——它们现在已经以 `linux-sonic 7.0.0-1002.2+cx204y1` 发到了 `ppa:tor-networking-team/nos`，分支是通过另一条并行工作的构建提交去消费它们的，与本设计无关；管理口 MAC 地址；厂商 SAI 的 B 镜像；LD_PRELOAD 时钟 shim，已被 XML 方案取代；平台健康与指示灯 API；缺失的 `/var/platform` 目录，那是 A/B 并存测试装法的副作用，干净安装不会出现。

## 2. 决定

| 主题 | 决定 |
|---|---|
| HwSKU | 只保留 `CX204Y-48GT-M-S`，删掉 `-M-AC`、`-HPW2-M-AC` 和 `-M-SWP4`；`default_sku` 改为 `CX204Y-48GT-M-S l2`。将来见到其他型号真机，按上游 `arm64-marvell_rd98DX35xx-r0` 的先例用整目录符号链接加回 |
| SAI | 官方 `mrvllibsai` 加我们签名的四份 ASK XML，放在 HwSKU 目录里，布局与上游 `AC5XRD32x1G6x25G` 完全一致 |
| PHY 时钟级联 | 在 Board XML 里加一条 PHY 寄存器写，由 SAI 在 `create_switch` 内部执行。不用 `LD_PRELOAD` shim，也不用开机后置位 |
| XML 来源 | 只提交生成出来的 `.xml` 和 `.md5`。生成器和签名工具不进仓库 |
| `port_config.ini` | 删掉 `media_type` 列；25G 口改成 `autoneg off`；电口保持 `autoneg on` |
| RJ45 的 CLI 语义 | 由 `Chassis.get_port_or_cage_type()` 提供，这是厂商 `media_type` 列在上游的等价物 |
| eMMC | 板级 `/delete-property/ dma-coherent` 去掉 eMMC DMA 节点的该属性；`dma-ranges` 不动；不加 `mem=` 或 `swiotlb=` 之类的规避 |
| 内核命令行 | 加 `efi=noruntime`；删 `crashkernel=0` |
| healthd | `system-health.service` 加一行通用的 `ExecCondition=`。CX204Y 不提供健康配置 |
| I2C | 三项板级设备树改动：让 I2C 控制器不走总线桥、让 i2c-1 恢复用的管脚状态真正切到 GPIO、两颗复用器空闲时断开。dtsi 不动 |

## 3. 已确认的事实

下列每条都在真机上观察到，日期是最后一次确认的时间。

1. **官方 SAI 必须有 XML。**`hwId=alleyCat5x` 选不到任何内置板表，没有 XML 的 HwSKU 起不来。上游 19 个 `switchProfile` 全都指向 `/usr/share/sonic/hwsku`。（11-25、12-05）
2. **官方 SAI 下，不配 PHY 时钟级联，电口 9–16 和 41–48 两组不起链路。**这块板上，一条 MDIO 总线上的 PHY 给另一条总线上的 PHY 供时钟。厂商 SAI 把它写死了；官方 SAI 从不设置它，ASK schema 里也没有对应字段。在 Board XML 里加上那条寄存器写就解决了，经三次 `swss` 重启、21 分钟观察和一次整机重启验证，Ethernet11 上接着真实链路。（12-06、12-07）
3. **`media_type` 不是 YANG 字段。**上游所有 `port_config.ini` 里都没有它；上游的介质类型放在 APPL_DB，由 `xcvrd` 写入。带着这一列，`config-setup` 会中止。按 `config-setup` 的方式生成出厂配置，带这一列时 52 个口全部通不过 YANG 校验，删掉就能通过。（12-07）
4. **25G 口上 `autoneg on` 在官方 SAI 里意味着 clause 73 自协商。**10G 光口对端不会完成它：端口管理器停在 `802_3AP`，SerDes 不上电。改成 `autoneg off` 后四个口都以 25G 起来，发送参数符合预期。电口不一样——那里这个字段控制的是 PHY 自己的协商，必须保持 `on`。（12-07）
5. **改速率不会改 FEC。**25G 口改到 10G 时，`fec none` 经 SAI 一路保留到 ASIC，链路能起来。不需要「先设再清」之类的规避。（12-07）
6. **DMA 节点标了 `dma-coherent` 时 eMMC 读出来全是 0。**原因是软件交互，不是总线不一致：内存超过 2 GB 时控制器驱动关掉 ADMA，改用 64 KiB 的中转缓冲经 swiotlb 映射，映射会清掉「跳过同步」标志；随后驱动那次滞后的 `dma_set_mask_and_coherent()` 又把它置回去，从此所有同步都被跳过，中转缓冲再也不会被回拷。四个前提缺一不可——内存大于 2 GB、内核 ≥ 6.12、内核 ≥ 6.10、节点带 `dma-coherent`——这也是厂商 6.1 镜像不受影响的原因。用板级 `/delete-property/` 编出来的设备树，和镜像从调试期一直在跑的手改版逐字节相同。

   在真机上用四份只差这一个属性的设备树实测过，initramfs 带 trace、全程不挂载也不写 eMMC。带 `dma-coherent` 时卡识别为 0 字节，同步类 tracepoint **恰好一次都没触发**，而映射和中转各触发一次——同步事件为空只可能是跳过标志被置上了，而映射之后唯一能置上它的就是那次滞后的掩码调用。只把那一次调用从控制器驱动里删掉，卡就恢复正常，两个只读分区的校验和与基线完全一致；而重新编译但未改源码的驱动与原样表现相同，排除了重编本身的干扰。（12-07、12-08）
7. **`crashkernel=0` 让 `config reload` 失败。**只要内核命令行上出现 `crashkernel=`，`hostcfgd` 就会往 KDUMP 表里写 `memory="0"`，而 `sonic-kdump.yang` 要求带单位后缀。厂商镜像的命令行里根本没有 `crashkernel`。（12-07）
8. **带 `efi=noruntime` 时，7.0 内核能经厂商 U-Boot 和 GRUB 启动。**不带它，第一次 EFI 运行时调用会出错；内核能兜住并关掉运行时服务，但会污染内核并打出固件 bug 告警。厂商自己的 6.1 内核就是关掉运行时服务编译的。（12-07）
9. **缺配置文件时 `healthd` 空转。**它先初始化机箱再检查配置，然后直接返回，而 `Restart=always` 立刻把它拉起来——在双核机器上每分钟几十次。本树 286 个平台目录里有 99 个不带 `system_health_monitoring_config.json`。厂商镜像在这个平台上根本不跑 `healthd`。（12-07）
10. **总线卡住会打死机器，而且死在复位总线桥那一步。**传输发不出去时，驱动两次超时、打出 `I2C bus locked`、复位控制器，然后尝试恢复。在原设备树上机器扛过三轮，第四轮死在日志打出之后、恢复开口之前——也就是复位控制器那段，它要去写总线桥寄存器。I2C 控制器和串口在同一个内部寄存器窗口里，这颗片子又只有两个核，所以整机静默，连死锁告警都打不出来。上游在另一颗 Marvell 芯片上有一模一样的案例。之前三次都只能断电。（12-06、12-07）
11. **让控制器不走总线桥就不致命了。**1900 秒的观察里总线卡住 548 次，机器全程完全正常：串口登录、`sudo`、`dmesg`、正常重启都好用。（12-07）
12. **i2c-1 的恢复本来是空操作，修掉管脚状态之后总线能自愈。**dtsi 里恢复用的管脚状态功能写成了 `i2c1`，而紧挨着的 i2c-0 那份写的是 `gpio`，所以 9 个恢复时钟到不了管脚；每次卡住后面都跟着 `SCL is stuck low, exit recovery`，四个光模块笼一直读不出来。加上板级覆盖之后，卡住不再跟那条消息，接了模块的笼子读数正常；开机第 8 秒发生的那次卡住，最后打出的是 `pca954x 1-0076: probe failed`，机器一路起到登录提示符。同一处笔误在当前 Linux 主线里也有，可以单独提给上游。（12-07）
13. **复用器空闲时一直连着。**不加 `i2c-mux-idle-disconnect`，复位前选中的通道会保持接通，被打断在事务中途的从设备在下一个内核启动时仍在总线上。厂商自己的 5.2 镜像每次传输后都断开，6.1 不断。（12-07）
14. **`get_port_or_cage_type()` 能提供厂商用 `media_type` 得到的 RJ45 语义。**有了它，`show interfaces status` 的电口显示 `RJ45`、光口显示对应的笼型，电口上查收发器会提示「不适用」。（12-07）

## 4. 改动

以下路径都相对于仓库根目录。

### 4.1 只留一个 HwSKU

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/`

- 删除 `CX204Y-48GT-M-AC/`、`CX204Y-48GT-HPW2-M-AC/` 和 `CX204Y-48GT-M-SWP4/`。
- `default_sku`：`CX204Y-48GT-M-SWP4 l2` → `CX204Y-48GT-M-S l2`。

只有 `-M-S` 被验证过，而且首次启动用的是 `default_sku`、不按 EEPROM 选型，所以另外三个目录实际上到不了，却带着谁也没测过的端口配置。

### 4.2 官方 SAI 与 ASK XML

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/CX204Y-48GT-M-S/`

`sai.profile` 由

```
mode=1
hwId=alleyCat5x
SAI_INIT_CONFIG_FILE=/usr/share/sonic/hwsku/profile.ini
```

改为

```
mode=1
hwId=AC5XRD
switchProfile=/usr/share/sonic/hwsku/SAI-AC5X-CX204Y-48x1G-4x25G.xml
SAI_INIT_CONFIG_FILE=/usr/share/sonic/hwsku/profile.ini
```

`profile.ini` 精简到只剩 `switchMacAddress=00:01:02:03:04:05` 一行。被去掉的三个键——`portListWithCableLen`、`platformConfigFile` 和 `lpm_fdb_em_profile`——都是厂商 SAI 的键，官方 SAI 不认。结果与上游 `AC5XRD32x1G6x25G/profile.ini` 形态完全一致。

`platform.ini` 一并删除。它只有一行列头，唯一的引用就是这里被去掉的 `platformConfigFile` 键。上游不带这个文件。

新增四份 XML 和对应的四份 `.md5` 签名：

| 文件 | 作用 |
|---|---|
| `SAI-AC5X-CX204Y-48x1G-4x25G.xml` | 逻辑端口集合与 SAI 层策略；指向另外三份 |
| `ASK-Board-ac5x-cx204y-48x1G-4x25G.xml` | 板级接线、PHY 地址与总线、指示灯和 PHY 寄存器初始化 |
| `ASK-PP-AC5X-CX204Y.xml` | 包处理器初始化，含 156.25 MHz 的 SerDes 参考时钟 |
| `ASK-L1-AC5X-CX204Y-48x1G-4x25G.xml` | L1 模式与 25G 发送参数 |

每份 XML 旁边的 `.md5` 是 SAI 要校验的带密钥签名，不是文件的校验和；它恰好 32 字节、末尾没有换行。上游给自己的板子也是每份 XML 配一份这样的文件。

Board XML 用的是带时钟级联修复的那一版：多出一条 PHY 寄存器初始化，给第二条 MDIO 总线供时钟的那些 PHY 打开时钟输出。SAI 在 `create_switch` 内部、PHY 复位之后、同一个线程里写入，因此与运行时读 PHY 寄存器的端口状态轮询不会竞争。它取代了调试期用的 `LD_PRELOAD` shim——那个方案要写死符号偏移，还要锁定 SAI 版本。

生成这些文件的生成器和给它们签名的工具都不提交，**签名密钥本身在任何形式下都不得进仓库**。进仓库的只有签好的产物。因此它们只能用仓库之外的工具复现，上游对自己的板子也是同样的处境。

### 4.3 `port_config.ini`

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/CX204Y-48GT-M-S/port_config.ini`

删掉 `media_type` 列，四个 25G 口由 `on` 改为 `off`：

```
#  name       alias       lanes    index               speed   autoneg  mtu    fec
Ethernet1     Ethernet1          0        0             1000    on       9216   none
...
Ethernet49    Ethernet49         48       48            25000   off      9216   none
```

电口保持 `autoneg on`。这与上游所有同类的 48 + 4 机型一致。

插 10G 或 1G 模块时，运维需要手工设置端口速率。上游没有自适应机制，官方 SAI 也不做。厂商 5.2 镜像是用私有的 `xcvrd` 扩展实现的，他们自己的 6.1 镜像已经不带了，我们不复刻。

### 4.4 内核命令行

`device/asterfusion/arm64-asterfusion_cx204y_48gt_d-r0/installer.conf`

```
ONIE_PLATFORM_EXTRA_CMDLINE_LINUX="default_hugepagesz=32M hugepagesz=32M hugepages=4 crashkernel=0"
```

改为

```
ONIE_PLATFORM_EXTRA_CMDLINE_LINUX="default_hugepagesz=32M hugepagesz=32M hugepages=4 efi=noruntime"
```

`crashkernel=0` 是从厂商的 x86 设置沿用下来的，什么都不预留；在这里唯一的效果就是让 `config reload` 失败。`efi=noruntime` 避免调用 U-Boot 的 EFI 运行时服务——这版 U-Boot 让它们仍指向启动期内存。该选项由内核本体解析，不是 EFI stub，所以与内核以何种方式被加载无关。

### 4.5 设备树：eMMC DMA 节点

`platform/marvell-prestera/sonic-platform-asterfusion/dts/ac5-98dx35xx-asterfusion-cx204y-48gt.dts`

在现有 `&sdhci` 块之前插入：

```dts
&mmc_dma {
	/delete-property/ dma-coherent;
};
```

提交说明必须按事实 6 描述软件机制，不能声称硬件不一致。实测到的结论比那窄，应当照实写：把内存限制在 2 GB 以下时，控制器走 ADMA、不经中转缓冲、完全跳过缓存维护——带着 `dma-coherent` 读出来的数据依然正确。故障只出现在内存超过 2 GB 、被迫走中转缓冲的那条路径上。所以这是 DMA 映射层与驱动设置掩码时机之间的交互问题，不是总线的属性。写路径和 2 GB 以上的中转路径没有测，也不需要测。`dma-ranges` 保留，也不加 `mem=` 或 `swiotlb=` 之类的规避。真正的根治在控制器驱动——它应当在映射之前设置 DMA 掩码——可以另行向上游报告。

### 4.6 `get_port_or_cage_type()`

`platform/marvell-prestera/sonic-platform-asterfusion/x204y-48gt/sonic_platform/chassis.py`

加上 `SfpBase` 的导入和这个方法：

```python
def get_port_or_cage_type(self, index):
    if index in range(0, 48):
        return SfpBase.SFP_PORT_TYPE_BIT_RJ45
    elif index in range(48, 52):
        return (SfpBase.SFP_PORT_TYPE_BIT_SFP | SfpBase.SFP_PORT_TYPE_BIT_SFP_PLUS |
                SfpBase.SFP_PORT_TYPE_BIT_SFP28)
    else:
        raise NotImplementedError
```

调用方拿返回值与 `SFP_PORT_TYPE_BIT_RJ45` 做相等比较，所以电口必须只返回这一个位。这里的下标是 `port_config.ini` 里从 0 开始的 `index` 列，与本机箱自己的 SFP 列表一致。`xcvrd` 不用这个接口，收发器监控不受影响。

一个可见的副作用：`show interfaces status` 里电口显示成 `1000M` 而不是 `1G`，因为上游对 1G 及以下的 RJ45 口用另一种格式。这是上游行为，不是缺陷。

### 4.7 `system-health.service`

`files/image_config/system-health/system-health.service`

在现有 `[Service]` 段里加一行，其余各行保持不动：

```
ExecCondition=/bin/sh -c 'test -e /usr/share/sonic/device/$(sed -n "s/^onie_platform=//p;s/^aboot_platform=//p" /host/machine.conf)/system_health_monitoring_config.json'
```

这与 `healthd` 取平台名的方式一致。`device_info.get_platform()` 先读 `/host/machine.conf` 的 `onie_platform`，再读 `aboot_platform`；它另外两个来源——`PLATFORM` 环境变量和查 CONFIG_DB——分别用于容器内和 `machine.conf` 缺失的情况，这个单元在交换机上都遇不到。模式锚定了行首，不会误匹配 `onie_build_platform`。`ExecCondition` 退出码非 0 时，systemd 会跳过该单元，既不算失败也不触发 `Restart=`。上游在 `systemd-networkd.override.conf`、`dash-ha.service.j2` 和 `gbsyncd.service.j2` 里都用 shell 形式的 `ExecCondition`，`is-npu-or-dpu.sh` 也是这样从 `machine.conf` 读平台名的。

这是一个公共文件，影响所有平台。在带该配置的 187 个平台目录上，除了开机时多一次解释器启动外行为不变。在不带的 99 个上，重启循环停止——这正是它们需要的，因为没有配置 `healthd` 做不了任何有用的事。

### 4.8 I2C：总线卡住不死机，并且能恢复

`platform/marvell-prestera/sonic-platform-asterfusion/dts/ac5-98dx35xx-asterfusion-cx204y-48gt.dts`

三项改动都在板级，各自对应同一个故障的不同层面：

```dts
&i2c1_gpio {
	marvell,function = "gpio";
};

&i2c0 {
	compatible = "marvell,mv78230-a0-i2c";
	...
	i2c-mux@75 {
		...
		i2c-mux-idle-disconnect;
```

`&i2c1` 和 `i2c-mux@76` 上是同样的两处改动。

| 改动 | 换来什么 |
|---|---|
| 两个控制器都改成 `marvell,mv78230-a0-i2c` | 机器不死。驱动看到这个兼容字符串就不走总线桥，那条把内部寄存器窗口停住的复位路径就永远走不到。勘误延时保留 |
| `i2c1_gpio` 的 `marvell,function` 改成 `gpio` | 总线能自愈。恢复时终于能把管脚切到 GPIO，用时钟把卡住的从设备赶出来 |
| 两颗复用器都加 `i2c-mux-idle-disconnect` | 事件更少。复用器后面的设备只在传输期间暴露，而不是一直挂在总线上 |

不走总线桥的代价是每个字节一次中断，而不是每次传输一次。多字节流量只有读收发器，几轮长时间观察里没看出 CPU 问题，但没有直接测过。

dtsi 有意不动，这样整套就是一个板级补丁。`i2c1_gpio` 那处笔误在当前 Linux 主线里也在，而它正上方的 `i2c0_gpio` 是对的；这一行值得单独提给上游。

## 5. 分支与提交划分

在 `feat/resolute-cx204y` 上按这个顺序做八个提交，每个都能单独评审：

1. `fix(asterfusion): keep only the CX204Y-48GT-M-S hwsku`
2. `fix(asterfusion): drive CX204Y with the official SAI and signed ASK XML`
3. `fix(asterfusion): correct the CX204Y port_config columns`
4. `fix(asterfusion): boot CX204Y with efi=noruntime and no crashkernel`
5. `fix(marvell-prestera): drop dma-coherent from the CX204Y eMMC DMA node`
6. `fix(marvell-prestera): report RJ45 and SFP cage types on CX204Y`
7. `fix(marvell-prestera): keep a stuck I2C bus from killing the CX204Y`
8. `fix: skip system-health when the platform ships no health config`

提交 5、6、7 都会重新构建 `sonic-platform-asterfusion`，它产出设备树二进制和平台 Python 包。提交 8 是唯一一处改到 CX204Y 自身文件之外的改动。

分支上还有一个来自并行工作的第九个提交 `build(asterfusion): take the CX204Y kernel and modules from the nos PPA`，把 arm64 内核和两个平台内核模块改为从 `ppa:tor-networking-team/nos` 取。它把 `sonic-platform-asterfusion` 的 `debian/rules` 精简到只剩 Python wheel 和设备树二进制，因此提交 5、6、7 依赖的这两样产物仍然由该包产出。

## 6. 验证

已在真机完成，改动都是手工应用的：

- 带 Board XML 时钟修复的整机重启：所有 PHY 的时钟状态符合预期，电口和光口都起链路并能收发，无 PHY 报错。
- `get_port_or_cage_type()`：`show interfaces status` 的类型列，以及电口和光口上的收发器查询。
- 按 `config-setup` 的方式生成出厂配置并做 YANG 校验，分别试了带和不带 `media_type` 列。
- 25G 口设 `autoneg off`：四个口都达到 25G，发送参数符合预期。
- 25G 改 10G 时 FEC 被保留，链路起来。
- 用 `/delete-property/` 改法编出的设备树与镜像正在跑的二进制逐字节相同。
- 带 `efi=noruntime` 经 U-Boot 和 GRUB 启动，两次。
- eMMC 的机理，五轮实验、四份设备树，含重编驱动的对照。
- I2C 的三项改动，用专门编的四份设备树（原样，以及三项改动累积叠加）对照，故障用只读的 I2C 读循环加 `sysrq` 硬复位诱发：原样设备树照旧死机，关总线桥之后扛过 548 次卡住，修了管脚状态之后两次事件总线都自愈，其中一次发生在开机第 8 秒。

分支重新构建之后仍待完成：

- 用分支的构建做一次干净 ONIE 安装，不做任何手工修补，达到可用状态：52 个口都配好、电口和光口起链路、`config reload` 成功。
- 确认干净安装时 `DEVICE_METADATA.mac` 取到的是 EEPROM 里的地址。

## 7. 待定问题

1. **时钟级联那条寄存器写也会落到第二条 MDIO 总线上的 PHY**，厂商镜像在那里是不置位的。那几个口改前改后都正常，21 分钟观察和一次重启都没看出问题，但没有做长时间观察。
2. **`.md5` 签名无法从仓库里重新生成。**如果 Marvell 换了签名密钥或 schema，提交的 XML 得用不在仓库里的工具重新生成。
3. **开机时复用器探测失败不会重试。**如果总线在开机头几秒卡住，一次性的探测就失败了，这次开机剩下的时间里 8 条子总线和四个收发器笼都不存在。机器照常运行，但 25G 口没有任何模块信息。手工重新绑定驱动能完全恢复。做法要么让探测重试，要么在平台初始化里补一次重绑；两种都还没设计。
4. **复用器空闲断开这一项没有单独测量。**把它带上是因为它免费、与厂商 5.2 镜像的做法一致、并且缩小了暴露窗口；它到底把事件率降低了多少未知。
5. **管理口 MAC。**目前所有机器的 `eth0` 都是同一个 U-Boot 默认地址。修法与引导方案绑定，延后处理；交换机自身的系统 MAC 预计在干净安装时会从 EEPROM 取到，这一点还需确认。
