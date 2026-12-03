# PlibC

This is a tiny subset of libC functions, reimplemented in PP language, but specifically for this operating system kernel development.

I had to make a few compromises.
For example, `memset` takes `int` rather than `char` or `uint8_t` in the original libC.
While I could have chosen to take `uint8` in PlibC, I decided to be as compatible with libC, hence chose `int32` as the value to set the array to.

Note that only after `malloc`, `free`, and `realloc` have been defined that `string` and `list` types are supported in PP compiler.
