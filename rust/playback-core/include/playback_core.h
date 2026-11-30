#ifndef PLAYBACK_CORE_H
#define PLAYBACK_CORE_H

#include <stddef.h>
#include <stdint.h>

typedef struct PlaybackBuffer {
    uint8_t *data;
    size_t len;
} PlaybackBuffer;

PlaybackBuffer playback_lrc_parse(const uint8_t *input, size_t len);

void playback_buffer_free(PlaybackBuffer buffer);

#endif
