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

func get_heap_start_addr :: () -> ptr[void] {
    return heap_start;
}

func get_heap_end_addr :: () -> ptr[void] {
    return heap_end;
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
        .prev = nullptr[void],
        .next = heap_end,
        .size = heap_end as uint32 - heap_start as uint32 - HEAP_BLOCK_HEADER_SIZE,
        .is_free = true
    });
}

func kmalloc :: (size :: usize) -> ptr[void] {
    // Align size val
    // This means
    // 10 bytes -> 16 bytes
    // 16 bytes -> 16 bytes
    // 17 bytes -> 32 bytes
    {
        let rem :: usize = size % HEAP_ALIGN;
        if (rem > 0uz) {
            size += (HEAP_ALIGN - rem);
        }
    }
    let head :: uint32 = heap_start as uint32;

    // Walk head looking for block with is_free and size >= aligned_req_size
    while (head < heap_end as uint32) {
        let header_ptr :: ptr[void] = head as ptr[void];
        let header :: HeapBlockHeader = get_heap_header(header_ptr);
        if (header.is_free && header.size >= size as uint32) {
            let payload_addr :: uint32 = head + HEAP_BLOCK_HEADER_SIZE;
            let block_end :: uint32 = payload_addr + header.size;
            let new_header_addr :: uint32 = payload_addr + size as uint32;
            let old_next :: ptr[void] = header.next;

            header.is_free = false;

            // Split only if the leftover can hold another header plus at least
            // one byte of payload. Otherwise hand out the whole block (this is
            // also the exact-fit case, where `new_header_addr == block_end`).
            if (new_header_addr <= block_end
                && block_end - new_header_addr > HEAP_BLOCK_HEADER_SIZE) {
                let new_header_ptr :: ptr[void] = new_header_addr as ptr[void];

                set_heap_header(new_header_ptr, HeapBlockHeader {
                    .prev = header_ptr,
                    .next = old_next,
                    .size = block_end - new_header_addr - HEAP_BLOCK_HEADER_SIZE,
                    .is_free = true
                });

                // The allocated block now has exactly the requested size, and
                // the block after the new free header follows it, not `head`.
                header.size = size as uint32;
                header.next = new_header_ptr;

                if (old_next as uint32 < heap_end as uint32) {
                    let after_header :: HeapBlockHeader = get_heap_header(old_next);
                    after_header.prev = new_header_ptr;
                    set_heap_header(old_next, after_header);
                }
            }

            set_heap_header(header_ptr, header);

            return payload_addr as ptr[void];
        }
        head = header.next as uint32;
    }

    return nullptr[void];
}

func kfree :: (p :: ptr[void]) -> void {
    if (p == nullptr[void] || heap_start == nullptr[void]) { return; }

    let target :: uint32 = p as uint32;
    let heap_end_addr :: uint32 = heap_end as uint32;
    let head :: uint32 = heap_start as uint32;

    while (head < heap_end_addr) {
        let header_ptr :: ptr[void] = head as ptr[void];
        let header :: HeapBlockHeader = get_heap_header(header_ptr);
        let payload_addr :: uint32 = head + HEAP_BLOCK_HEADER_SIZE;

        if (payload_addr == target) {
            // Already free: ignore (double free is a no-op).
            if (header.is_free) { return; }

            header.is_free = true;

            // Coalesce with the following block if it is free.
            if (header.next as uint32 < heap_end_addr) {
                let next_header :: HeapBlockHeader = get_heap_header(header.next);
                if (next_header.is_free) {
                    header.next = next_header.next;
                    header.size = header.size + HEAP_BLOCK_HEADER_SIZE + next_header.size;
                }
            }

            // Coalesce with the preceding block if it is free.
            if (header.prev != nullptr[void]) {
                let prev_header :: HeapBlockHeader = get_heap_header(header.prev);
                if (prev_header.is_free) {
                    prev_header.next = header.next;
                    prev_header.size = prev_header.size + HEAP_BLOCK_HEADER_SIZE + header.size;

                    // The block after the merged pair now belongs to `prev`.
                    if (header.next as uint32 < heap_end_addr) {
                        let after_header :: HeapBlockHeader = get_heap_header(header.next);
                        after_header.prev = header.prev;
                        set_heap_header(header.next, after_header);
                    }

                    set_heap_header(header.prev, prev_header);
                    return;
                }
            }

            // Either the next block was not free, or there is no previous
            // block: just publish the updated header in place.
            if (header.next as uint32 < heap_end_addr) {
                let after_header :: HeapBlockHeader = get_heap_header(header.next);
                after_header.prev = header_ptr;
                set_heap_header(header.next, after_header);
            }

            set_heap_header(header_ptr, header);
            return;
        }

        head = header.next as uint32;
    }
}

