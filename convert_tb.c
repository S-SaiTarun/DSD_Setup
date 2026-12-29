#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_NAME 128

static int is_ident_char(char c) {
    return isalnum((unsigned char)c) || c == '_' || c == '$';
}

static char *read_entire_file(const char *path, size_t *out_len) {
    FILE *fp = fopen(path, "rb");
    if (!fp) return NULL;
    if (fseek(fp, 0, SEEK_END) != 0) { fclose(fp); return NULL; }
    long sz = ftell(fp);
    if (sz < 0) { fclose(fp); return NULL; }
    if (fseek(fp, 0, SEEK_SET) != 0) { fclose(fp); return NULL; }

    char *buf = (char *)malloc((size_t)sz + 1);
    if (!buf) { fclose(fp); return NULL; }
    size_t n = fread(buf, 1, (size_t)sz, fp);
    fclose(fp);
    buf[n] = '\0';
    if (out_len) *out_len = n;
    return buf;
}

/* Returns copy of input with line and block comments replaced by spaces, preserving newlines. */
static char *strip_comments_preserve_layout(const char *src, size_t len) {
    char *out = (char *)malloc(len + 1);
    if (!out) return NULL;
    size_t i = 0;
    while (i < len) {
        if (src[i] == '/' && i + 1 < len && src[i + 1] == '/') {
            while (i < len && src[i] != '\n') out[i++] = ' ';
        } else if (src[i] == '/' && i + 1 < len && src[i + 1] == '*') {
            out[i++] = ' ';
            out[i++] = ' ';
            while (i < len && !(src[i] == '*' && i + 1 < len && src[i + 1] == '/')) {
                out[i] = (src[i] == '\n') ? '\n' : ' ';
                i++;
            }
            if (i < len) out[i++] = ' ';
            if (i < len) out[i++] = ' ';
        } else {
            out[i] = src[i];
            i++;
        }
    }
    out[len] = '\0';
    return out;
}

static int contains_word(const char *clean, const char *word) {
    size_t wlen = strlen(word);
    const char *p = clean;
    while ((p = strstr(p, word)) != NULL) {
        int left_ok = (p == clean) || !is_ident_char(p[-1]);
        int right_ok = !is_ident_char(p[wlen]);
        if (left_ok && right_ok) return 1;
        p += wlen;
    }
    return 0;
}

static int extract_tb_module(const char *clean, char *mod_name, size_t mod_cap, size_t *header_end_pos) {
    const char *p = clean;
    while ((p = strstr(p, "module")) != NULL) {
        int left_ok = (p == clean) || !is_ident_char(p[-1]);
        int right_ok = !is_ident_char(p[6]);
        if (!left_ok || !right_ok) {
            p += 6;
            continue;
        }
        p += 6;
        while (*p && isspace((unsigned char)*p)) p++;

        size_t k = 0;
        while (*p && (isalnum((unsigned char)*p) || *p == '_') && k + 1 < mod_cap) {
            mod_name[k++] = *p++;
        }
        mod_name[k] = '\0';
        if (k == 0) continue;

        /* Find terminating ';' of module header */
        const char *semi = strchr(p, ';');
        if (semi) {
            *header_end_pos = (size_t)((semi - clean) + 1);
            return 1;
        }
        return 0;
    }
    return 0;
}

static void make_output_path(const char *in_path, char *out_path, size_t out_cap) {
    const char *slash = strrchr(in_path, '/');
    const char *bslash = strrchr(in_path, '\\');
    const char *sep = (bslash > slash) ? bslash : slash;
    const char *base = sep ? (sep + 1) : in_path;
    const char *dot = strrchr(base, '.');

    if (sep) {
        int dir_len = (int)(sep - in_path) + 1;
        if (dot && dot > base) {
            int stem_len = (int)(dot - base);
            snprintf(out_path, out_cap, "%.*s%.*s_iverilog%s", dir_len, in_path, stem_len, base, dot);
        } else {
            snprintf(out_path, out_cap, "%.*s%s_iverilog.v", dir_len, in_path, base);
        }
    } else {
        if (dot && dot > base) {
            int stem_len = (int)(dot - base);
            snprintf(out_path, out_cap, "%.*s_iverilog%s", stem_len, base, dot);
        } else {
            snprintf(out_path, out_cap, "%s_iverilog.v", base);
        }
    }
}

