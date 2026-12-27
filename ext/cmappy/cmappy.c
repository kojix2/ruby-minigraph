#include <string.h>
#include <zlib.h>
#include "cmappy.h"
#include "mgpriv.h"
#include "kseq.h"

KSEQ_INIT(gzFile, gzread)

int mg_verbose_level(int v)
{
	if (v >= 0) mg_verbose = v;
	return mg_verbose;
}

struct cmg_mapper {
	gfa_t *graph;
	mg_idx_t *index;
	mg_tbuf_t *buffer;
	mg_mapopt_t options;
	kstring_t gaf;
};

void cmg_close(cmg_mapper_t *m)
{
	if (!m) return;
	free(m->gaf.s);
	mg_tbuf_destroy(m->buffer);
	mg_idx_destroy(m->index);
	gfa_destroy(m->graph);
	free(m);
}

cmg_mapper_t *cmg_open(const char *path, const mg_idxopt_t *io, const mg_mapopt_t *mo, int threads)
{
	cmg_mapper_t *m = (cmg_mapper_t *)calloc(1, sizeof(*m));
	if (!m) return NULL;
	m->graph = gfa_read(path);
	if (!m->graph || !m->graph->n_seg) goto fail;
	for (uint32_t i = 0; i < m->graph->n_seg; ++i) {
		const gfa_seg_t *s = &m->graph->seg[i];
		if (!s->seq || !s->len) goto fail;
	}
	m->options = *mo;
	m->index = mg_index(m->graph, io, threads, &m->options);
	if (!m->index) goto fail;
	m->buffer = mg_tbuf_init();
	return m;
fail:
	cmg_close(m);
	return NULL;
}

// The mapper owns the output until its next call. Ruby copies it on return.
const char *cmg_map(cmg_mapper_t *m, const char *seq, int32_t length, const char *name)
{
	mg_gchains_t *hits = mg_map(m->index, length, seq, m->buffer, &m->options, name);
	mg_write_gaf(&m->gaf, m->graph, hits, 1, &length, name, m->options.flag, NULL);
	mg_gchain_free(hits);
	return m->gaf.l ? m->gaf.s : "";
}

void *cmg_reader_open(const char *path)
{
	gzFile file = gzopen(path, "rb");
	return file ? kseq_init(file) : NULL;
}

void cmg_reader_close(void *reader)
{
	kseq_t *r = (kseq_t *)reader;
	gzclose(r->f->f);
	kseq_destroy(r);
}

const char *cmg_map_next(cmg_mapper_t *m, void *reader, int *status)
{
	kseq_t *r = (kseq_t *)reader;
	int length = kseq_read(r);
	*status = length;
	if (length < 0) return NULL;
	if (!r->name.l) {
		*status = -2;
		return NULL;
	}
	for (int i = 0; i < length; ++i)
		if (r->seq.s[i] == 'U' || r->seq.s[i] == 'u') --r->seq.s[i];
	return cmg_map(m, r->seq.s, length, r->name.s);
}
