#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/* This tutorial will only work for the 32-bit ix86 targets. */
#if !defined(__i386__)
#error "This tutorial needs to be compiled with a ix86-elf compiler"
#endif

/* Globals */
static const size_t VGA_WIDTH = 80;
static const size_t VGA_HEIGHT = 25;

size_t terminal_row;
size_t terminal_column;
uint8_t terminal_color;
uint16_t *terminal_buffer;

/* Hardware text mode color constants. */
enum vga_color
{
	VGA_COLOR_BLACK = 0,
	VGA_COLOR_BLUE = 1,
	VGA_COLOR_GREEN = 2,
	VGA_COLOR_CYAN = 3,
	VGA_COLOR_RED = 4,
	VGA_COLOR_MAGENTA = 5,
	VGA_COLOR_BROWN = 6,
	VGA_COLOR_LIGHT_GREY = 7,
	VGA_COLOR_DARK_GREY = 8,
	VGA_COLOR_LIGHT_BLUE = 9,
	VGA_COLOR_LIGHT_GREEN = 10,
	VGA_COLOR_LIGHT_CYAN = 11,
	VGA_COLOR_LIGHT_RED = 12,
	VGA_COLOR_LIGHT_MAGENTA = 13,
	VGA_COLOR_LIGHT_BROWN = 14,
	VGA_COLOR_WHITE = 15,
};

/* Static functions */
static inline uint8_t vga_entry_color(enum vga_color fg, enum vga_color bg)
{
	return fg | bg << 4;
}

static inline uint16_t vga_entry(unsigned char uc, uint8_t color)
{
	return (uint16_t)uc | (uint16_t)color << 8;
}

static size_t strlen(const char *str)
{
	size_t len = 0;
	while (str[len])
		len++;
	return len;
}

static void terminal_initialize(void)
{
	terminal_row = 0;
	terminal_column = 0;
	terminal_color = vga_entry_color(VGA_COLOR_LIGHT_GREY, VGA_COLOR_BLACK);
	terminal_buffer = (uint16_t *)0xB8000;
	for (size_t y = 0; y < VGA_HEIGHT; y++)
	{
		for (size_t x = 0; x < VGA_WIDTH; x++)
		{
			const size_t index = y * VGA_WIDTH + x;
			terminal_buffer[index] = vga_entry(' ', terminal_color);
		}
	}
}

static void terminal_setcolor(uint8_t color)
{
	terminal_color = color;
}

static void terminal_putentryat(char c, uint8_t color, size_t x, size_t y)
{
	const size_t index = y * VGA_WIDTH + x;
	terminal_buffer[index] = vga_entry(c, color);
}

static void terminal_putchar(char c)
{
	/* Add a carriage return */
	if (c == '\n')
	{
		terminal_column = 0;
		if (++terminal_row == VGA_HEIGHT)
			terminal_row = 0;
		return;
	}

	terminal_putentryat(c, terminal_color, terminal_column, terminal_row);
	if (++terminal_column == VGA_WIDTH)
	{
		terminal_column = 0;
		if (++terminal_row == VGA_HEIGHT)
			terminal_row = 0;
	}
}

static void terminal_write(const char *data, size_t size)
{
	for (size_t i = 0; i < size; i++)
		terminal_putchar(data[i]);
}

static void terminal_writestring(const char *data)
{
	terminal_write(data, strlen(data));
}

static void ft_putnbr_hex(uint32_t nbr, int depth)
{
    char *base = "0123456789ABCDEF";

    if (depth > 0)
		ft_putnbr_hex(nbr >> 4, depth - 1);
    terminal_putchar(base[nbr & 0xF]);
}

static void ft_put_word_hex(uint32_t nbr)
{
    ft_putnbr_hex(nbr, 7);
}

static void print_reg(char *prompt, uint16_t reg) {

    terminal_writestring(prompt);
    terminal_writestring(" = 0x");
    ft_put_word_hex(reg);
    terminal_putchar('\n');
}

static void print_segment_registers() {
    uint16_t cs, ds, es, fs, gs, ss;

    // Récupérer les valeurs des registres de segment
    asm volatile ("mov %%cs, %0" : "=r"(cs));
    asm volatile ("mov %%ds, %0" : "=r"(ds));
    asm volatile ("mov %%es, %0" : "=r"(es));
    asm volatile ("mov %%fs, %0" : "=r"(fs));
    asm volatile ("mov %%gs, %0" : "=r"(gs));
    asm volatile ("mov %%ss, %0" : "=r"(ss));

    // Afficher les valeurs (adapter selon ton système d'affichage)
    print_reg("CS", cs);
    print_reg("DS", ds);
    print_reg("ES", es);
    print_reg("FS", fs);
    print_reg("GS", gs);
    print_reg("SS", ss);
}

static void printk_stack(uint32_t depth)
{
	uint32_t *esp;

	/* Get the current stack pointer */
	asm volatile("movl %%esp, %0" : "=r"(esp));

	/* Print the stack trace */
	terminal_writestring("Kernel stack print aligned in 32 bits:\n");

	for (uint32_t i = 0; i < depth; i++)
	{
		terminal_writestring("  [0x");
		ft_put_word_hex((uint32_t)&esp[i]);
		terminal_writestring("] = 0x");
		ft_put_word_hex(esp[i]);
		terminal_putchar('\n');
	}
	terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_CYAN, VGA_COLOR_BLACK));
	terminal_writestring("-------------------\n");
}


/* Main function */
void kernel_main(void)
{
	/* Initialize terminal interface */
	terminal_initialize();

	/* Change Color and print string */
	terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_BLUE, VGA_COLOR_BLACK));
	terminal_writestring("KFS-2 : 42Nice\n");

#ifdef KERNEL_DEBUG
	/* Add dummy data in stack in volatile variable to avoid optimization and see it's position */
    volatile uint32_t dummy_data = 0xDEADBEEF;
    (void)dummy_data;

	/* Print stack trace in other color */
	terminal_setcolor(vga_entry_color(VGA_COLOR_GREEN, VGA_COLOR_BLACK));
	printk_stack(10);
	
	/* Print segment registers */
	terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_GREY, VGA_COLOR_BLACK));
	terminal_writestring("Kernel segment registers print:\n");
	print_segment_registers();
#endif

}

