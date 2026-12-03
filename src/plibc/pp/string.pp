func strlen :: (data :: ptr[const uint8]) -> usize {
    let i :: usize = 0uz;
    while (data[i] != 0uss) {
        i += 1uz;
    }
    return i;
}

func memcpy :: (dest :: ptr[void], src :: ptr[const void], n :: usize) -> ptr[void] {
    let dest_buf :: ptr[uint8] = dest as ptr[uint8];
    let src_buf :: ptr[const uint8] = src as ptr[const uint8];

    for (let i :: usize = 0uz; i < n; i += 1uz) {
        dest_buf[i] = src_buf[i];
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

func memset :: (a :: ptr[void], c :: int32, n :: usize) -> ptr[void] {
    if (a == nullptr[void]) { return nullptr[void]; }

    let c_char :: uint8 = c as uint8;
    let a_buf :: ptr[uint8] = a as ptr[uint8];

    for (let i :: usize = 0uz; i < n; i += 1uz) {
        a_buf[i] = c_char;
    }

    return a;
}
