# ⌨️ Cheat Sheet Emacs

Leader key = **SPC** (tekan → popup tunjuk semua shortcut live).
Nak tukar shortcut? Semua duduk dalam `~/cod/mydotfiles/emacs/lisp/my-keys.el` — setiap seksyen kat bawah ni ada nama map dia dalam file tu.

---

## 🧭 Navigate (macam nvim)

| Key | Fungsi |
|-----|--------|
| `h j k l` | kiri / bawah / atas / kanan |
| `gg` / `G` | mula / hujung file |
| `w` `b` `e` | lompat perkataan |
| `0` / `$` | mula / hujung baris |
| `C-d` / `C-u` | scroll setengah |
| `C-v` / `C-e` / `C-y` | page down / scroll line |
| `f{c}` / `F{c}` | lompat ke huruf |
| `%` | pasangan bracket `{}` `()` `[]` |

## ✂️ Edit & delete

| Key | Fungsi |
|-----|--------|
| `a` / `i` | insert / append (swap macam init.vim kau) |
| `x` | delete huruf |
| `dw` `dd` `D` | delete word / line / sampai hujung |
| `diw` `daw` `di"` `da{` | delete ikut text object |
| `S-Tab` / `Backspace` | indent / unindent |
| `u` / `C-r` | undo / redo |
| `y` `p` `P` | yank / paste |
| `C-w` `M-w` `C-y` | cut / copy / paste (style Emacs) |
| `:` | ex command (`:w` `:q` `:%s/old/new/g`) |

## 🗂 Files & buffers — `my/leader-file-map` + `my/leader-buffer-map`

| Shortcut | Fungsi | Standard Emacs |
|----------|--------|----------------|
| `SPC f f` | buka file (fuzzy) | `C-x C-f` |
| `SPC f r` | file recent | |
| `SPC f s` | save | `C-x C-s` |
| `SPC f R` | rename file | `C-x C-w` (save-as) |
| `SPC SPC` | tukar buffer (senarai semua) | `C-x b` |
| `SPC b b` | pilih buffer | |
| `SPC b k` | tutup buffer | `C-x k` |
| `SPC b n` / `SPC b p` | buffer seterusnya / sebelum | |
| `SPC d d` | dired = `ls -la` | `C-x d` |
| `SPC d j` | dired folder file semasa | |
| `gf` | buka `file:line` kat cursor (guna kat error!) | |

**Dired (file manager):** `RET` buka file · `l`/`h` masuk/keluar folder · `C-x C-q` edit listing macam text (rename, chmod) · `C-c C-c` apply · `R` rename · `C` copy · `D` delete · `+` folder baru · `m` mark · `Q` batch replace · `TAB` expand folder · `H` sembunyi dotfiles

## 💻 Terminal — `my/leader-map` (`'`) + `my/leader-open-map` + `my/leader-tools-map`

| Shortcut | Fungsi |
|----------|--------|
| `SPC '` | toggle vterm (sembunyi / buka balik) |
| `SPC o t` | vterm dalam folder file semasa |
| `SPC t n` | terminal baru (multi-vterm) |
| `ESC ESC` | dari vterm → vim-normal mode (boleh copy output!) |

## 🔍 Search

| Key | Fungsi |
|-----|--------|
| `/` `?` `n` `N` | cari (vim style) |
| `C-s` `C-r` | isearch — cari taip terus, `RET` jump |
| `SPC /` | ripgrep dalam projek |

## 🪟 Windows & tabs — `my/leader-window-map` + seksyen Tabs

| Shortcut | Fungsi |
|----------|--------|
| `SPC w v` / `SPC w s` | split kanan / bawah |
| `SPC w h/j/k/l` | pindah antara window |
| `SPC w c` / `SPC w o` | tutup window / maximize |
| `gt` / `gT` | tab seterusnya / sebelum |
| `g1` `g2` ... `g5` | terus ke tab n |
| `SPC t t` | tab baru |
| `SPC t c` | tutup tab |
| `SPC t o` | tutup tab lain (tinggal tab ni je) |

## 🐛 Code & errors — `my/leader-code-map` + seksyen Error navigation

| Shortcut | Fungsi |
|----------|--------|
| `SPC c c` / `SPC c r` | compile / recompile |
| `]e` / `[e` | next / prev error → **tekan `RET` terus ke line tu** |
| `]d` / `[d` | next / prev diagnostic (flymake) |
| `]b` / `[b` | next / prev buffer |
| `SPC c f` | format buffer (LSP) |
| `SPC c a` | code action |
| `SPC c R` | rename symbol |

## 📝 Notes (file `.md`) — `my/leader-notes-map`

| Shortcut | Fungsi |
|----------|--------|
| `/` | slash commands: `/h1` `/date` `/time` `/todo` `/table` `/code`... |
| `[[` | wikilink (popup semua note dalam vault) |
| `SPC n d` | daily note |
| `SPC n t` | insert template |
| `SPC n s` | search vault |
| `SPC n b` | backlinks (note yang sebut note ni) |
| `SPC n n` | note baru |
| `SPC t m` | render mode (sembunyi `#` → macam Obsidian) |

## 🚪 Umum — `my/leader-map` (root)

| Shortcut | Fungsi |
|----------|--------|
| `SPC x` | M-x (cari apa-apa command) |
| `SPC q` | quit (terus, takde y/n) |
| `SPC t w` / `SPC t l` | toggle whitespace / line numbers |
| `ESC` / `C-g` | **keluar dari mana-mana prompt** (find-file, slash command, dll) |

## 📌 Nota penting

- `find-file` atas **folder** = buka Dired — itu normal, bukan error (`h`/`l` untuk naik/masuk, `f`/`RET` = buka file)
- `SPC` leader jalan dalam **Dired** & semua buffer (takde dah kes "SPC f f tak jadi")
- Dired: `d` = tanda je, `x` = baru padam (tanya confirm)
- Delete = **terus ke recycle bin** (tanpa tanya) — boleh restore dari Trash kalau tersilap
- **Autosave dimatikan** — tiada file `#...#`, tiada prompt "recover auto-saved file"

---

# 🛠 Cara tukar shortcut (my-keys.el)

Buka `~/cod/mydotfiles/emacs/lisp/my-keys.el`. Setiap shortcut = satu baris dalam satu map.

**Contoh 1 — tambah shortcut baru.** Nak `SPC o f` = find file:

```elisp
(defvar-keymap my/leader-open-map
  :doc "Open"
  "t" #'my/vterm-here
  "f" #'find-file)        ;; ← tambah baris ni
```

**Contoh 2 — tukar key.** Nak `SPC d d` jadi `SPC d e`:

```elisp
(defvar-keymap my/leader-dired-map
  :doc "Dired"
  "e" #'dired              ;; ← tukar "d" kepada "e"
  "j" #'dired-jump)
```

**Contoh 3 — tukar function.** Nak `SPC q` tanya dulu sebelum quit:

```elisp
"q"   #'save-buffers-kill-emacs    ;; ← tukar kepada:
"q"   #'kill-emacs
```

Lepas edit: buka semula Emacs (`emq` lepas tu `em`) — atau buka my-keys.el, tekan `M-x eval-buffer` (terus apply tanpa restart).
Tak pasti function apa yang ada? `M-x describe-function` / `M-x describe-key`.
