func libk_strlen :: (data :: ptr[const uint8]) -> usize {
    let i :: usize = 0uz;
    while (data[i] != 0uss) {
        i += 1uz;
    }
    return i;
}