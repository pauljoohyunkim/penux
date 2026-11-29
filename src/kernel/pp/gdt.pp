

let gdt_table :: [uint8 : 24u];
let gdt_ptr :: [uint8 : 6u];

constant GDT_CODE_PL0 :: uint32
    = ((1u) << 4u)                          // SEG_DESCTYPE(1)
    | ((1u) << 7u)                          // SEG_PRES(1)
    | ((0u) << 0xCu)                        // SEG_SAVL(0)
    | ((0u) << 0xDu)                        // SEG_LONG(0)
    | ((1u) << 0xEu)                        // SEG_SIZE(1)
    | ((1u) << 0xFu)                        // SEG_GRAN(1)
    | (((0u) & 3u) << 5u)                   // SET_PRIV(0)
    | (SegFlag::SEG_CODE_EXRD as uint32);   // Execute/Read

constant GDT_DATA_PL0 :: uint32
    = ((1u) << 4u)                          // SEG_DESCTYPE(1)
    | ((1u) << 7u)                          // SEG_PRES(1)
    | ((0u) << 0xCu)                        // SEG_SAVL(0)
    | ((0u) << 0xDu)                        // SEG_LONG(0)
    | ((1u) << 0xEu)                        // SEG_SIZE(1)
    | ((1u) << 0xFu)                        // SEG_GRAN(1)
    | (((0u) & 3u) << 5u)                   // SET_PRIV(0)
    | (SegFlag::SEG_DATA_RDWR as uint32);   // Read/Write


func encodeGdtEntry :: (target :: ptr[uint8], source :: const GDT&) -> void {
    // TODO: Error log for source.limit > 0xFFFFFU

    // Limit
    target[0uz] = (source.limit & 0xFFu) as uint8;
    target[1uz] = ((source.limit >> 8u) as uint8) & 0xFFuss;
    target[6uz] = ((source.limit >> 16u) as uint8) & 0x0Fuss;

    // Base
    target[2uz] = (source.base & 0xFFu) as uint8;
    target[3uz] = ((source.base >> 8u) as uint8) & 0xFFuss;
    target[4uz] = ((source.base >> 16u) as uint8) & 0xFFuss;
    target[7uz] = ((source.base >> 24u) as uint8) & 0xFFuss;

    // Access byte
    target[5uz] = source.access_byte;

    // Flag
    target[6uz] |= (source.flags << 4uss);
}