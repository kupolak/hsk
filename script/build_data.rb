#!/usr/bin/env ruby
# frozen_string_literal: true

# Builds lib/hsk/data/words.json, the word lists the gem reads, from three sources:
#   drkameleon/complete-hsk-vocabulary  every word of HSK 2.0, the HSK 3.0 standard (2021) and the HSK 3.0 syllabus (2025):
#                                       levels, CC-CEDICT readings and meanings, parts of speech, frequency rank
#   krmanik/HSK-3.0-words-list          the 2025 syllabus in full with its readings (complete-hsk-vocabulary lacks 839 of
#                                       its words), and the readings of the 2021 standard
#   clem109/hsk-vocabulary              the official readings of HSK 2.0
# A word's HSK reading goes first, so pinyin and Anki cards say 都 dōu, not the surname Dū. The readings are trusted in
# that order: 2025 syllabus, HSK 2.0, then the 2021 list, whose pinyin column is machine-made (便宜 "biànyí", 脏 "zàng").
#   ruby script/build_data.rb                                    # shallow-clones the sources into a temporary directory
#   ruby script/build_data.rb COMPLETE_DIR KRMANIK_DIR CLEM_DIR  # or reads clones you already have
require "cgi/escape"
require "json"
require "tmpdir"

Encoding.default_external = Encoding::UTF_8
ROOT = File.expand_path("..", __dir__)
REPOS = { "https://github.com/drkameleon/complete-hsk-vocabulary" => [],
          "https://github.com/krmanik/HSK-3.0-words-list" => ["New HSK (2021)/HSK List (Meaning)", "New HSK (2025)/Anki xiehanzi"],
          "https://github.com/clem109/hsk-vocabulary" => ["hsk-vocab-json"] }.freeze
CODES = { "n" => "new", "o" => "old", "t" => "newest" }.freeze
# Meanings that only point elsewhere: a form made of them alone goes last.
NOISE = /\A(?:(?:old |archaic )?variant of|see |used in|surname )/i

def clone(dir)
  REPOS.each_with_index.map do |(url, folders), i|
    path = File.join(dir, i.to_s)
    system("git", "clone", "-q", "--depth", "1", "--filter=blob:none", "--sparse", "#{url}.git", path, exception: true)
    system("git", "-C", path, "sparse-checkout", "set", *folders, exception: true) unless folders.empty?
    path
  end
end

def key(pinyin) = pinyin.unicode_normalize(:nfc).downcase.gsub(/[\s'’·-]/, "")
def text(html) = CGI.unescapeHTML(html.gsub(/<[^>]+>/, "")).gsub(/\s+/, " ").strip

def build(complete, krmanik, clem)
  readings = Hash.new { |hash, word| hash[word] = [] } # word => [[source rank, level, pinyin]], in file order
  levels = Hash.new { |hash, standard| hash[standard] = {} }
  syllabus = {}
  scripts = Hash.new { |hash, word| hash[word] = [] } # word => traditional forms the official lists give
  add = lambda do |standard, rank, word, level, pinyin|
    readings[word] << [rank, level, pinyin]
    levels[standard][word] = [levels[standard][word], level].compact.min
  end
  Dir[File.join(krmanik, "New HSK (2021)/HSK List (Meaning)/HSK *.tsv")].each do |file|
    File.foreach(file) do |line|
      traditional, word, pinyin = line.chomp.split("\t")
      next unless pinyin

      add.("new", 2, word, File.basename(file)[/\d+/].to_i, pinyin)
      scripts[word] << traditional
    end
  end
  Dir[File.join(krmanik, "New HSK (2025)/Anki xiehanzi/HSK_Level_*.txt")].each do |file|
    File.foreach(file) do |line|
      word, traditional, pinyin, _, level, _, _, html = line.chomp.split("\t")
      add.("newest", 0, word, level.to_i, pinyin) # "7-9" and "4（5）" (first listed at 4) both read as their first number
      syllabus[word] ||= [traditional, html, pinyin]
      scripts[word] << traditional
    end
  end
  Dir[File.join(clem, "hsk-vocab-json/hsk-level-*.json")].each do |file|
    JSON.parse(File.read(file)).each { |row| add.("old", 1, row["hanzi"], file[/(\d)\.json\z/, 1].to_i, row["pinyin"]) }
  end
  abort "sources not found: #{[complete, krmanik, clem].join(', ')}" if levels.size < 3

  words = JSON.parse(File.read(File.join(complete, "complete.min.json"))).to_h do |entry|
    levels_of = entry["l"].each_with_object({}) { |tag, out| out[CODES.fetch(tag[0])] = [out[CODES.fetch(tag[0])], tag[1..].to_i].compact.min }
    [entry["s"], { levels: levels_of, forms: entry["f"].map { |form| [form.dig("i", "y"), form["m"], form["t"]] },
                   traditional: entry["f"].map { |form| form["t"] }, pos: entry["p"], frequency: entry["q"] }]
  end
  syllabus.each do |word, (traditional, html, pinyin)|
    next if words[word]

    forms = html.scan(%r{<span class="pinYinWrapper">(.*?)</span>\s*</span>\s*<ul>(.*?)</ul>}m)
                .map { |pinyin, list| [text(pinyin), list.scan(%r{<li>(.*?)</li>}m).map { |(item)| text(item) }, traditional] }
    forms = [[pinyin, [], traditional]] if forms.empty? # 口哨儿, 绕远儿: no dictionary entry
    words[word] = { levels: {}, forms:, traditional: [traditional], pos: [], frequency: nil } # krmanik counts, the dataset ranks
  end
  levels.each { |standard, list| list.each { |word, level| words[word][:levels][standard] ||= level if words[word] } }

  data = words.to_h do |word, row|
    wanted = readings[word].each_with_index.sort_by { |(rank, level, _), i| [rank, level, i] }.map { |(_, _, pinyin), _| key(pinyin) }.uniq
    # The HSK reading, then common nouns before names, real meanings before cross-references, the official list's
    # traditional form (只 zhī: 隻, the classifier, not 秖), fuller entries.
    forms = row[:forms].each_with_index.sort_by do |(pinyin, meanings, traditional), i|
      [wanted.index(key(pinyin)) || wanted.size, pinyin.match?(/\A\p{Lu}/) ? 1 : 0, meanings.all? { |meaning| meaning.match?(NOISE) } ? 1 : 0,
       scripts[word].include?(traditional) ? 0 : 1, -meanings.size, i]
    end
    forms = forms.map(&:first).group_by(&:first).map { |pinyin, same| [pinyin, same.flat_map { |form| form[1] }.uniq] }
    [word, { "l" => CODES.values.filter_map { |standard| [standard, row[:levels][standard]] if row[:levels][standard] }.to_h,
             "f" => forms, "t" => (row[:traditional] - [word]).uniq, "pos" => row[:pos], "q" => row[:frequency] }]
  end
  File.write(File.join(ROOT, "lib/hsk/data/words.json"), JSON.generate(data))
  File.write(File.join(ROOT, "data/SOURCE"), REPOS.keys.zip([complete, krmanik, clem]).map { |url, dir|
    "#{url} #{IO.popen(['git', '-C', dir, 'log', '-1', '--format=%H %cs'], err: File::NULL, &:read).strip}\n"
  }.join)
  puts "#{data.size} words"
end

ARGV.length == 3 ? build(*ARGV) : Dir.mktmpdir { |dir| build(*clone(dir)) }
