func penux_shell_heap :: () -> void {
    // Get total heap.
    let heap_start_addr :: ptr[void] = get_heap_start_addr();
    let heap_end_addr :: ptr[void] = get_heap_end_addr();
    let heap_size :: usize = heap_end_addr as usize - heap_start_addr as usize;

    // Head for navigating heap
    let heap_head :: ptr[void] = heap_start_addr;

    // Using C-string so as not to mess with heap measurement until afterwards.
    let alloc_mem_heading_text :: const [uint8 : 21u] = @"Allocated Memories:\n";
    kprint_cstr(@alloc_mem_heading_text[0uz] as ptr[const uint8]);

    let heap_used :: usize = 0uz;
    while (heap_head as usize < heap_end_addr as usize) {
        let heap_block_size_prepend_text :: const [uint8 : 6u] = @"16 + ";
        let heap_header :: HeapBlockHeader = get_heap_header(heap_head);
        heap_used += HEAP_BLOCK_HEADER_SIZE as usize;
        if (!heap_header.is_free) {
            kprint_pointer((heap_head as uint32 + HEAP_BLOCK_HEADER_SIZE) as ptr[const void]);
            kprint_putchar(' ');
            kprint_cstr(@heap_block_size_prepend_text[0uz]);
            kprint_putchar(' ');
            kprint_write_uint(heap_header.size, 10);
            kprint_putchar('\n');
            heap_used += heap_header.size as usize;
        }
        heap_head = heap_header.next;
    }

    {
        let heap_addr_heading :: const [uint8 : 12u] = @"Heap addr: ";
        kprint_cstr(@heap_addr_heading[0uz]);
        kprint_pointer(heap_start_addr as ptr[const void]);
        kprint_putchar('\n');
    }

    {
        let heap_size_heading :: const [uint8 : 12u] = @"Heap size: ";
        kprint_cstr(@heap_size_heading[0uz]);
        kprint_write_uint(heap_size as uint32, 10);
        kprint_putchar('b');
        kprint_putchar('\n');
    }

    {
        let heap_usage_heading :: const [uint8 : 13u] = @"Heap usage: ";
        kprint_cstr(@heap_usage_heading[0uz]);
        kprint_write_uint(heap_used as uint32, 10);
        kprint_putchar('b');
        kprint_putchar(' ');

        kprint_putchar('(');
        // Compute percentage
        let percentage :: uint32 = ((heap_used as uint64 * 100ul) / (heap_size as uint64)) as uint32;
        kprint_write_uint(percentage, 10);
        kprint_putchar('%');
        kprint_putchar(')');
        kprint_putchar('\n');
    }
}
