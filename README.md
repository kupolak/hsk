# HSK

A Ruby gem for Chinese text against the HSK word lists: word and character levels, pinyin, how hard a text is, and
Anki export. The sibling of the [jlpt](https://github.com/kupolak/jlpt) gem for Japanese.

## Word lists

12,309 words in three standards:

| Standard | Lists | Levels |
|---|---|---|
| `:new` (default) | HSK 3.0, the grading standard of 2021 (GF0025-2021) | 1-6, and 7 for the 7-9 band |
| `:newest` | HSK 3.0, the exam syllabus of 2025 | 1-6, and 7 for the 7-9 band |
| `:old` | HSK 2.0 | 1-6 |

Each word has its levels, its readings with their meanings, the HSK reading first (都 dōu, not the surname Dū),
its traditional forms, parts of speech and a frequency rank.

## Installation

```ruby
gem "hsk"
```

## Usage

```ruby
require "hsk"

HSK.level("爱好")                     # => 1
HSK.level("爱好", standard: :old)     # => 3
HSK.lookup("愛好").word               # => "爱好" (traditional forms work too)

entry = HSK.lookup("都")
entry.pinyin                          # => ["dōu", "dū", "Dū"]  the HSK reading first
entry.meanings.first                  # => "all; both; entirely"  meanings of that reading
entry.forms.last                      # => ["Dū", ["surname Du"]]  every reading with its meanings
entry.levels                          # => {"new" => 1, "old" => 1, "newest" => 1}
HSK::Dictionary.words(1).size         # => 506  every HSK 1 word, most frequent first

result = HSK.analyze("我喜欢学习汉语。他每天都在图书馆看书。")
result.level      # => 1   the lowest level whose words cover 90% of the text (analyze(text, coverage: 0.95) asks more)
result.levels     # => {1 => 11, 3 => 1}   running words by level, nil = outside the lists
result.coverage   # => {1 => 0.9166666666666666, 2 => 0.9166666666666666, 3 => 1.0, ...}
result.unknown    # => []  words outside the lists; unknown(above: 2) adds the words above level 2
result.characters # => {1 => 16, 3 => 1}

HSK.pinyin("我们都是好朋友。")         # => "我们(wǒ men)都(dōu)是(shì)好(hǎo)朋友(péng you)。"
HSK.pinyin("我", format: :html)       # => "<ruby>我<rt>wǒ</rt></ruby>"
HSK::Anki.tsv("这个东西很便宜。", above: 1)  # => "便宜\tpián yi\tcheap; inexpensive; small advantages\tHSK2"

HSK.standard = :newest                # switch the default standard
```

Words are split by forward maximum matching against the lists: the longest listed word wins, and characters outside
the lists stand alone. A character's level is the level of the first word that uses it. Pinyin is per word, with
citation tones (一 yī, 不 bù).

## CLI

```bash
hsk analyze "我喜欢学习汉语。"          # level, words by level, coverage
hsk analyze -f json article.txt
hsk pinyin -f html article.txt
hsk lookup 都
hsk export -a 3 article.txt > anki.tsv   # words above HSK 3
hsk analyze -s newest -                   # 2025 syllabus, text from stdin
```

## Development

```bash
bundle install
rake test
rake data   # clones the sources and rebuilds lib/hsk/data/words.json; data/SOURCE records their commits
```

The word lists are built from:

- [complete-hsk-vocabulary](https://github.com/drkameleon/complete-hsk-vocabulary) by Yanis Zafirópulos (MIT):
  the words, levels, readings, meanings, parts of speech and frequency ranks;
- [HSK-3.0-words-list](https://github.com/krmanik/HSK-3.0-words-list), compiled from the official lists: the 839 words
  of the 2025 syllabus complete-hsk-vocabulary lacks, and the HSK readings of the 2025 syllabus and the 2021 standard;
- [hsk-vocabulary](https://github.com/clem109/hsk-vocabulary) by Clement Venard (MIT): the HSK 2.0 readings.

## License

The code is MIT. The word lists in `lib/hsk/data` carry meanings from [CC-CEDICT](https://cc-cedict.org), under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/); the MIT licenses of the sources are in `data/`.
