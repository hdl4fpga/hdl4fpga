#include <netdb.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define WIDTH           1600
#define HEIGHT          900
#define IN_BPP          4           // BGRx from GStreamer
#define OUT_BPP         3           // RGB24 for remote DRAM
#define MAX_CHUNK_PX    400         // Even: 400 px * 3 B = 1200 B (< 1280 B MTU)
#define FRAME_IN_BYTES  (WIDTH * HEIGHT * IN_BPP)

#define REMOTE_HOST     "kit"
#define REMOTE_PORT     "57001"
#define FB_BASE_ADDR    0x00000000  // Base address in remote DRAM (must be even)

#pragma pack(push, 1)
typedef struct {
    uint32_t address;
    uint32_t length;
    uint8_t  data[MAX_CHUNK_PX * OUT_BPP];
} WriteCmdPacket;
#pragma pack(pop)

static size_t read_exact(int fd, uint8_t *buf, size_t count) {
    size_t total = 0;
    while (total < count) {
        ssize_t n = read(fd, buf + total, count - total);
        if (n <= 0) return total;
        total += (size_t)n;
    }
    return total;
}

int main(void) {
    struct addrinfo hints = {0}, *res = NULL;
    hints.ai_family   = AF_UNSPEC;
    hints.ai_socktype = SOCK_DGRAM;

    int err = getaddrinfo(REMOTE_HOST, REMOTE_PORT, &hints, &res);
    if (err != 0) {
        fprintf(stderr, "getaddrinfo(%s): %s\n", REMOTE_HOST, gai_strerror(err));
        return 1;
    }

    int sock = socket(res->ai_family, res->ai_socktype, res->ai_protocol);
    if (sock < 0) {
        perror("socket");
        freeaddrinfo(res);
        return 1;
    }

    uint8_t *curr_frame = malloc(FRAME_IN_BYTES);
    uint8_t *prev_frame = calloc(1, FRAME_IN_BYTES);
    WriteCmdPacket pkt;

    while (read_exact(STDIN_FILENO, curr_frame, FRAME_IN_BYTES) == FRAME_IN_BYTES) {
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

            // Force an even pixel count so (chunk_px * 3 bytes) is always a multiple of 2 bytes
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
                    pkt.data[i * 3 + 0] = curr_line[(px + i) * 4 + 2]; // R
                    pkt.data[i * 3 + 1] = curr_line[(px + i) * 4 + 1]; // G
                    pkt.data[i * 3 + 2] = curr_line[(px + i) * 4 + 0]; // B
                }

                pkt.address = FB_BASE_ADDR + ((uint32_t)y * WIDTH + (uint32_t)px) * OUT_BPP;
                pkt.length  = (uint32_t)(chunk_px * OUT_BPP); // Always even (multiple of 2 bytes)

                size_t pkt_bytes = sizeof(pkt.address) + sizeof(pkt.length) + pkt.length;
                sendto(sock, &pkt, pkt_bytes, 0, res->ai_addr, res->ai_addrlen);

                px += chunk_px;
            }
        }
    }

    free(curr_frame);
    free(prev_frame);
    freeaddrinfo(res);
    close(sock);
    return 0;
}
