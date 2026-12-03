func penux_shell_clear :: () -> void {
    // Clear the screen and home the cursor; the caller reprints the prompt and
    // resets shell_base_row. Reset the drawn length so the next redraw does not
    // try to blank cells from the old (now gone) line.
    kprint_clear();
    shell_drawn_len = 0uz;
}