func krealloc :: (p :: ptr[void], size :: usize) -> ptr[void] {
    if (p == nullptr[void]) { return kmalloc(size); }
    if (size == 0uz) { kfree(p); return nullptr[void]; }
    if (heap_start == nullptr[void]) { return nullptr[void]; }

    // Align the new size exactly like `kmalloc` does.
    {
        let rem :: usize = size % HEAP_ALIGN;
        if (rem > 0uz) {
            size += (HEAP_ALIGN - rem);
        }
    }

    let target :: uint32 = p as uint32;
    let heap_end_addr :: uint32 = heap_end as uint32;
    let head :: uint32 = heap_start as uint32;

    // Locate the block whose payload starts at `p`.
    let header_ptr :: ptr[void] = nullptr[void];
    let header :: HeapBlockHeader;
    while (head < heap_end_addr) {
        let cur :: HeapBlockHeader = get_heap_header(head as ptr[void]);
        if (head + HEAP_BLOCK_HEADER_SIZE == target) {
            header_ptr = head as ptr[void];
            header = cur;
            break;
        }
        head = cur.next as uint32;
    }
    if (header_ptr == nullptr[void]) { return nullptr[void]; }

    let new_size :: uint32 = size as uint32;

    // Same size: nothing to do.
    if (new_size == header.size) { return p; }

    // ---- Shrink in place: split off the tail as a free block. ----
    if (new_size < header.size) {
        let leftover :: uint32 = header.size - new_size;
        if (leftover > HEAP_BLOCK_HEADER_SIZE) {
            let old_next :: ptr[void] = header.next;
            let new_header_ptr :: ptr[void] = (target + new_size) as ptr[void];

            set_heap_header(new_header_ptr, HeapBlockHeader {
                .prev = header_ptr,
                .next = old_next,
                .size = leftover - HEAP_BLOCK_HEADER_SIZE,
                .is_free = true
            });

            header.size = new_size;
            header.next = new_header_ptr;
            set_heap_header(header_ptr, header);

            if (old_next as uint32 < heap_end_addr) {
                let after_header :: HeapBlockHeader = get_heap_header(old_next);
                after_header.prev = new_header_ptr;
                set_heap_header(old_next, after_header);
            }
        }
        return p;
    }

    // ---- Grow in place by absorbing the following free block, if it fits. ----
    if (header.next as uint32 < heap_end_addr) {
        let next_header :: HeapBlockHeader = get_heap_header(header.next);
        if (next_header.is_free) {
            let total_payload :: uint32 = header.size + HEAP_BLOCK_HEADER_SIZE + next_header.size;

            if (total_payload >= new_size) {
                let block_end :: uint32 = (header.next as uint32) + HEAP_BLOCK_HEADER_SIZE + next_header.size;
                let after_next :: ptr[void] = next_header.next;
                let successor_prev :: ptr[void] = header_ptr;

                if (block_end - (target + new_size) > HEAP_BLOCK_HEADER_SIZE) {
                    // Partial absorb: leave the unused tail as a free block.
                    let new_header_ptr :: ptr[void] = (target + new_size) as ptr[void];
                    set_heap_header(new_header_ptr, HeapBlockHeader {
                        .prev = header_ptr,
                        .next = after_next,
                        .size = block_end - (target + new_size) - HEAP_BLOCK_HEADER_SIZE,
                        .is_free = true
                    });

                    header.size = new_size;
                    header.next = new_header_ptr;
                    successor_prev = new_header_ptr;
                } else {
                    // Absorb the whole next block.
                    header.size = total_payload;
                    header.next = after_next;
                }

                set_heap_header(header_ptr, header);

                if (after_next as uint32 < heap_end_addr) {
                    let after_header :: HeapBlockHeader = get_heap_header(after_next);
                    after_header.prev = successor_prev;
                    set_heap_header(after_next, after_header);
                }

                return p;
            }
        }
    }

    // ---- Fall back: allocate a new block, copy the old payload, free the old. ----
    let new_ptr :: ptr[void] = kmalloc(size);
    if (new_ptr == nullptr[void]) { return nullptr[void]; }

    memcpy(new_ptr, p as ptr[const void], header.size as usize);
    kfree(p);
    return new_ptr;
}
