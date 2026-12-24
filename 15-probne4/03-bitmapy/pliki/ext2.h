/* Struktury dyskowe systemu plikow ext2 (rewizja 1), wersja uproszczona do zadan modulu 11.
 * Opis formatu: https://www.nongnu.org/ext2-doc/ext2.html (na kolokwium nie bedzie internetu,
 * dlatego najwazniejsze informacje sa w komentarzach ponizej).
 *
 * Wszystkie liczby na dysku sa zapisane w porzadku little-endian (tak jak na x86-64),
 * wiec struktury mozna czytac bezposrednio przez pread.
 */
#pragma once
#include <stdint.h>

#define EXT2_SB_OFFSET 1024 /* superblok zaczyna sie zawsze 1024 bajty od poczatku obrazu */
#define EXT2_MAGIC 0xEF53
#define EXT2_ROOT_INO 2     /* katalog glowny ma zawsze i-wezel numer 2 */
#define EXT2_NDIR 12        /* liczba adresow bezposrednich w i-wezle */

/* Superblok: poczatek struktury (calosc ma 1024 bajty, reszta nie jest potrzebna). */
typedef struct {
  uint32_t s_inodes_count;      /*  0: liczba i-wezlow */
  uint32_t s_blocks_count;      /*  4: liczba blokow */
  uint32_t s_r_blocks_count;    /*  8: bloki zarezerwowane dla roota */
  uint32_t s_free_blocks_count; /* 12: wolne bloki */
  uint32_t s_free_inodes_count; /* 16: wolne i-wezly */
  uint32_t s_first_data_block;  /* 20: numer bloku z superblokiem (1 dla blokow 1 KiB, 0 dla wiekszych) */
  uint32_t s_log_block_size;    /* 24: rozmiar bloku = 1024 << s_log_block_size */
  uint32_t s_log_frag_size;     /* 28 */
  uint32_t s_blocks_per_group;  /* 32: bloki w grupie */
  uint32_t s_frags_per_group;   /* 36 */
  uint32_t s_inodes_per_group;  /* 40: i-wezly w grupie */
  uint32_t s_mtime;             /* 44 */
  uint32_t s_wtime;             /* 48 */
  uint16_t s_mnt_count;         /* 52 */
  uint16_t s_max_mnt_count;     /* 54 */
  uint16_t s_magic;             /* 56: EXT2_MAGIC */
  uint16_t s_state;             /* 58 */
  uint16_t s_errors;            /* 60 */
  uint16_t s_minor_rev_level;   /* 62 */
  uint32_t s_lastcheck;         /* 64 */
  uint32_t s_checkinterval;     /* 68 */
  uint32_t s_creator_os;        /* 72 */
  uint32_t s_rev_level;         /* 76: rewizja (1) */
  uint16_t s_def_resuid;        /* 80 */
  uint16_t s_def_resgid;        /* 82 */
  uint32_t s_first_ino;         /* 84: pierwszy i-wezel dla zwyklych plikow (11) */
  uint16_t s_inode_size;        /* 88: rozmiar i-wezla na dysku (128 albo wiecej) */
  uint16_t s_block_group_nr;    /* 90 */
  uint32_t s_feature_compat;    /* 92 */
  uint32_t s_feature_incompat;  /* 96 */
  uint32_t s_feature_ro_compat; /* 100 */
  uint8_t s_uuid[16];           /* 104 */
  char s_volume_name[16];       /* 120: etykieta (nie musi konczyc sie '\0') */
} ext2_super_t;

/* Deskryptor grupy blokow (32 bajty). Tablica deskryptorow zaczyna sie w bloku
 * s_first_data_block + 1, czyli zaraz po bloku z superblokiem. */
typedef struct {
  uint32_t bg_block_bitmap;      /*  0: numer bloku z bitmapa zajetych blokow */
  uint32_t bg_inode_bitmap;      /*  4: numer bloku z bitmapa zajetych i-wezlow */
  uint32_t bg_inode_table;       /*  8: numer pierwszego bloku tablicy i-wezlow */
  uint16_t bg_free_blocks_count; /* 12 */
  uint16_t bg_free_inodes_count; /* 14 */
  uint16_t bg_used_dirs_count;   /* 16 */
  uint16_t bg_pad;               /* 18 */
  uint32_t bg_reserved[3];       /* 20 */
} ext2_group_t;

/* I-wezel: pierwsze 128 bajtow (na dysku zajmuje s_inode_size bajtow).
 * I-wezel numer n (numerujemy od 1!) lezy w grupie (n - 1) / s_inodes_per_group
 * na pozycji (n - 1) % s_inodes_per_group tablicy i-wezlow tej grupy. */
typedef struct {
  uint16_t i_mode;        /*  0: typ (gorne 4 bity) i prawa, jak st_mode */
  uint16_t i_uid;         /*  2 */
  uint32_t i_size;        /*  4: rozmiar w bajtach */
  uint32_t i_atime;       /*  8 */
  uint32_t i_ctime;       /* 12 */
  uint32_t i_mtime;       /* 16 */
  uint32_t i_dtime;       /* 20 */
  uint16_t i_gid;         /* 24 */
  uint16_t i_links_count; /* 26 */
  uint32_t i_blocks;      /* 28: liczba zajetych jednostek po 512 B */
  uint32_t i_flags;       /* 32 */
  uint32_t i_osd1;        /* 36 */
  uint32_t i_block[15];   /* 40: [0..11] bloki bezposrednie, [12] blok posredni,
                                    [13] podwojnie posredni, [14] potrojnie posredni.
                                    0 oznacza dziure. Blok posredni to tablica numerow blokow
                                    (uint32_t), ktora miesci rozmiar_bloku / 4 adresow. */
  uint32_t i_generation;  /* 100 */
  uint32_t i_file_acl;    /* 104 */
  uint32_t i_size_high;   /* 108 */
  uint32_t i_faddr;       /* 112 */
  uint8_t i_osd2[12];     /* 116 */
} ext2_inode_t;

/* Dowiazanie symboliczne krotsze niz 60 bajtow ("szybkie") trzyma cel bezposrednio
 * w tablicy i_block (bez zadnego bloku danych, i_blocks == 0). Dluzsze trzyma cel
 * w zwyklym bloku danych, jak plik. */
#define EXT2_FAST_SYMLINK_MAX 60

/* Wpis katalogu. Katalog to plik zlozony z blokow, a kazdy blok to ciag wpisow:
 * nastepny wpis zaczyna sie rec_len bajtow dalej. Wpis z inode == 0 jest pusty (usuniety).
 * Nazwa NIE konczy sie '\0' -- jej dlugosc to name_len. Wpisy nie przekraczaja granicy bloku. */
typedef struct {
  uint32_t inode;    /* 0: numer i-wezla */
  uint16_t rec_len;  /* 4: dlugosc calego wpisu (do nastepnego) */
  uint8_t name_len;  /* 6: dlugosc nazwy */
  uint8_t file_type; /* 7: 1 plik, 2 katalog, 3 urz. znakowe, 4 blokowe, 5 fifo, 6 gniazdo, 7 dowiazanie */
  char name[255];    /* 8: nazwa (name_len bajtow) */
} ext2_dirent_t;
