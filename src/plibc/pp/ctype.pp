lambda isalnum :: (c :: int32) -> int32 {
    let c_char :: uint8 = c as uint8;

    return isalpha(c) | isdigit(c);
}

lambda isalpha :: (c :: int32) -> int32 {
    let c_char :: uint8 = c as uint8;

    if (c_char >= 'A' && c_char <= 'Z') {
        return 1;
    }
    if (c_char >= 'a' && c_char <= 'z') {
        return 1;
    }

    return 0;
}

lambda isdigit :: (c :: int32) -> int32 {
    let c_char :: uint8 = c as uint8;

    if (c_char >= '0' && c_char <= '9') {
        return 1;
    }

    return 0;
}

lambda ispunct :: (c :: int32) -> int32 {
    let c_char :: uint8 = c as uint8;

    if (c_char >= '!' && c_char <= '/') {
        return 1;
    }

    if (c_char >= ':' && c_char <= '@') {
        return 1;
    }

    if (c_char >= '[' && c_char <= '`') {
        return 1;
    }

    if (c_char >= '{' && c_char <= '~') {
        return 1;
    }

    return 0;
}

lambda isspace :: (c :: int32) -> int32 {
    let c_char :: uint8 = c as uint8;

    if (c_char == 0x09uss        // \t
        || c_char == 0x0Auss     // \n
        || c_char == 0x0Buss     // \v
        || c_char == 0x0Cuss     // \f
        || c_char == 0x0Duss     // \r
        || c_char == 0x20uss     // ' '
        ) {
        return 1;
    }

    return 0;
}
