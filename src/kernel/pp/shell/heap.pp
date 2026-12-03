func penux_shell_heap :: () -> void {
    // Get total heap.
    let heap_start_addr :: ptr[const void] = get_heap_start_addr();
    let heap_end_addr :: ptr[const void] = get_heap_end_addr();
    let heap_size :: usize = heap_end_addr as usize - heap_start_addr as usize;

    kprint_string("Heap Addr: ");
    kprint_pointer(heap_start_addr);
    kprint_putchar('\n');

    kprint_string("Heap size: ");
    kprint_write_uint(heap_size as uint32, 10);
    kprint_string(" bytes\n");
}
