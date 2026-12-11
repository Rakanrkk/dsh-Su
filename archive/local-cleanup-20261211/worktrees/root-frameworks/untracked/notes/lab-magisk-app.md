
## 5580 host-exit cycle (2026-11-03, UTC+8)

Target: dsh-su-lab-magisk2.service, AVD dsh-su-root-api36, package io.github.rakanrkk.dsh_su VC 11031041, base.apk sha256 e7b77e663e57f4b6f97902662049d3154fb26449f62dad54cd03b48811ba3fc5. App UID 10152 confirmed via dumpsys; Magisk policy table has uid=10152|policy=2 (allow). /debug_ramdisk tmpfs mounts healthy. No install/clear/uninstall performed; userdata/cache untouched.

Four host exit events of the transient unit dsh-su-lab-magisk2.service, all from the same unit and same emulator build (SDK 37.2.13-16740729, qemu-system-x86_64-headless):

1. Pre-existing failure at 12:13:03 CST, PID 488089, exit 139 (SIGSEGV), renderer flags: -gpu swiftshader -feature absent (script had no -feature flag), CPU time 54min33s, mem peak 3.4G. Duration 7h30m before exit.
2. Start 12:15:18 CST, PID 1109857/1109859, exit 139 at 12:27:00 CST, duration 11min42s, renderer flags: -gpu swiftshader -feature -Vulkan -skin 720x1280 -memory 2560 -cores 2 -no-snapshot-load -writable-system. CPU time 7min5s.
3. Start 12:28:05 CST, PID 1118349/1118351, exit 132 (SIGILL) at 12:29:14 CST, duration 1min08s, renderer flags: -gpu swangle -feature -Vulkan -skin 720x1280 -memory 2560 -cores 2 -no-snapshot-load -writable-system -no-metrics. CPU 1min30s.
4. Start 12:30:00 CST, PID 1122210/1122212, exit 139 at 12:35:07 CST, duration 2min19s, renderer flags: -gpu swiftshader_indirect -feature -Vulkan -skin 720x1280 -dpi-device 240 -memory 1536 -cores 2 -no-snapshot-load -writable-system -no-metrics (wait, this was swiftshader, not swiftshader_indirect; correcting: event 4 used -gpu swiftshader with same other flags as 5584). CPU 6min13s.

Event 4 correction: actual cmdline was -gpu swiftshader (same flag as 5584), not swiftshader_indirect. A later restart attempt at 12:35:xx switched to swiftshader_indirect and is currently active/pending; unit was stopped before boot completed, no 5th crash.

Correlation (not causation): crash 2 happened after App was in Main idle for ~7 min; crash 4 happened after App reached Main and Start engine was tapped; App reachability and tap sequence varied across events. App process reached Main successfully twice (PID 2525 on event 2 boot, PID 1905 on event 4 boot). Engine never started, no runc spawn observed, no 3080 listener. Magisk policy grant confirmed by sqlite query via root shell each boot. RootStarter uses libsu default "su" lookup in App PATH which is ENOENT on this image (Magisk su only at /debug_ramdisk/su); root-shell syntax su 0 works, su -c does not (invalid uid/gid -c).

Current state at note time: unit stopped (reset-failed + stop issued), no emulator-5580 process running. Backups of each pre-change start-magisk-inner.sh preserved under /home/rakan/dev/avd/lab-state/backups/magisk5580-20261103T{121448,121518,121550,122805,123000,123248} (timestamps approximate).

## 5580 SIGILL capture (2026-11-03 13:24)

GDB attach (root, yama ptrace_scope temporarily lowered to 0, then restored to 1) with handle SIGILL stop nopass intercepted before crashpad. Signal: SIGILL, thread "RenderThread" (LWP 1166028, Thread 212), PC runtime 0x70a6397c3bed in libgfxstream_backend.so (37.2.12 side-loaded tree).

