func strlen :: (data :: ptr[const uint8]) -> usize {
    let i :: usize = 0uz;
    while (data[i] != 0uss) {
        i += 1uz;
    }
    return i;
}

// Currently alignment-related optimization is not handled.
func memcpy :: (dest :: ptr[void], src :: ptr[const void], n :: usize) -> ptr[void] {
    let dest_buf :: ptr[uint8] = dest as ptr[uint8];
    let src_buf :: ptr[const uint8] = src as ptr[const uint8];

    if (n < OP_T_THRSH) {
        for (let i :: usize = 0uz; i < n; i += 1uz) {
            dest_buf[i] = src_buf[i];
        }
    } else {
        // Copies by 32-bits
        let dest_buf_32 :: ptr[uint32] = dest as ptr[uint32];
        let src_buf_32 :: ptr[const uint32] = src as ptr[const uint32];

        let rem_bytes :: usize = n % OPSIZ;
        let n_iter :: usize = n / OPSIZ;
        for (let i :: usize = 0uz; i < n_iter; i += 1uz) {
            dest_buf_32[i] = src_buf_32[i];
        }
        for (let i :: usize = 0uz; i < rem_bytes; i += 1uz) {
            dest_buf[n_iter * OPSIZ + i] = src_buf[n_iter * OPSIZ + i];
        }
    }

    return dest;
}

func memmove :: (dest :: ptr[void], src :: ptr[const void], n :: usize) -> ptr[void] {
    if ((dest as usize) < (src as usize)) {
        return memcpy(dest, src, n);
    }

    let dest_vol :: ptr[volatile uint8] = dest as ptr[volatile uint8];
    let src_vol :: ptr[const volatile uint8] = src as ptr[const volatile uint8];
    for (let i :: usize = n; i > 0uz; i -= 1uz) {
        dest_vol[i - 1uz] = src_vol[i - 1uz];
    }

    return dest;
}

func memcmp :: (s1 :: ptr[const void], s2 :: ptr[const void], n :: usize) -> int32 {
    if (s1 == s2) { return 0; }
    let s1_buf :: ptr[const uint8] = s1 as ptr[const uint8];
    let s2_buf :: ptr[const uint8] = s2 as ptr[const uint8];

    for (let i :: usize = 0uz; i < n; i += 1uz) {
        if (s1_buf[i] != s2_buf[i]) {
            return ((s1_buf[i] as int8) - (s2_buf[i] as int8)) as int32;
        }
    }

    return 0;
}

// Currently alignment-related optimization is not handled.
func memset :: (a :: ptr[void], c :: int32, n :: usize) -> ptr[void] {
    if (a == nullptr[void]) { return nullptr[void]; }

    let c_char :: uint8 = c as uint8;
    let a_buf :: ptr[uint8] = a as ptr[uint8];

    if (n < OP_T_THRSH) {
        for (let i :: usize = 0uz; i < n; i += 1uz) {
            a_buf[i] = c_char;
        }
    } else {
        let a_buf_32 :: ptr[uint32] = a as ptr[uint32];

        let rem_bytes :: usize = n % OPSIZ;
        let n_iter :: usize = n / OPSIZ;
        let c_rep_32 :: uint32 = c_char as uint32;
        c_rep_32 |= (c_rep_32 << 8u);
        c_rep_32 |= (c_rep_32 << 16u);
        c_rep_32 |= (c_rep_32 << 24u);
        for (let i :: usize = 0uz; i < n_iter; i += 1uz) {
            a_buf_32[i] = c_rep_32;
        }
        for (let i :: usize = 0uz; i < rem_bytes; i += 1uz) {
            a_buf[n_iter * OPSIZ + i] = c_char;
        }

    }

    return a;
}
