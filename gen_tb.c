#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

#define MAX_PORTS 64
#define MAX_NAME  64
#define MAX_BUF   65536

typedef struct {
    char name[MAX_NAME];
    int width;
    int is_output;
    int is_clk;
    int is_rst;
} Port;

static Port ports[MAX_PORTS];
static int port_count = 0;

static void strip_comments(const char *in, char *out) {
    while (*in) {
        if (in[0] == '/' && in[1] == '/') {
            while (*in && *in != '\n') in++;
        } else if (in[0] == '/' && in[1] == '*') {
            in += 2;
            while (*in && !(in[0] == '*' && in[1] == '/')) in++;
            if (*in) in += 2;
        } else {
            *out++ = *in++;
        }
    }
    *out = '\0';
}

static int port_exists(const char *name) {
    for (int i = 0; i < port_count; i++) {
        if (strcmp(ports[i].name, name) == 0) return 1;
    }
    return 0;
}

static int is_clock_name(const char *name) {
    char low[MAX_NAME];
    int i = 0;
    for (; name[i] && i < MAX_NAME - 1; i++) low[i] = (char)tolower((unsigned char)name[i]);
    low[i] = '\0';
    return (strcmp(low, "clk") == 0 || strcmp(low, "clock") == 0 || strstr(low, "clk") != NULL);
}

static int is_reset_name(const char *name) {
    char low[MAX_NAME];
    int i = 0;
    for (; name[i] && i < MAX_NAME - 1; i++) low[i] = (char)tolower((unsigned char)name[i]);
    low[i] = '\0';
    return (strcmp(low, "rst") == 0 || strcmp(low, "reset") == 0 ||
            strcmp(low, "rst_n") == 0 || strcmp(low, "reset_n") == 0 ||
            strcmp(low, "n_rst") == 0 || strcmp(low, "clr") == 0 ||
            strcmp(low, "clr_n") == 0 || strcmp(low, "clear") == 0);
}

static int is_active_low_reset(const char *name) {
    char low[MAX_NAME];
    int i = 0;
    for (; name[i] && i < MAX_NAME - 1; i++) low[i] = (char)tolower((unsigned char)name[i]);
    low[i] = '\0';
    size_t len = strlen(low);
    return (strncmp(low, "n_", 2) == 0 || (len >= 2 && strcmp(low + len - 2, "_n") == 0));
}

static void add_port(const char *name, int width, int is_output) {
    if (port_count >= MAX_PORTS || name[0] == '\0' || port_exists(name)) return;
    strncpy(ports[port_count].name, name, MAX_NAME - 1);
    ports[port_count].name[MAX_NAME - 1] = '\0';
    ports[port_count].width = width;
    ports[port_count].is_output = is_output;
    ports[port_count].is_clk = (!is_output && is_clock_name(name));
    ports[port_count].is_rst = (!is_output && is_reset_name(name));
    port_count++;
}

