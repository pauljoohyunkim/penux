func penux_shell_heap :: () -> void {
    // Get total heap.
    let heap_start_addr :: ptr[void] = get_heap_start_addr();
    let heap_end_addr :: ptr[void] = get_heap_end_addr();
    let heap_size :: usize = heap_end_addr as usize - heap_start_addr as usize;

    // Head for navigating heap
    let heap_head :: ptr[void] = heap_start_addr;

    let heap_used :: usize = 0uz;
    while (heap_head as usize < heap_end_addr as usize) {
        let heap_header :: HeapBlockHeader = get_heap_header(heap_head);
        heap_used += HEAP_BLOCK_HEADER_SIZE as usize;
        if (!heap_header.is_free) {
            heap_used += heap_header.size as usize;
        }
        heap_head = heap_header.next;
    }

    kprint_string("Heap Addr: ");
    kprint_pointer(heap_start_addr as ptr[const void]);
    kprint_putchar('\n');

    kprint_string("Heap size: ");
    kprint_write_uint(heap_size as uint32, 10);
    kprint_string(" bytes\n");

    kprint_string("Heap usage: ");
    kprint_write_uint(heap_used as uint32, 10);
    kprint_string(" bytes\n");
}