Callee stack (frame-args none):
0 0x70a6397c3bed (unresolved, in libgfxstream_backend.so)
1 0x70a639739d89 gfxstream::gles2_decoder_context_t::decode(...) return address
2 0x70a6395207b5 gfxstream::host::RenderThread::main()
3 0x70a639ec389f gfxstream::base::Thread::thread_main()
4-5 libc start_thread/clone

This capture is the only GDB-verified instance. All other host-exit records are wrapper exit codes and do not independently confirm signal identity.

## 5580 UD2 determination (2026-11-03 13:35, corrected 13:58)

Load bias derived independently from exported gfxstream::base::Thread::thread_main symbol range ec3850..ec38d6 and runtime return 0x70a639ec389f: unique 4KiB-aligned load bias = 0x70a639000000. PC vaddr = 0x7c3bed, byte sequence 0f 0b = UD2 (explicit trap). File offset = 0x7c2bed (PT_LOAD vaddr-offset delta = 0x1000). ELF build-id 46e8d25847673eedfdd39a83d11f286d3ae38a21, SHA256 56be2b2c9db645d8277893cc7919b16f2862d72f6b98831ac60f334ef08c6d32.

Call-site correction: vaddr 0x739d83 bytes ff 95 60 0a 00 00 are a 6-byte indirect call (*0xa60(%rbp)), return address 0x739d89 (gfxstream::base::endTrace() call follows). The trap is inside the callee, not after return-to-decode.

Real function unwind extent for the PC: 0x7c3980..0x7c3bf4. Nearest rodata reference: glInvalidateFramebuffer. Earlier attribution to initDispatchByName (actual range 0x740d20..0x742f5b) was wrong and is retracted.

Three concrete UD2 paths exist in this function:
- 0x7c39a1: mov %ebx,%esi path reaches UD2
- 0x7c3a57 test %ebx / 0x7c3a59 je UD2 (count==0 path)
- 0x7c3af8: index >= length path also reaches UD2

The GDB log did not capture EBX/RCX/R14 at signal time, so which specific path fired in this instance cannot be determined from available evidence. CFI, compiler-semantics, and renderer-causality hypotheses cannot be ruled out with current data.

Semantics kept: SIGILL is an explicit UD2 trap at module vaddr 0x7c3bed in libgfxstream_backend.so 37.2.12 (build-id 46e8d258...ae38a21). It reproduces across all tested renderer backends and across SDK 37.2.13/37.2.12, and is shared infrastructure with other DSH targets seeing the same signature.

Cleanup facts: ptrace_scope restored to 1 (original value, matches /etc/sysctl.d/10-ptrace.conf). Temporary dumpwatch and gdb helper scripts removed. gdb binary kept at /tmp/gdb-root; raw GDB log kept at /tmp/gdb-catch2.log for reference.

## Release VC11031050 input test (2026-11-03 13:52)

Installed /home/rakan/projects/dsh-Su-worktrees/root-launch/app/build/lab-artifacts/dsh-su-x64release-vc11031050-4eecd761cef516dcd5c3983dc5ef8f605289b0db4b1c7cf749e86366554b5a3a.apk (file SHA256 4eecd761cef516dcd5c3983dc5ef8f605289b0db4b1c7cf749e86366554b5a3a; signing cert SHA256 d50d7e0ee50acd5f012829a8d7e7d187402facfb770ebb0e7f04754b6fb64dc4 v2/v3) on 5580 via --no-streaming after uninstalling old debug-signature package. New versionName 1.0.9-internal.1, on-device base.apk hash matches the file.

App was launched via am start LauncherMist. Host unit dsh-su-lab-magisk2.service exited with raw wrapper exit code 132 at 13:52:55 CST, duration 1min19s, PID 1181656/1181658, SDK 37.2.12 + lavapipe flags. No GDB capture was taken for this run, so the signal identity for this specific event is not independently verified; it is recorded as raw exit 132 with timing adjacent to App launch. RootReady/UID re-check was not reached.

Magisk policy table still listed uid=10152 policy=2 (allow) from before; release install may have received a different UID - not verified.

