func ramdisk_read_block :: (dev :: ptr[void], lba :: usize, count :: usize, buf :: ptr[uint8]) -> void {
    if (dev == nullptr[void] || buf == nullptr[uint8] || count == 0uz) { return; }

    let bdev :: ptr[block_dev_t] = dev as ptr[block_dev_t];
    if (lba > ($bdev).block_count || count > ($bdev).block_count - lba) { return; }

    let rctx :: ptr[ramdisk_ctx_t] = ($bdev).ctx as ptr[ramdisk_ctx_t];
    let offset :: usize = lba * ($bdev).block_size;
    let bytes :: usize = count * ($bdev).block_size;
    if (offset > ($rctx).byte_size || bytes > ($rctx).byte_size - offset) { return; }

    let src :: ptr[uint8] = ((($rctx).base as usize) + offset) as ptr[uint8];
    memcpy(buf as ptr[void], src as ptr[const void], bytes);
}

func ramdisk_write_block :: (dev :: ptr[void], lba :: usize, count :: usize, buf :: ptr[uint8]) -> void {
    if (dev == nullptr[void] || buf == nullptr[uint8] || count == 0uz) { return; }

    let bdev :: ptr[block_dev_t] = dev as ptr[block_dev_t];
    if (lba > ($bdev).block_count || count > ($bdev).block_count - lba) { return; }

    let rctx :: ptr[ramdisk_ctx_t] = ($bdev).ctx as ptr[ramdisk_ctx_t];
    let offset :: usize = lba * ($bdev).block_size;
    let bytes :: usize = count * ($bdev).block_size;
    if (offset > ($rctx).byte_size || bytes > ($rctx).byte_size - offset) { return; }

    let dst :: ptr[uint8] = (($rctx).base as usize + offset) as ptr[uint8];
    memcpy(dst as ptr[void], buf as ptr[const void], bytes);
}

func ramdisk_init :: (mod_start :: ptr[uint8], mod_end :: ptr[uint8]) -> void {
    let ctx :: ptr[ramdisk_ctx_t] = kmalloc(RAMDISK_CTX_SIZE) as ptr[ramdisk_ctx_t];
    let len :: usize = mod_end as usize - mod_start as usize;
    let block_count :: usize = len / BLOCK_SIZE;
    if (len % BLOCK_SIZE > 0uz) {
        block_count += 1uz;
    }

    // TODO: ctx == NULL check.

    ($(ctx)).base = mod_start;
    ($(ctx)).byte_size = len;
    
    list_push(block_devs, block_dev_t {
        .block_size = BLOCK_SIZE,
        .block_count = block_count,
        .ctx = ctx as ptr[void],
        .read_blocks = ramdisk_read_block,
        .write_blocks = ramdisk_write_block
    });
}
