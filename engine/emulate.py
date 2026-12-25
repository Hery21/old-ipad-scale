#!/usr/bin/env python3
"""Run the crypto self-test of the finished armv7 program on an emulated CPU, on this PC.

It is the same machine code the iPad gets, so this finds broken assembly and wrong calling conventions before any
device does. It is not iOS: only the few system functions the self-test uses are imitated.
Needs `pip install unicorn`. Usage: emulate.py [out/scale-probe]
"""
import os
import struct
import sys

import unicorn
from unicorn import arm_const as arm

STACK, HEAP, TRAPS, TLS = 0x70000000, 0x50000000, 0x60000000, 0x6F000000
SIZE = 0x4000000


class Program:
    def __init__(self, path):
        self.data = data = open(path, "rb").read()
        magic, _, _, _, count = struct.unpack_from("<5I", data)
        assert magic == 0xFEEDFACE, "not a thin 32-bit Mach-O"
        self.cpu = unicorn.Uc(unicorn.UC_ARCH_ARM, unicorn.UC_MODE_ARM)
        self.cpu.ctl_set_cpu_model(arm.UC_CPU_ARM_CORTEX_A9)
        self.names, self.symbols, sections = [], {}, []
        at = 28
        for _ in range(count):
            command, size = struct.unpack_from("<2I", data, at)
            if command == 1:  # LC_SEGMENT
                address, length, offset, in_file, _, _, n, _ = struct.unpack_from("<8I", data, at + 24)
                if in_file:
                    self.cpu.mem_map(address, (length + 0xFFF) & ~0xFFF)
                    self.cpu.mem_write(address, data[offset:offset + in_file])
                sections += [struct.unpack_from("<16s16s9I", data, at + 56 + 68 * i) for i in range(n)]
            elif command == 2:  # LC_SYMTAB
                symbols, total, strings, _ = struct.unpack_from("<4I", data, at + 8)
                for i in range(total):
                    name, kind, _, description, value = struct.unpack_from("<IBBHI", data, symbols + 12 * i)
                    name = data[strings + name:data.index(b"\0", strings + name)].decode()
                    self.names.append(name)
                    if kind & 0x0E:
                        self.symbols[name] = value | (description >> 3 & 1)  # Thumb code has the lowest bit set
            elif command == 11:  # LC_DYSYMTAB
                indirect = struct.unpack_from("<I", data, at + 56)[0]
            at += size
        for base, length in ((STACK, SIZE), (HEAP, SIZE), (TRAPS, 0x10000), (TLS, 0x1000)):
            self.cpu.mem_map(base, length)
        self.traps, self.heap = {}, HEAP
        for section in sections:
            address, length, flags, first = section[2], section[3], section[8], section[9]
            if flags & 0xFF in (6, 7):  # pointers to imported functions
                for i in range(length // 4):
                    entry = struct.unpack_from("<I", data, indirect + 4 * (first + i))[0]
                    if entry < 0x40000000 and self.names[entry] not in self.symbols:
                        trap = TRAPS + 4 * len(self.traps)
                        self.traps[trap] = self.names[entry]
                        self.cpu.mem_write(address + 4 * i, struct.pack("<I", trap))
        self.cpu.mem_write(TRAPS, struct.pack("<I", 0xE12FFF1E) * 0x4000)  # bx lr
        self.cpu.hook_add(unicorn.UC_HOOK_CODE, self.imported, begin=TRAPS, end=TRAPS + 0xFFFF)
        self.used = set()
        self.fast = set()  # ring's NEON functions that ran
        for name, value in self.symbols.items():
            if "ring_core" in name and ("neon" in name or "vpaes" in name):
                enter = lambda *a: self.fast.add(a[-1].split("__", 1)[1])
                self.cpu.hook_add(unicorn.UC_HOOK_CODE, enter, name, value & ~1, value & ~1)

    def imported(self, cpu, address, _size, _):
        name = self.traps.get(address)
        if name is None:
            return
        self.used.add(name)
        a, b, c = (cpu.reg_read(r) for r in (arm.UC_ARM_REG_R0, arm.UC_ARM_REG_R1, arm.UC_ARM_REG_R2))
        result = a
        if name in ("_memcpy", "_memmove"):
            cpu.mem_write(a, bytes(cpu.mem_read(b, c)))
        elif name == "_memset":
            cpu.mem_write(a, bytes([b & 255]) * c)
        elif name == "_bzero":
            cpu.mem_write(a, bytes(b))
        elif name in ("_memcmp", "_bcmp"):
            x, y = bytes(cpu.mem_read(a, c)), bytes(cpu.mem_read(b, c))
            result = (x > y) - (x < y) & 0xFFFFFFFF
        elif name == "_malloc":
            result = self.allocate(a)
        elif name == "_calloc":
            result = self.allocate(a * b)
        elif name == "_realloc":
            result = self.allocate(b)
            cpu.mem_write(result, bytes(cpu.mem_read(a, b)))
        elif name == "_posix_memalign":
            cpu.mem_write(a, struct.pack("<I", self.allocate(c, b)))
            result = 0
        elif name in ("_free", "__Unwind_SjLj_Register", "__Unwind_SjLj_Unregister"):  # nothing panics here
            pass
        elif name in ("_CCRandomGenerateBytes", "_getentropy"):
            cpu.mem_write(a, os.urandom(b))
            result = 0
        elif name == "_SecRandomCopyBytes":
            cpu.mem_write(c, os.urandom(b))
            result = 0
        else:
            print(f"the self-test called {name}, which is not imitated")
            cpu.emu_stop()
        # Real functions may destroy these; ours do, to catch code that relies on them.
        for register in (arm.UC_ARM_REG_R1, arm.UC_ARM_REG_R2, arm.UC_ARM_REG_R3, arm.UC_ARM_REG_R9, arm.UC_ARM_REG_R12):
            cpu.reg_write(register, 0xDEADBEEF)
        cpu.reg_write(arm.UC_ARM_REG_R0, result)

    def allocate(self, size, alignment=16):
        self.heap = (self.heap + alignment - 1) & -alignment
        address, self.heap = self.heap, self.heap + size
        assert self.heap < HEAP + SIZE, "out of emulated memory"
        self.cpu.mem_write(address, b"\xA5" * size)
        return address

    def call(self, name):
        cpu, end = self.cpu, TRAPS + 0xF000
        cpu.reg_write(arm.UC_ARM_REG_C1_C0_2, cpu.reg_read(arm.UC_ARM_REG_C1_C0_2) | 0xF << 20)  # allow NEON
        cpu.reg_write(arm.UC_ARM_REG_FPEXC, 1 << 30)
        cpu.reg_write(arm.UC_ARM_REG_SP, STACK + SIZE - 0x1000)
        cpu.reg_write(arm.UC_ARM_REG_LR, end)
        try:
            cpu.emu_start(self.symbols[name], end)
        except unicorn.UcError as error:
            pc = cpu.reg_read(arm.UC_ARM_REG_PC)
            near = max((v & ~1, n) for n, v in self.symbols.items() if v & ~1 <= pc)
            sys.exit(f"{error} at {pc:#x}, near {near[1]} + {pc - near[0]:#x}")
        if cpu.reg_read(arm.UC_ARM_REG_PC) != end:
            sys.exit("stopped early")
        return cpu.reg_read(arm.UC_ARM_REG_R0)


program = Program(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "out/scale-probe"))
failed = program.call("_scale_selftest_crypto")
print("system calls:", *sorted(program.used))
print("fast code:", *sorted(program.fast))
if not {"ChaCha20_ctr32_neon", "openssl_poly1305_neon2_blocks", "gcm_ghash_neon"} <= program.fast:
    sys.exit("FAIL: ring did not use NEON")
print("PASS: every crypto check, on emulated armv7" if failed == 0 else f"FAIL: checks {failed:#b} (see CRYPTO in src/selftest.rs)")
sys.exit(failed != 0)