## Debugmeta VC11031051 ImpellerOff attempt (2026-11-03 14:02-14:18)

Installed dsh-su-x64-debug-impeller-off-vc11031051-c4145c448906f9e86fcc467e2b7909016e74e0074230d8ffce140bef5feb8ad3.apk (SHA256 c4145c448906f9e86fcc467e2b7909016e74e0074230d8ffce140bef5feb8ad3, debug cert abecaedc...b72026, merged EnableImpeller=false, source 9da1ca66) on 5580 after uninstalling release. New UID 10154, Magisk policy INSERT 10154=2 (allow) confirmed via magisk.db query. On-device base.apk hash matches file. Flutter engine logcat confirms Impeller opt-out effective (shell.cc(528) opt-out deprecation warning), Skia fallback active, kernel_blob extracted cleanly.

Onboarding flow completed through appearance (Step 2/4 default), permissions (Step 3/4 skipped, file access Allow granted), DeepSeek setup (Step 4/4 Set up later), Main reached with Stopped + Start engine. Host unit dsh-su-lab-magisk2.service remained active throughout (SDK 37.2.12 + lavapipe). App PID 2146 stable.

Start engine tapped at 14:14:39: runc execute granted (x2), DshService started as FGS uid 10154, NotificationService attempted to post notification tagged 3080. Magisk libbusybox daemon (PID 2459, UID 0, from com.topjohnwu.magisk path) present. However: no 3080 listener, no runc/node standalone process, no DSH is listening log, no explicit RootError tag. App owns 127.0.0.1:44219 LISTEN fd 108 (App-internal IPC/Flutter port, not DSH engine).

After 3.5 minutes no RootReady. Diagnosis: libsu default `su` lookup in App PATH fails on this Magisk image because su binary only exists at /debug_ramdisk/su and is not in PATH; this is the known production compatibility gap noted earlier. Silent failure - no explicit logcat RootError message captured. RootReady NOT reached.

Status: failed unit preserved, App process alive, waiting on next candidate (Std result / libsu compat patch / upstream fix). No renderer/SDK permutation performed this round.

## Debugmeta no-root-shell concrete error (2026-11-03 14:20)

Fresh Main after force-stop (PID 3403, same UID 10154, policy 10154=2 allow). Read App-internal log via run-as (debuggable build, read-only use): files/runtime/logs/dsh.log shows runtime unpack/install/sync/activate all succeeded ("runtime ready in 14s"), resolv.conf written. Both launch paths (root-chroot and runc-mountns) fail with the exact error string:
- "runc bind failed: no root shell"
- "runc exited with code -1"
- "start failed: no root shell"
- "root stop not confirmed; su exit -1"

This is the App-level concrete error, not an inference: libsu cannot spawn a su shell in the App domain. Confirms the earlier compatibility gap diagnosis. Magisk policy is allow; su binary is at /debug_ramdisk/su only (not in App PATH); App libsu default lookup fails silently at shell-creation level before any runc invocation. Repeated across multiple start attempts within same session. No further source/RPC attempts made this round, waiting on RootStarter fallback or libsu compat patch.

## root_access gate check and fix (2026-11-03 14:25)

Read Magisk 31.1 settings via magisk.db: only key was bootloop=0; root_access field was absent (Magisk default not persisted). Wrote root_access=3 (Apps+ADB both) via su sqlite. policies unchanged (uid 10154 policy 2). Restarted App freshMain (new PID 3601), tapped Start engine. App dsh.log still shows identical error:
- launch method: root-chroot then runc-mountns
- runc bind failed: no root shell
- runc exited with code -1
- start failed: no root shell
- root stop not confirmed; su exit -1

Confirmed root_access gate is NOT the blocker: Magisk daemon still works from shell (su 0 id succeeds). App-domain libsu still cannot obtain root shell. Must use libsu explicit absolute candidate (/debug_ramdisk/su) or RootStarter fallback to resolve.
