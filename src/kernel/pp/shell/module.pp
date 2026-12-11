
func penux_shell_module :: () -> void {
    let count :: usize = #module_infos;

    {
        let heading :: const [uint8 : 9u] = @"Modules\n";
        kprint_cstr(@heading[0uz]);
    }
    {
        let table_heading :: const [uint8 : 30u] = @"Module Address | Size | Name\n";
        kprint_cstr(@table_heading[0uz]);
    }

    for (let i :: usize = 0uz; i < count; i += 1uz) {
        kprint_pointer(module_infos[i].mod_start as ptr[const void]);
        kprint_putchar(' ');
        kprint_write_uint(module_infos[i].mod_size as uint32, 10);
        kprint_putchar(' ');
        if (module_infos[i].mod_name != nullptr[const uint8]) {
            kprint_cstr(module_infos[i].mod_name);
        }
        kprint_putchar('\n');
    }
}