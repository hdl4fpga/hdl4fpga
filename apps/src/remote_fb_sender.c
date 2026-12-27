#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#if __MINGW32__
#include <winsock2.h>
#else
#include <arpa/inet.h>
#endif

#include "siolib.h"

#define WIDTH           1600
#define HEIGHT          900
#define IN_BPP          4           // BGRx from GStreamer
#define OUT_BPP         3           // RGB24 for remote DRAM
#define MAX_CHUNK_PX    400         // Even: 400 px * 3 B = 1200 B (total SIO packet = 1222 B <= 1280 B)
#define FRAME_IN_BYTES  (WIDTH * HEIGHT * IN_BPP)

#define REMOTE_HOST     "kit"
#define FB_BASE_ADDR    0x00000000u

int main(int argc, char *argv[])
{
    const char *hostname = (argc > 1) ? argv[1] : REMOTE_HOST;

    setvbuf(stderr, NULL, _IONBF, 0);
    setvbuf(stdout, NULL, _IONBF, 0);

    init_socket((char *)hostname);

    uint8_t *curr_frame = malloc(FRAME_IN_BYTES);
    uint8_t *prev_frame = calloc(1, FRAME_IN_BYTES);
    uint8_t  rgb_chunk[MAX_CHUNK_PX * OUT_BPP];
    char     siobuf[MAXLEN];

    if (!curr_frame || !prev_frame) {
        fprintf(stderr, "Failed to allocate frame buffers\n");
        return 1;
    }

    for (;;) {
        size_t total = 0;
        while (total < FRAME_IN_BYTES) {
            ssize_t n = read(STDIN_FILENO, curr_frame + total, FRAME_IN_BYTES - total);
            if (n <= 0) {
                free(curr_frame);
                free(prev_frame);
                return 0;
            }
            total += (size_t)n;
        }

        for (int y = 0; y < HEIGHT; y++) {
            uint8_t *curr_line = curr_frame + (size_t)y * WIDTH * IN_BPP;
            uint8_t *prev_line = prev_frame + (size_t)y * WIDTH * IN_BPP;

            if (memcmp(curr_line, prev_line, WIDTH * IN_BPP) == 0) {
                continue;
            }

            int first_px = -1, last_px = -1;
            for (int x = 0; x < WIDTH; x++) {
                if (memcmp(curr_line + x * IN_BPP, prev_line + x * IN_BPP, IN_BPP) != 0) {
                    if (first_px == -1) first_px = x;
                    last_px = x;
                }
            }

            // Force even pixel count (minimum 2 pixels = 6 bytes) so length is always even
            first_px &= ~1;
            last_px  |= 1;

            memcpy(prev_line + first_px * IN_BPP,
                   curr_line + first_px * IN_BPP,
                   (size_t)(last_px - first_px + 1) * IN_BPP);

            int px = first_px;
            while (px <= last_px) {
                int chunk_px = last_px - px + 1;
                if (chunk_px > MAX_CHUNK_PX) chunk_px = MAX_CHUNK_PX;

                for (int i = 0; i < chunk_px; i++) {
                    rgb_chunk[i * 3 + 0] = curr_line[(px + i) * 4 + 2]; // R
                    rgb_chunk[i * 3 + 1] = curr_line[(px + i) * 4 + 1]; // G
                    rgb_chunk[i * 3 + 2] = curr_line[(px + i) * 4 + 0]; // B
                }

                uint32_t addr         = FB_BASE_ADDR + ((uint32_t)y * WIDTH + (uint32_t)px) * OUT_BPP;
                uint32_t length       = (uint32_t)(chunk_px * OUT_BPP);
                uint32_t nmem_address = htonl(addr);
                uint32_t nmem_length  = htonl(length - 1) >> 8;

                char *sioptr = siobuf;
                sioptr += raw2sio(sioptr, 0x18, (const char *)rgb_chunk, length);
                sioptr += raw2sio(sioptr, 0x17, (const char *)&nmem_length, 3);
                sioptr += raw2sio(sioptr, 0x16, (const char *)&nmem_address, 4);

                delete_queue(sio_request(siobuf, (size_t)(sioptr - siobuf)));

                px += chunk_px;
            }
        }
    }
}
