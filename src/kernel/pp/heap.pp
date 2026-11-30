// Currently a simple "bump allocator" (AKA linear allocator, region-based memory management)

// To be set using `set_heap_start_end`
let heap_start :: ptr[void] = 0u as ptr[void];
let heap_end :: ptr[void] = 0u as ptr[void];

let heap_curr :: ptr[void] = 0u as ptr[void];

func set_heap_start_end :: (start_addr :: ptr[void], end_addr :: ptr[void]) -> void {
    heap_start = start_addr;
    heap_end = end_addr;
    heap_curr = start_addr;
}

func kmalloc :: (size :: usize) -> ptr[void] {
    let ret_ptr :: ptr[void] = heap_curr;

    heap_curr = ((heap_curr as uint32) + (size as uint32)) as ptr[void];

    return ret_ptr;
}

func kfree_all :: () -> void {
    heap_curr = heap_start;
}
