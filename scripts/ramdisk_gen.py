import sys

blocks = 4
block_size = 512
img = bytearray(blocks * block_size)

markers = [
    b"BLK0_HELLO_PENUX",
    b"BLK1_SECOND_SECT",
    b"BLK2_THIRD_SECTO",
    b"BLK3_FOURTH_SECT",
]

for i, marker in enumerate(markers):
    offset = i * block_size
    img[offset:offset + len(marker)] = marker

with open(sys.argv[1], "wb") as f:
    f.write(img)