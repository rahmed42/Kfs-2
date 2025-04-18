.section .gdt, "a"
.align 8
.global gdt_start
.global gdt_end
.global gdt_descriptor

# Global Descriptor Table
/* 
    Source https://wiki.osdev.org/Global_Descriptor_Table#Table
    * Each entry in the table read in little endian have this structure :
    - Base: 
        A 32-bit value containing the linear address where the segment begins.
    
    - Limit: 
        A 20-bit value, tells the maximum addressable unit, either in 1 byte units, 
        or in 4KiB pages. Hence, if you choose page granularity and set the Limit value 
        to 0xFFFFF the segment will span the full 4 GiB address space in 32-bit mode.
    
    - Access Byte :
        7 	6 	5 	4 	3 	2 	1 	0
        P 	 DPL 	S 	E   DC 	RW 	A

    P: Present bit. Allows an entry to refer to a valid segment. 
        Must be set (1) for any valid segment.
    DPL: Descriptor privilege level field. Contains the CPU Privilege level of the segment. 
        0 = highest privilege (kernel), 3 = lowest privilege (user applications).
    S: Descriptor type bit. 
        If clear (0) the descriptor defines a system segment (eg. a Task State Segment). 
        If set (1) it defines a code or data segment.
    E: Executable bit. 
        If clear (0) the descriptor defines a data segment. 
        If set (1) it defines a code segment which can be executed from.
    DC: Direction bit/Conforming bit.
        For data selectors: Direction bit. 
            If clear (0) the segment grows up. 
            If set (1) the segment grows down, 
            ie. the Offset has to be greater than the Limit.
        For code selectors: Conforming bit.
            If clear (0) code in this segment can only be executed from the ring set in DPL.
            If set (1) code in this segment can be executed from an equal or lower privilege level. 
            For example, code in ring 3 can far-jump to conforming code in a ring 2 segment. 
            The DPL field represent the highest privilege level that is allowed to execute the segment. 
            For example, code in ring 0 cannot far-jump to a conforming code segment where DPL is 2, while code in ring 2 and 3 can. 
            Note that the privilege level remains the same, ie. a far-jump from ring 3 to a segment with a DPL of 2 remains in ring 3 after the jump.
    RW: Readable bit/Writable bit.
        For code segments: Readable bit. 
            If clear (0), read access for this segment is not allowed. 
                If set (1) read access is allowed. Write access is never allowed for code segments.
        For data segments: Writeable bit. 
            If clear (0), write access for this segment is not allowed. 
            If set (1) write access is allowed. Read access is always allowed for data segments.
    A: Accessed bit. The CPU will set it when the segment is accessed unless set to 1 in advance. 
        This means that in case the GDT descriptor is stored in read only pages and this bit is set to 0, 
        the CPU trying to set this bit will trigger a page fault. Best left set to 1 unless otherwise needed.
    
    - Flags :
        3 	2 	1 	0
        G 	DB 	L 	Reserved 

        G: Granularity flag, indicates the size the Limit value is scaled by. If clear (0), the Limit is in 1 Byte blocks (byte granularity). If set (1), the Limit is in 4 KiB blocks (page granularity).
        DB: Size flag. If clear (0), the descriptor defines a 16-bit protected mode segment. If set (1) it defines a 32-bit protected mode segment. A GDT can have both 16-bit and 32-bit selectors at once.
        L: Long-mode code flag. If set (1), the descriptor defines a 64-bit code segment. When set, DB should always be clear. For any other type of segment (other code types or any data segment), it should be clear (0).
*/

gdt_start:
    # Null Descriptor
    .long 0x00000000
    .long 0x00000000

    # Kernel Code Segment
    .word 0xFFFFF   # Limit (0:15) : Full 4GB - 5 bytes
    .word 0x0000    # Base (16:31) : Beginning of memory on 32-bit
    .byte 0x00      # Base (32:39) : Base for Kernel Code Segment 
    .byte 0x9A      # Access (40:47) : 0x9A/10011010 = kernel, code, executed from, ring 0, readable, read only
    .byte 0xCF      # Flags + Limit (48:51 + 52:55) : Read/Write, Expand Down
    .byte 0x00      # Base (56:63) : Base for Kernel Code Segment

    # Kernel Data Segment
    .word 0xFFFFF   # Limit (0:15) : Full 4GB - 5 bytes
    .word 0x0000    # Base (16:31) : Beginning of memory on 32-bit
    .byte 0x00      # Base (32:39) : Base for Kernel Data Segment
    .byte 0x92      # Access (40:47) : 0x92/10010010 = kernel, data, not executable, ring 0, readable, read/write
    .byte 0xCF      # Flags + Limit (48:51 + 52:55) : Read/Write, Expand Down
    .byte 0x00      # Base (56:63) : Base for Kernel Data Segment

    # Kernel Stack Segment
    .word 0xFFFFF   # Limit (0:15) : Full 4GB - 5 bytes
    .word 0x0000    # Base (16:31) : Beginning of memory on 32-bit
    .byte 0x00      # Base (32:39) : Base for Kernel Stack Segment
    .byte 0x92      # Access (40:47) : 0x92/10010010 = kernel, data, not executable, ring 0, readable, read/write
    .byte 0xCF      # Flags + Limit (48:51 + 52:55) : Read/Write, Expand Down
    .byte 0x00      # Base (56:63) : Base for Kernel Stack Segment

    # User Code Segment
    .word 0xFFFFF   # Limit (0:15) : Full 4GB - 5 bytes
    .word 0x0000    # Base (16:31) : Beginning of memory on 32-bit
    .byte 0x00      # Base (32:39) : Base for User Code Segment
    .byte 0xFA      # Access (40:47) : 0xFA/11111010 = user, code, executed from, ring 3, readable, read only
    .byte 0xCF      # Flags + Limit (48:51 + 52:55) : Read/Write, Expand Down
    .byte 0x00      # Base (56:63) : Base for User Code Segment

    # User Data Segment
    .word 0xFFFFF   # Limit (0:15) : Full 4GB - 5 bytes
    .word 0x0000    # Base (16:31) : Beginning of memory on 32-bit
    .byte 0x00      # Base (32:39) : Base for User Data Segment
    .byte 0xF2      # Access (40:47) : 0xF2/11110010 = user, data, not executable, ring 3, readable, read/write
    .byte 0xCF      # Flags + Limit (48:51 + 52:55) : Read/Write, Expand Down
    .byte 0x00      # Base (56:63) : Base for User Data Segment

    # User Stack Segment
    .word 0xFFFFF   # Limit (0:15) : Full 4GB - 5 bytes
    .word 0x0000    # Base (16:31) : Beginning of memory on 32-bit
    .byte 0x00      # Base (32:39) : Base for User Stack Segment
    .byte 0xFC      # Access (40:47) : 0xF2/11110110 = user, data, not executable, ring 3, readable, read/write, with directionnal bit
    .byte 0xCF      # Flags + Limit (48:51 + 52:55) : Read/Write, Expand Down
    .byte 0x00      # Base (56:63) : Base for User Stack Segment
gdt_end:

gdt_descriptor:
    .word gdt_end - gdt_start - 1   # Limit (size minus 1) : Size of the GDT
    .long 0x00000800                # Base address (where our GDT is) : Address of the GDT in memory
