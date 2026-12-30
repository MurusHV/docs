<!-- SPDX-FileCopyrightText: 2026 Murus contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# 需求追踪矩阵报告

由 `python3 tools/traceability.py --report ../docs/murus-archive/design/traceability-report.md` 生成。

- 需求条目（含 `# Examples` 的公共项）：95
- doctest 覆盖：26
- 书面豁免：69
- 未覆盖：0

| 需求 ID | 说明 | 测试 / 豁免 |
| --- | --- | --- |
| `murus_config::code_string` | `crates/config-tool/src/lib.rs:76` | 书面豁免（No runnable example） |
| `murus_config::fnv1a64` | `crates/config-tool/src/lib.rs:174` | 书面豁免（No runnable example） |
| `murus_config::load` | `crates/config-tool/src/lib.rs:371` | 书面豁免（No runnable example） |
| `murus_config::generate` | `crates/config-tool/src/lib.rs:858` | 书面豁免（No runnable example） |
| `murus_config::generate_code` | `crates/config-tool/src/lib.rs:895` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::boot::secondary_entry_address` | `crates/hv-core/src/arch/boot.rs:76` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::boot::kernel_main` | `crates/hv-core/src/arch/boot.rs:90` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::context::save_sysregs` | `crates/hv-core/src/arch/context.rs:14` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::context::restore_sysregs` | `crates/hv-core/src/arch/context.rs:95` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::context::restore_and_eret` | `crates/hv-core/src/arch/context.rs:170` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::configure_el2` | `crates/hv-core/src/arch/sysregs.rs:124` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::set_vttbr` | `crates/hv-core/src/arch/sysregs.rs:164` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::read_esr` | `crates/hv-core/src/arch/sysregs.rs:199` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::read_elr_el2` | `crates/hv-core/src/arch/sysregs.rs:212` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::read_far_el2` | `crates/hv-core/src/arch/sysregs.rs:225` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::read_hpfar_el2` | `crates/hv-core/src/arch/sysregs.rs:238` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::current_core` | `crates/hv-core/src/arch/sysregs.rs:274` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::set_current_context` | `crates/hv-core/src/arch/sysregs.rs:310` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::set_cntvoff` | `crates/hv-core/src/arch/sysregs.rs:330` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::publish_writes` | `crates/hv-core/src/arch/sysregs.rs:344` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::configure_vgic` | `crates/hv-core/src/arch/sysregs.rs:367` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::ack_group0` | `crates/hv-core/src/arch/sysregs.rs:394` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::eoi_group0` | `crates/hv-core/src/arch/sysregs.rs:415` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::vgic_inject_virtual` | `crates/hv-core/src/arch/sysregs.rs:431` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::sysregs::vgic_handle_maintenance` | `crates/hv-core/src/arch/sysregs.rs:518` | 书面豁免（No runnable example） |
| `murus_hv_core::arch::vectors::install` | `crates/hv-core/src/arch/vectors.rs:131` | 书面豁免（No runnable example） |
| `murus_hv_core::boot::run` | `crates/hv-core/src/boot.rs:986` | 书面豁免（No runnable example） |
| `murus_hv_core::config::VIRTIO_SERVICE_ALIAS_OFFSET` | `crates/hv-core/src/config.rs:37` | 书面豁免（No runnable example） |
| `murus_hv_core::config::virtio_alias_base` | `crates/hv-core/src/config.rs:51` | 书面豁免（No runnable example） |
| `murus_hv_core::config::virtio_stage2_attributes` | `crates/hv-core/src/config.rs:61` | 书面豁免（No runnable example） |
| `murus_hv_core::config::partition` | `crates/hv-core/src/config.rs:500` | 书面豁免（No runnable example） |
| `murus_hv_core::config::entry` | `crates/hv-core/src/config.rs:516` | 书面豁免（No runnable example） |
| `murus_hv_core::config::counter_addr` | `crates/hv-core/src/config.rs:526` | 书面豁免（No runnable example） |
| `murus_hv_core::config::ipc_addr` | `crates/hv-core/src/config.rs:535` | 书面豁免（No runnable example） |
| `murus_hv_core::config::guest_stack_addr` | `crates/hv-core/src/config.rs:544` | 书面豁免（No runnable example） |
| `murus_hv_core::config::as_u16` | `crates/hv-core/src/config.rs:654` | 书面豁免（No runnable example） |
| `murus_hv_core::config::validate` | `crates/hv-core/src/config.rs:841` | 书面豁免（No runnable example） |
| `murus_hv_core::image::as_u16` | `crates/hv-core/src/image.rs:101` | 书面豁免（No runnable example） |
| `murus_hv_core::image::crc32` | `crates/hv-core/src/image.rs:143` | 书面豁免（No runnable example） |
| `murus_hv_core::image::validate` | `crates/hv-core/src/image.rs:252` | 书面豁免（No runnable example） |
| `murus_hv_core::image::offsets` | `crates/hv-core/src/image.rs:303` | 书面豁免（No runnable example） |
| `murus_hv_core::image::write_header` | `crates/hv-core/src/image.rs:313` | 书面豁免（No runnable example） |
| `murus_hv_core::lifecycle::as_str` | `crates/hv-core/src/lifecycle.rs:41` | 书面豁免（No runnable example） |
| `murus_hv_core::lifecycle::as_code` | `crates/hv-core/src/lifecycle.rs:58` | 书面豁免（No runnable example） |
| `murus_hv_core::lifecycle::as_str` | `crates/hv-core/src/lifecycle.rs:106` | 书面豁免（No runnable example） |
| `murus_hv_core::lifecycle::as_code` | `crates/hv-core/src/lifecycle.rs:129` | 书面豁免（No runnable example） |
| `murus_hv_core::lifecycle::evaluate_command` | `crates/hv-core/src/lifecycle.rs:189` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::s2ap_bits` | `crates/hv-core/src/partition.rs:38` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::Partition` | `crates/hv-core/src/partition.rs:56` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::is_2m_aligned` | `crates/hv-core/src/partition.rs:102` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::counter_addr` | `crates/hv-core/src/partition.rs:117` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::ipc_addr` | `crates/hv-core/src/partition.rs:129` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::code_addr` | `crates/hv-core/src/partition.rs:141` | doctest（`cargo test --doc`） |
| `murus_hv_core::partition::guest_stack_addr` | `crates/hv-core/src/partition.rs:153` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::new` | `crates/hv-core/src/scheduler.rs:35` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::new_bound` | `crates/hv-core/src/scheduler.rs:60` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::new_bound_tdm` | `crates/hv-core/src/scheduler.rs:93` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::current_vcpu` | `crates/hv-core/src/scheduler.rs:112` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::has_vms` | `crates/hv-core/src/scheduler.rs:171` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::current` | `crates/hv-core/src/scheduler.rs:183` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::switches` | `crates/hv-core/src/scheduler.rs:194` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::rounds` | `crates/hv-core/src/scheduler.rs:205` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::pick_next_live` | `crates/hv-core/src/scheduler.rs:216` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::record_switch` | `crates/hv-core/src/scheduler.rs:250` | doctest（`cargo test --doc`） |
| `murus_hv_core::scheduler::should_exit` | `crates/hv-core/src/scheduler.rs:270` | doctest（`cargo test --doc`） |
| `murus_hv_core::smmu::fnv1a64` | `crates/hv-core/src/smmu.rs:218` | doctest（`cargo test --doc`） |
| `murus_hv_core::smmu::expected_word0` | `crates/hv-core/src/smmu.rs:260` | doctest（`cargo test --doc`） |
| `murus_hv_core::stage2::new` | `crates/hv-core/src/stage2.rs:86` | 书面豁免（No runnable example） |
| `murus_hv_core::stage2::build` | `crates/hv-core/src/stage2.rs:115` | 书面豁免（No runnable example） |
| `murus_hv_core::vgic::SGI_OK` | `crates/hv-core/src/vgic.rs:25` | 书面豁免（No runnable example） |
| `murus_hv_core::vm::from_index` | `crates/hv-core/src/vm.rs:19` | doctest（`cargo test --doc`） |
| `murus_hv_core::vm::index` | `crates/hv-core/src/vm.rs:31` | doctest（`cargo test --doc`） |
| `murus_hv_core::vm::vmid` | `crates/hv-core/src/vm.rs:43` | doctest（`cargo test --doc`） |
| `murus_hv_core::vm::next` | `crates/hv-core/src/vm.rs:55` | doctest（`cargo test --doc`） |
| `murus_hv_core::vm::new_entry` | `crates/hv-core/src/vm.rs:188` | doctest（`cargo test --doc`） |
| `platform_qemu_virt::gic::init` | `crates/platform-qemu-virt/src/gic.rs:41` | 书面豁免（No runnable example） |
| `platform_qemu_virt::gic::init_core` | `crates/platform-qemu-virt/src/gic.rs:81` | 书面豁免（No runnable example） |
| `platform_qemu_virt::gic::enable_spi` | `crates/platform-qemu-virt/src/gic.rs:141` | 书面豁免（No runnable example） |
| `platform_qemu_virt::gic::disable_spi` | `crates/platform-qemu-virt/src/gic.rs:184` | 书面豁免（No runnable example） |
| `platform_qemu_virt::gic::ack` | `crates/platform-qemu-virt/src/gic.rs:211` | 书面豁免（No runnable example） |
| `platform_qemu_virt::gic::eoi` | `crates/platform-qemu-virt/src/gic.rs:228` | 书面豁免（No runnable example） |
| `platform_qemu_virt::semihosting_exit` | `crates/platform-qemu-virt/src/lib.rs:526` | 书面豁免（No runnable example） |
| `platform_qemu_virt::murus_early_abort` | `crates/platform-qemu-virt/src/main.rs:35` | 书面豁免（No runnable example） |
| `platform_qemu_virt::murus_platform_run` | `crates/platform-qemu-virt/src/main.rs:55` | 书面豁免（No runnable example） |
| `platform_qemu_virt::timer::init` | `crates/platform-qemu-virt/src/timer.rs:9` | 书面豁免（No runnable example） |
| `platform_qemu_virt::timer::reload` | `crates/platform-qemu-virt/src/timer.rs:26` | 书面豁免（No runnable example） |
| `platform_qemu_virt::timer::read_cntpct` | `crates/platform-qemu-virt/src/timer.rs:61` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::init` | `crates/platform-qemu-virt/src/uart.rs:62` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::init_at` | `crates/platform-qemu-virt/src/uart.rs:87` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::putc` | `crates/platform-qemu-virt/src/uart.rs:104` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::vm_putc` | `crates/platform-qemu-virt/src/uart.rs:140` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::putc_at` | `crates/platform-qemu-virt/src/uart.rs:311` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::puts` | `crates/platform-qemu-virt/src/uart.rs:341` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::vm_puts` | `crates/platform-qemu-virt/src/uart.rs:351` | 书面豁免（No runnable example） |
| `platform_qemu_virt::uart::puts_at` | `crates/platform-qemu-virt/src/uart.rs:360` | 书面豁免（No runnable example） |
