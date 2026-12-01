// Currently a simple "bump allocator" (AKA linear allocator, region-based memory management)

// To be set using `set_heap_start_end`
let heap_start :: ptr[void] = 0u as ptr[void];
let heap_end :: ptr[void] = 0u as ptr[void];

//let heap_curr :: ptr[void] = 0u as ptr[void];

// Header
struct HeapBlockHeader {
    prev :: ptr[void];
    next :: ptr[void];
    size :: uint32;
    is_free :: bool;
}

constant HEAP_BLOCK_HEADER_SIZE :: uint32 = 16u;

func set_heap_header :: (header_addr :: ptr[void], header_info :: const HeapBlockHeader) -> void {
    let buf_addr :: ptr[uint32] = header_addr as ptr[uint32];

    buf_addr[0uz] = header_info.prev as uint32;
    buf_addr[1uz] = header_info.next as uint32;
    buf_addr[2uz] = header_info.size as uint32;
    if (header_info.is_free) {
        buf_addr[3uz] = 1u;
    } else {
        buf_addr[3uz] = 0u;
    }
}

func get_heap_header :: (header_addr :: ptr[void]) -> HeapBlockHeader {
    let buf_addr :: ptr[uint32] = header_addr as ptr[uint32];
    let header :: HeapBlockHeader = HeapBlockHeader {
        .prev = buf_addr[0uz] as ptr[void],
        .next = buf_addr[1uz] as ptr[void],
        .size = buf_addr[2uz] as uint32
    };
    if (buf_addr[3uz] == 1u) {
        header.is_free = true;
    } else {
        header.is_free = false;
    }

    return header;
}

func set_heap_start_end :: (start_addr :: ptr[void], end_addr :: ptr[void]) -> void {
    heap_start = start_addr;
    heap_end = end_addr;

    set_heap_header(heap_start, HeapBlockHeader {
        .size = heap_end as uint32 - heap_start as uint32 - HEAP_BLOCK_HEADER_SIZE,
        .is_free = true
    });
}

func kmalloc :: (size :: usize) -> ptr[void] {
    let ret_ptr :: ptr[void] = nullptr[void];

    let head :: uint32 = heap_start as uint32;

    // Walk head looking for block with is_free and size >= aligned_req_size
    while (head < heap_end as uint32) {
        let header_ptr :: ptr[void] = head as ptr[void];
        let header :: HeapBlockHeader = get_heap_header(header_ptr);
        if (header.is_free && header.size >= size as uint32) {
            // Split the block: Write header
            // TODO: Check for out of bounds.
            set_heap_header((head + HEAP_BLOCK_HEADER_SIZE + (size as uint32)) as ptr[void], HeapBlockHeader {
                .prev = header_ptr,
                .size = heap_end as uint32 - 
            });
            
        }
        
    }
    


    //let ret_ptr :: ptr[void] = heap_curr;

    //heap_curr = ((heap_curr as uint32) + (size as uint32)) as ptr[void];

    return ret_ptr;
}

func kfree_all :: () -> void {
    //heap_curr = heap_start;
}
