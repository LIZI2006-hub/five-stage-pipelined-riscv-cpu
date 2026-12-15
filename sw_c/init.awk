# ROM has no data port. Let GNU as assemble stores for the linked RAM image.
BEGIN { print ".section .ram_init,\"ax\",@progbits\n.globl init_ram\ninit_ram:" }
{
    offset = 4*(NR-1)
    if (offset % 2048 == 0) print "la t0, __ram_base+" offset
    if (NR == 1 || $1 != last) print "li t1, " $1
    last = $1
    print "sw t1, " (offset % 2048) "(t0)"
}
END { print "ret" }
