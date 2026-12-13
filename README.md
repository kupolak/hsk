# HSK

A Ruby gem for Chinese text analysis against the HSK word lists: word and character levels, pinyin, text difficulty
and Anki export. The sibling of the [jlpt](https://github.com/kupolak/jlpt) gem for Japanese.

The data is [complete-hsk-vocabulary](https://github.com/drkameleon/complete-hsk-vocabulary) (11,470 words, MIT):
HSK 2.0 (`:old`, levels 1-6), HSK 3.0 (`:new`, levels 1-7, where 7 is the 7-9 band) and its revision (`:newest`).

## Installation

```ruby
gem "hsk"
```

## Usage

```ruby
require "hsk"

HSK.level("爱好")                     # => 1      (HSK 3.0 by default)
HSK.level("爱好", standard: :old)     # => 3
HSK.lookup("愛好").word               # => "爱好" (traditional forms work too)
HSK.lookup("爱好").meanings.first     # => "to like"
HSK.lookup("爱好").pinyin             # => ["ài hào"]

result = HSK.analyze("我喜欢学习汉语。他每天都在图书馆看书。")
result.level      # => 1   the lowest level whose words cover 90% of the text
result.levels     # => {1=>11, 3=>1}   running words by level, nil = outside the lists
result.coverage   # => {1=>0.917, 2=>0.917, 3=>1.0, ...}
result.unknown    # => []  words outside the lists

HSK.pinyin("我喜欢学习汉语。")               # => "我(wǒ)喜欢(xǐ huan)学习(xué xí)汉语(Hàn yǔ)。"
HSK.pinyin("我喜欢", format: :html)          # => "<ruby>我<rt>wǒ</rt></ruby>..."
HSK::Anki.tsv(text, above: 3)                 # words above HSK 3 as word / pinyin / meaning / level

HSK.standard = :old                           # switch the default standard
```

Words are split by forward maximum matching against the lists: the longest listed word wins, and characters outside
the lists stand alone. A character's level is the level of the first word that uses it.

## CLI

```bash
hsk analyze "我喜欢学习汉语。"          # level, words by level, coverage
hsk analyze -f json article.txt
hsk pinyin -f html article.txt
hsk lookup 爱好
hsk export -a 3 article.txt > anki.tsv   # words above HSK 3
hsk analyze -s old -                      # HSK 2.0, text from stdin
```

## Development

```bash
bundle install
rake test
rake data     # rebuild lib/hsk/data/words.json after updating data/complete.min.json
```

## License

MIT. The word lists are by Yanis Zafirópulos, MIT, see `data/LICENSE-complete-hsk-vocabulary`.
