#ifndef CMAPPY_H
#define CMAPPY_H

#include "minigraph.h"

int mg_verbose_level(int v);

typedef struct cmg_mapper cmg_mapper_t;
cmg_mapper_t *cmg_open(const char *path, const mg_idxopt_t *io, const mg_mapopt_t *mo, int threads);
void cmg_close(cmg_mapper_t *m);
const char *cmg_map(cmg_mapper_t *m, const char *seq, int32_t length, const char *name);
void *cmg_reader_open(const char *path);
void cmg_reader_close(void *reader);
const char *cmg_map_next(cmg_mapper_t *m, void *reader, int *status);

#endif
