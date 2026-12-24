# Word lists of the other languages (2026-12-23)

data/words/<code>/ (fr es de pt it...) are generated, CC BY-SA 4.0 (see NOTICE.txt in each folder):

```bash
# 1. frequency list (FrequencyWords by Hermit Dave, CC BY-SA 4.0)
curl -sSL -o freq_it.txt https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/it/it_50k.txt
# 2. the language's own Wiktionary, extracted by wiktextract (kaikki.org), streamed and filtered
curl -sSL https://kaikki.org/dictionary/downloads/it/it-extract.jsonl.gz | gzip -dc | node filter_extract.js it freq_it.txt it_words.tsv
# 3. the game files (design words, accepted words, definitions, NOTICE)
node build_lang.js it it_words.tsv ../../data/words/it
```

blocked_<code>.txt: words never used (offensive or not family friendly); definitions about sex or drugs
are dropped by filter_extract.js. Once a language is released its design lists are APPEND ONLY.

## Languages without Latin letters: ar, hi, zh, ja (one character per tile)

```bash
# frequency: FrequencyWords ar_50k, zh_cn_50k, hi_full, ja_full
# words: ja and zh from their own Wiktionary (downloads/<l>/<l>-extract.jsonl.gz),
#        ar and hi from the English Wiktionary (kaikki.org/dictionary/<Lang>/kaikki.org-dictionary-<Lang>.jsonl)
node filter_script.js ja freq_ja.txt ja-extract.jsonl.gz ja_words.tsv   # rank, tiles joined by |, pos, definition
node build_script.js ja ja_words.tsv ../../data/words/ja
```

- ar: harakat stripped, alef forms unified; words stored in tile order (left to right, reversed); a spelling
  that is also a particle (على, من...) is dropped; adverb and noun readings before the bare verb root.
- hi: one akshara (grapheme cluster) per tile, stored as private-use characters U+E000 + i; tiles.txt maps them back.
- zh: simplified form of each entry; a word ranks as its rarest character (the list has few long words).
  Definitions stay as written in the Chinese Wiktionary (often traditional characters).
- ja: words in hiragana (reading), definition "漢字：gloss".
- hi and zh have fewer than 600 words of 5 tiles: their boards stay 4 columns wide (PuzzleGen.max_cols).

### Latin languages: English words and first names (2026-12-23)

Subtitles are full of English words and names (YOU, OKAY, TOM), and the target Wiktionary often has a
rare entry for them (CAT "jazz musician"). After filter_extract.js:

```bash
curl -sSL -o freq_en.txt https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/en/en_50k.txt
node tidy_tsv.js fr_words.tsv freq_fr.txt freq_en.txt fr_tidy.tsv   # drops words 6.5x more frequent in English subtitles
node build_lang.js fr fr_tidy.tsv ../../data/words/fr
```
filter_extract.js also skips senses that are a language, a letter, a symbol or an abbreviation.

### Inflected forms a player may form (2026-12-24)

```bash
gzip -dc fr-extract.jsonl.gz | node accept_extract.js fr freq_fr.txt fr_accept.txt   # plurals, conjugations
node build_lang.js fr fr_tidy.tsv ../../data/words/fr fr_accept.txt
```
Always pass the accept file (4th argument), otherwise the plurals and conjugations are lost. Put every vulgar
form in blocked_<code>.txt, not only the base word. Tests by part: `run_tests.gd -- core`, `-- fr`, `-- ar`...