static void print_warnings(const char *clean) {
    static const char *sv_keywords[] = {
        "logic", "always_ff", "always_comb", "always_latch",
        "enum", "typedef", "interface", "modport"
    };
    static const char *xilinx_prims[] = {
        "IBUF", "OBUF", "IOBUF", "BUFG", "BUFGCE", "MMCME2_BASE",
        "PLLE2_BASE", "LUT1", "LUT2", "LUT3", "LUT4", "LUT5", "LUT6",
        "FDRE", "FDSE", "FDCE", "FDPE", "DSP48E1", "DSP48E2",
        "RAMB18E1", "RAMB36E1"
    };

    int warned_sv = 0;
    for (size_t i = 0; i < sizeof(sv_keywords) / sizeof(sv_keywords[0]); i++) {
        if (contains_word(clean, sv_keywords[i])) {
            if (!warned_sv) {
                printf("Warning: SystemVerilog construct(s) detected (compile with: iverilog -g2012):\n");
                warned_sv = 1;
            }
            printf("  - %s\n", sv_keywords[i]);
        }
    }

    int warned_xl = 0;
    for (size_t i = 0; i < sizeof(xilinx_prims) / sizeof(xilinx_prims[0]); i++) {
        if (contains_word(clean, xilinx_prims[i])) {
            if (!warned_xl) {
                printf("Warning: Xilinx/Vivado primitive(s) detected (may not simulate in plain iverilog):\n");
                warned_xl = 1;
            }
            printf("  - %s\n", xilinx_prims[i]);
        }
    }
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <testbench.v>\n", argv[0]);
        return 1;
    }

    size_t len = 0;
    char *raw = read_entire_file(argv[1], &len);
    if (!raw) {
        perror("Failed to open input file");
        return 1;
    }

    char *clean = strip_comments_preserve_layout(raw, len);
    if (!clean) {
        fprintf(stderr, "Out of memory.\n");
        free(raw);
        return 1;
    }

    int has_timescale = (strstr(clean, "`timescale") != NULL);
    int has_dump = (strstr(clean, "$dumpfile") != NULL || strstr(clean, "$dumpvars") != NULL);

    char mod_name[MAX_NAME] = "tb";
    size_t header_end = 0;
    int found_mod = extract_tb_module(clean, mod_name, sizeof(mod_name), &header_end);

    char out_path[1024];
    make_output_path(argv[1], out_path, sizeof(out_path));

    FILE *out = fopen(out_path, "wb");
    if (!out) {
        perror("Failed to write output file");
        free(clean);
        free(raw);
        return 1;
    }

    int added_timescale = 0;
    int added_dump = 0;
    int replaced_stops = 0;
    int commented_glbl = 0;

    if (!has_timescale) {
        fputs("`timescale 1ns/1ps\n", out);
        added_timescale = 1;
    }

    size_t pos = 0;
    int dump_inserted = 0;
    while (pos < len) {
        size_t line_start = pos;
        while (pos < len && raw[pos] != '\n') pos++;
        size_t line_end = pos;
        int has_nl = (pos < len && raw[pos] == '\n');
        if (has_nl) pos++;

        size_t line_len = line_end - line_start;
        char *clean_line = (char *)malloc(line_len + 1);
        if (!clean_line) {
            fclose(out);
            free(clean);
            free(raw);
            fprintf(stderr, "Out of memory.\n");
            return 1;
        }
        memcpy(clean_line, clean + line_start, line_len);
        clean_line[line_len] = '\0';

        int is_glbl_line = contains_word(clean_line, "glbl");
        if (is_glbl_line) {
            fputs("// [convert_tb] ", out);
            fwrite(raw + line_start, 1, line_len, out);
            if (has_nl) fputc('\n', out);
            commented_glbl++;
        } else {
            size_t i = 0;
            while (i < line_len) {
                /* Replace $stop; outside comments with $finish; */
                if (clean_line[i] == '$' && i + 5 <= line_len &&
                    strncmp(clean_line + i, "$stop", 5) == 0 &&
                    (i + 5 == line_len || !is_ident_char(clean_line[i + 5]))) {
                    size_t j = i + 5;
                    while (j < line_len && isspace((unsigned char)clean_line[j])) j++;
                    if (j < line_len && clean_line[j] == ';') {
                        fputs("$finish;", out);
                        i = j + 1;
                        replaced_stops++;
                        continue;
                    }
                }
                fputc(raw[line_start + i], out);
                i++;
            }
            if (has_nl) fputc('\n', out);
        }

        free(clean_line);

        if (!has_dump && !dump_inserted && found_mod &&
            header_end > line_start && header_end <= pos) {
            fprintf(out, "\ninitial begin\n");
            fprintf(out, "    $dumpfile(\"dump.vcd\");\n");
            fprintf(out, "    $dumpvars(0, %s);\n", mod_name);
            fprintf(out, "end\n");
            dump_inserted = 1;
            added_dump = 1;
        }
    }

    fclose(out);

    printf("Converted: %s -> %s\n", argv[1], out_path);
    printf("  timescale added : %s\n", added_timescale ? "yes" : "no (already present)");
    printf("  dump block added: %s\n", added_dump ? "yes" : (has_dump ? "no (already present)" : "no (module header not found)"));
    printf("  $stop -> $finish: %d\n", replaced_stops);
    printf("  glbl commented  : %d\n", commented_glbl);

    print_warnings(clean);

    free(clean);
    free(raw);
    return 0;
}
