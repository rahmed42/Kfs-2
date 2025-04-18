# Déclaration des variables
CC = /usr/bin/i686-linux-gnu-gcc
AS = /usr/bin/i686-linux-gnu-as

# Kernel trace flag Enabled
KERNEL_TRACE_ENABLE	=	1

ifeq ($(KERNEL_TRACE_ENABLE), 1)
	KERNEL_TRACE	=	-DKERNEL_DEBUG
else
	KERNEL_TRACE	= 
endif

# Set flags
CFLAGS 	= -std=gnu99 -ffreestanding -O2 -Wall -Wextra $(KERNEL_TRACE)
LDFLAGS = -ffreestanding -O2 -nostdlib -nodefaultlibs

# Nom du kernel
KERNEL = myos.bin

# Liste des fichiers objets
OBJS = boot.o kernel.o gdt.o

# Règle par défaut
all: $(KERNEL) iso

# Règle pour compiler les fichiers .c en .o
%.o: %.c
	$(CC) -c $< -o $@ $(CFLAGS)

# Règle pour assembler les fichiers .s en .o
%.o: %.s
	$(AS) $< -o $@

# Règle pour lier les fichiers objets en un kernel
$(KERNEL): $(OBJS)
	$(CC) -T linker.ld -o $@ $(LDFLAGS) $(OBJS) -lgcc
	@echo "Kernel compilation terminée!"

# Règle pour vérifier que le kernel est bien multiboot
check: $(KERNEL)
	@if grub-file --is-x86-multiboot $(KERNEL); then \
		echo "Multiboot confirmé."; \
	else \
		echo "Le fichier n'est pas multiboot."; \
		exit 1; \
	fi

# Règle pour créer une image ISO bootable
iso: $(KERNEL) check
	@mkdir -p isodir/boot/grub
	@cp $(KERNEL) isodir/boot/$(KERNEL)
	@echo 'menuentry "42 Kernel" {\n\tmultiboot /boot/$(KERNEL)\n}' > isodir/boot/grub/grub.cfg
	@grub-mkrescue -o myos.iso isodir
	@echo "Image ISO créée!"

# Règle pour nettoyer le projet
clean:
	rm -f $(OBJS) $(KERNEL) myos.iso
	rm -rf isodir

re:
	rm -f $(OBJS) $(KERNEL) myos.iso
	rm -rf isodir
	@make run

# Règle pour tester le kernel avec QEMU
run: iso
	qemu-system-i386 -cdrom myos.iso

#Installation des sources 
install:
	sudo apt update && sudo apt install -y binutils-i686-linux-gnu gcc-i686-linux-gnu g++-i686-linux-gnu make grub2 xorriso clang-format

# Règle pour tester le kernel directement avec QEMU
run-kernel: $(KERNEL)
	qemu-system-i386 -kernel $(KERNEL)

.PHONY: all check iso clean run run-kernel install re