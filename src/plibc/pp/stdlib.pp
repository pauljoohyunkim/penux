func malloc :: (size :: usize) -> ptr[void] {
    return kmalloc(size);
}

func free :: (p :: ptr[void]) -> void {
    kfree(p);
}

func realloc :: (p :: ptr[void], size :: usize) -> ptr[void] {
    return krealloc(p, size);
}

// Converts `value` to a null-terminated string in `buffer` using the given
// `base` (2..16, digits 0-9 then A-F). Handles negatives for base 10. Returns
// `buffer`. The caller must provide enough space (max 12 bytes for base 10 int32,
// 11 for base 16).
func itoa :: (value :: int32, buffer :: ptr[uint8], radix :: int32) -> ptr[uint8] {
    let digit_chars :: const [uint8 : 16u] =
        [uint8 : 16u; '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F'];

    let b :: uint32 = radix as uint32;
    let negative :: bool = value < 0;
    // Unsigned magnitude (well-defined even for INT_MIN).
    let mag :: uint32 = value as uint32;
    if (negative) {
        mag = 0u - mag;
    }

    let idx :: usize = 0uz;
    if (mag == 0u) {
        buffer[idx] = '0';
        idx += 1uz;
    }
    while (mag > 0u) {
        buffer[idx] = digit_chars[(mag % b) as usize];
        idx += 1uz;
        mag /= b;
    }
    if (negative) {
        buffer[idx] = '-';
        idx += 1uz;
    }

    // Reverse the digits in place.
    let i :: usize = 0uz;
    let j :: usize = idx - 1uz;
    while (i < j) {
        let tmp :: uint8 = buffer[i];
        buffer[i] = buffer[j];
        buffer[j] = tmp;
        i += 1uz;
        j -= 1uz;
    }

    buffer[idx] = 0uss;
    return buffer;
}

// Converts an unsigned 32-bit `value` to a null-terminated string in `buffer`
// using the given `radix` (2..16, digits 0-9 then A-F). Returns `buffer`. The
// caller must provide enough space (max 11 bytes for radix 2 uint32).
func utoa :: (value :: uint32, buffer :: ptr[uint8], radix :: int32) -> ptr[uint8] {
    let digit_chars :: const [uint8 : 16u] =
        [uint8 : 16u; '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F'];

    let b :: uint32 = radix as uint32;
    let mag :: uint32 = value;
    let idx :: usize = 0uz;
    if (mag == 0u) {
        buffer[idx] = '0';
        idx += 1uz;
    }
    while (mag > 0u) {
        buffer[idx] = digit_chars[(mag % b) as usize];
        idx += 1uz;
        mag /= b;
    }

    // Reverse the digits in place.
    let i :: usize = 0uz;
    let j :: usize = idx - 1uz;
    while (i < j) {
        let tmp :: uint8 = buffer[i];
        buffer[i] = buffer[j];
        buffer[j] = tmp;
        i += 1uz;
        j -= 1uz;
    }

    buffer[idx] = 0uss;
    return buffer;
}