static void parse_direction(const char *code, const char *kw, int is_output) {
    size_t kwlen = strlen(kw);
    const char *p = code;
    while ((p = strstr(p, kw)) != NULL) {
        if ((p > code && (isalnum((unsigned char)p[-1]) || p[-1] == '_')) ||
            (isalnum((unsigned char)p[kwlen]) || p[kwlen] == '_')) {
            p += kwlen;
            continue;
        }
        p += kwlen;
        while (*p && isspace((unsigned char)*p)) p++;

        if (strncmp(p, "wire", 4) == 0 && isspace((unsigned char)p[4])) p += 4;
        else if (strncmp(p, "reg", 3) == 0 && isspace((unsigned char)p[3])) p += 3;
        while (*p && isspace((unsigned char)*p)) p++;

        int width = 1;
        if (*p == '[') {
            int msb = 0, lsb = 0;
            if (sscanf(p, "[%d:%d]", &msb, &lsb) == 2) {
                width = (msb >= lsb ? msb - lsb : lsb - msb) + 1;
            }
            while (*p && *p != ']') p++;
            if (*p == ']') p++;
            while (*p && isspace((unsigned char)*p)) p++;
        }

        while (*p && *p != ';' && *p != ')') {
            while (*p && (isspace((unsigned char)*p) || *p == ',')) p++;
            if (*p == ';' || *p == ')' || !*p) break;
            if (strncmp(p, "input", 5) == 0 || strncmp(p, "output", 6) == 0 || strncmp(p, "inout", 5) == 0) break;

            char ident[MAX_NAME];
            int k = 0;
            while (*p && (isalnum((unsigned char)*p) || *p == '_') && k < MAX_NAME - 1) {
                ident[k++] = *p++;
            }
            ident[k] = '\0';
            if (k > 0) add_port(ident, width, is_output);
            else p++;
        }
    }
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <design.v>\n", argv[0]);
        return 1;
    }

    FILE *fp = fopen(argv[1], "r");
    if (!fp) {
        perror("Failed to open Verilog file");
        return 1;
    }
    static char raw[MAX_BUF], clean[MAX_BUF];
    size_t n = fread(raw, 1, MAX_BUF - 1, fp);
    raw[n] = '\0';
    fclose(fp);

    strip_comments(raw, clean);

    char *mp = strstr(clean, "module");
    if (!mp) {
        fprintf(stderr, "Error: No 'module' declaration found.\n");
        return 1;
    }
    mp += 6;
    while (*mp && isspace((unsigned char)*mp)) mp++;
    char mod_name[MAX_NAME];
    int mk = 0;
    while (*mp && (isalnum((unsigned char)*mp) || *mp == '_') && mk < MAX_NAME - 1) {
        mod_name[mk++] = *mp++;
    }
    mod_name[mk] = '\0';

    parse_direction(clean, "input", 0);
    parse_direction(clean, "output", 1);

    char out_path[1024];
    const char *slash = strrchr(argv[1], '/');
    const char *bslash = strrchr(argv[1], '\\');
    const char *sep = (bslash > slash) ? bslash : slash;
    if (sep) {
        int dir_len = (int)(sep - argv[1]);
        snprintf(out_path, sizeof(out_path), "%.*s/tb_%s.v", dir_len, argv[1], mod_name);
    } else {
        snprintf(out_path, sizeof(out_path), "tb_%s.v", mod_name);
    }

    FILE *out = fopen(out_path, "w");
    if (!out) {
        perror("Failed to write testbench");
        return 1;
    }

    int has_clk = 0, has_rst = 0, comb_bits = 0;
    for (int i = 0; i < port_count; i++) {
        if (ports[i].is_clk) has_clk = 1;
        else if (ports[i].is_rst) has_rst = 1;
        else if (!ports[i].is_output) comb_bits += ports[i].width;
    }

    fprintf(out, "module tb_%s;\n\n", mod_name);
    if (comb_bits > 0 && comb_bits <= 6) {
        fprintf(out, "integer _tb_idx;\n");
    }
    for (int i = 0; i < port_count; i++) {
        if (!ports[i].is_output) {
            if (ports[i].width > 1) fprintf(out, "reg [%d:0] %s;\n", ports[i].width - 1, ports[i].name);
            else fprintf(out, "reg %s;\n", ports[i].name);
        }
    }
    for (int i = 0; i < port_count; i++) {
        if (ports[i].is_output) {
            if (ports[i].width > 1) fprintf(out, "wire [%d:0] %s;\n", ports[i].width - 1, ports[i].name);
            else fprintf(out, "wire %s;\n", ports[i].name);
        }
    }

    fprintf(out, "\n%s uut (\n", mod_name);
    for (int i = 0; i < port_count; i++) {
        fprintf(out, "    .%s(%s)%s\n", ports[i].name, ports[i].name, (i == port_count - 1) ? "" : ",");
    }
    fprintf(out, ");\n\n");

    if (has_clk) {
        for (int i = 0; i < port_count; i++) {
            if (ports[i].is_clk) {
                fprintf(out, "initial %s = 0;\n", ports[i].name);
                fprintf(out, "always #5 %s = ~%s;\n\n", ports[i].name, ports[i].name);
            }
        }
    }

    fprintf(out, "initial begin\n");
    fprintf(out, "    $dumpfile(\"%s.vcd\");\n", mod_name);
    fprintf(out, "    $dumpvars(0, tb_%s);\n", mod_name);

    /* Truth table header */
    fprintf(out, "    $display(\"");
    for (int i = 0; i < port_count; i++) {
        if (!ports[i].is_output) fprintf(out, "%s ", ports[i].name);
    }
    fprintf(out, "| ");
    for (int i = 0; i < port_count; i++) {
        if (ports[i].is_output) fprintf(out, "%s ", ports[i].name);
    }
    fprintf(out, "\");\n");
    fprintf(out, "    $display(\"");
    for (int i = 0; i < port_count; i++) fprintf(out, "----");
    fprintf(out, "--\");\n");

    /* Truth table rows */
    fprintf(out, "    $monitor(\"");
    for (int i = 0; i < port_count; i++) {
        if (!ports[i].is_output) fprintf(out, "%%b ");
    }
    fprintf(out, "| ");
    for (int i = 0; i < port_count; i++) {
        if (ports[i].is_output) fprintf(out, "%%b ");
    }
    fprintf(out, "\", ");
    for (int i = 0; i < port_count; i++) {
        if (!ports[i].is_output) fprintf(out, "%s, ", ports[i].name);
    }
    int out_idx = 0, out_total = 0;
    for (int i = 0; i < port_count; i++) if (ports[i].is_output) out_total++;
    for (int i = 0; i < port_count; i++) {
        if (ports[i].is_output) {
            out_idx++;
            fprintf(out, "%s%s", ports[i].name, (out_idx == out_total) ? "" : ", ");
        }
    }
    fprintf(out, ");\n\n");

    if (has_rst) {
        for (int i = 0; i < port_count; i++) {
            if (ports[i].is_rst) {
                int assert_val = is_active_low_reset(ports[i].name) ? 0 : 1;
                fprintf(out, "    %s = %d;\n", ports[i].name, assert_val);
            }
        }
        fprintf(out, "    #10;\n");
        for (int i = 0; i < port_count; i++) {
            if (ports[i].is_rst) {
                int release_val = is_active_low_reset(ports[i].name) ? 1 : 0;
                fprintf(out, "    %s = %d;\n", ports[i].name, release_val);
            }
        }
    }

    if (comb_bits > 0) {
        int first = 1;
        char concat[1024] = "{";
        for (int i = 0; i < port_count; i++) {
            if (!ports[i].is_output && !ports[i].is_clk && !ports[i].is_rst) {
                if (!first) strcat(concat, ", ");
                strcat(concat, ports[i].name);
                first = 0;
            }
        }
        strcat(concat, "}");

        if (comb_bits <= 6) {
            int max_val = (1 << comb_bits) - 1;
            fprintf(out, "    for (_tb_idx = 0; _tb_idx <= %d; _tb_idx = _tb_idx + 1) begin\n", max_val);
            fprintf(out, "        %s = _tb_idx[%d:0];\n", concat, comb_bits - 1);
            fprintf(out, "        #10;\n");
            fprintf(out, "    end\n");
        } else {
            fprintf(out, "    repeat (20) begin\n");
            fprintf(out, "        %s = $random;\n", concat);
            fprintf(out, "        #10;\n");
            fprintf(out, "    end\n");
        }
    } else {
        fprintf(out, "    #200;\n");
    }

    fprintf(out, "\n    $finish;\n");
    fprintf(out, "end\n\nendmodule\n");
    fclose(out);
    printf("Generated: %s\n", out_path);
    return 0;
}
