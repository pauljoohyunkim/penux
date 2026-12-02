func malloc :: (size :: usize) -> ptr[void] {
    return kmalloc(size);
}

func free :: (p :: ptr[void]) -> void {
    kfree(p);
}

func realloc :: (p :: ptr[void], size :: usize) -> ptr[void] {
    return krealloc(p, size);
}
