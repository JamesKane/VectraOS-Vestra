/* SPDX-License-Identifier: BSD-2-Clause */
/* A static position-independent image (M00-1 §3.3): code, constants, data. */
ENTRY(_start)
PHDRS
{
    text PT_LOAD FLAGS(5);
    rodata PT_LOAD FLAGS(4);
    data PT_LOAD FLAGS(6);
    dynamic PT_DYNAMIC FLAGS(6);
}
SECTIONS
{
    . = 0;
    __vestra_image_start = .;
    .text : { KEEP(*(.text.boot)) *(.text .text.*) } :text

    . = ALIGN(4096);
    __text_end = .;
    .rodata : { *(.rodata .rodata.*) } :rodata
    .rela.dyn : { __vestra_rela_start = .; *(.rela.dyn .rela.*) __vestra_rela_end = .; } :rodata

    . = ALIGN(4096);
    __data_start = .;
    .data : { *(.data.rel.ro .data.rel.ro.*) *(.data .data.*) *(.got) *(.got.plt) } :data
    .dynamic : { *(.dynamic) } :data :dynamic
    .bss : { *(.bss .bss.*) *(COMMON) } :data
    . = ALIGN(4096);
    __image_end = .;
}
