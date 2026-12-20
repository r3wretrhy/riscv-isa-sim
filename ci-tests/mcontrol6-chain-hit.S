# Verify that when a chain of mcontrol6 triggers fires, only the final trigger
# in the chain gets its hit bit set.
#define MCONTROL6_TYPE  (6 << (__riscv_xlen - 4))
#define MCONTROL6_HIT1  (1 << 25)
#define MCONTROL6_HIT0  (1 << 22)
#define MCONTROL6_HIT   (MCONTROL6_HIT1 | MCONTROL6_HIT0)
#define MCONTROL6_CHAIN (1 << 11)
#define MCONTROL6_GE    (2 << 7)
#define MCONTROL6_S     (1 << 4)
#define MCONTROL6_EXEC  (1 << 2)

  .section .text.init
  .globl _start
_start:
  li t0, -1
  csrw pmpaddr0, t0
  li t0, 0x1f
  csrw pmpcfg0, t0

  lla t0, mhandler
  csrw mtvec, t0

  # Trigger 0: execute, match=0 (equal), s=1, chain=1
  csrw tselect, x0
  lla t0, target
  csrw tdata2, t0
  li t0, MCONTROL6_TYPE | MCONTROL6_CHAIN | MCONTROL6_S | MCONTROL6_EXEC
  csrw tdata1, t0

  # Trigger 1: execute, match=2 (>=), s=1, chain=0
  li t0, 1
  csrw tselect, t0
  lla t0, target
  csrw tdata2, t0
  li t0, MCONTROL6_TYPE | MCONTROL6_GE | MCONTROL6_S | MCONTROL6_EXEC
  csrw tdata1, t0

  # mret to S-mode
  li t0, 3 << 11
  csrc mstatus, t0
  li t0, 1 << 11
  csrs mstatus, t0
  lla t0, smode
  csrw mepc, t0
  mret

smode:
  nop
target:
  nop
  ecall

  .balign 4
mhandler:
  csrr a0, mcause
  li t0, 3
  bne a0, t0, fail_cause

  # Trigger 0 matched as part of the chain but did not fire: hit must be 0.
  csrw tselect, x0
  csrr a1, tdata1
  li t0, MCONTROL6_HIT
  and t1, a1, t0
  bnez t1, fail_trig0

  # Trigger 1 is the final trigger in the chain and fired: hit0=1, hit1=0.
  li t0, 1
  csrw tselect, t0
  csrr a2, tdata1
  li t0, MCONTROL6_HIT
  and t1, a2, t0
  li t2, MCONTROL6_HIT0
  bne t1, t2, fail_trig1

  li t1, 1
  j exit

fail_cause:
  li t1, 3
  j exit
fail_trig0:
  li t1, 5
  j exit
fail_trig1:
  li t1, 7
exit:
  lla t0, tohost
  sw t1, 0(t0)
1:
  j 1b

.section .tohost,"aw",@progbits
.globl tohost
tohost:
  .dword 0
.globl fromhost
fromhost:
  .dword 0
