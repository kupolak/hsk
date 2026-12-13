# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
require_relative "../lib/hsk"

class HSKTest < Minitest::Test
  def test_looks_up_words_by_simplified_and_traditional_form
    assert_equal 1, HSK.level("爱好")
    assert_equal 3, HSK.level("爱好", standard: :old)
    assert_equal 3, HSK.level("爱好", standard: "old")
    assert_equal "爱好", HSK.lookup("愛好").word
    assert_equal "ài hào", HSK::Dictionary.pinyin("爱好")
    assert_nil HSK.lookup("不存在的词语")
  end

  def test_every_word_has_a_level_and_a_reading
    HSK::Dictionary.longest # loads the lists
    words = HSK::Dictionary.instance_variable_get(:@words)
    assert_operator words.size, :>, 12_000
    assert(words.each_value.all? { |entry| !entry.levels.empty? && !entry.forms.empty? })
  end

  def test_the_hsk_reading_comes_first
    { "都" => "dōu", "还" => "hái", "中" => "zhōng", "要" => "yào", "看" => "kàn", "几" => "jǐ", "长" => "cháng",
      "教" => "jiāo", "脏" => "zāng", "东西" => "dōng xi", "便宜" => "pián yi" }.each do |word, pinyin|
      assert_equal pinyin, HSK::Dictionary.pinyin(word), word
    end
    assert_equal "thing", HSK.lookup("东西").meanings.first
    assert_equal "to be", HSK.lookup("当").meanings.first
    assert_includes HSK.lookup("都").pinyin, "dū"
  end

  def test_has_the_whole_2025_syllabus
    assert_equal 7, HSK.level("营销", standard: :newest)
    assert_nil HSK.level("营销")
    assert_equal 5, HSK.level("称", standard: :old)
  end

  def test_rejects_an_unknown_standard
    assert_raises(ArgumentError) { HSK.level("爱好", standard: :hsk4) }
    assert_raises(ArgumentError) { HSK.analyze("我", standard: nil) }
    assert_raises(ArgumentError) { HSK.standard = :bogus }
  end

  def test_tokenizes_by_the_longest_listed_word
    assert_equal %w[我 喜欢 学习 汉语 。], HSK.tokenize("我喜欢学习汉语。").map(&:text)
    assert_equal ["Hello", " ", "世界"], HSK.tokenize("Hello 世界").map(&:text)
    assert_equal %w[我 在 學習 中文 ，], HSK.tokenize("我在學習中文，").map(&:text), "traditional text"
    assert_equal ["2024", "年", "😀"], HSK.tokenize("2024年😀").map(&:text)
    assert_equal %w[我 喜欢], HSK.tokenize("我喜欢".encode("GBK")).map(&:text), "any convertible encoding"
    assert_equal %w[我 喜欢], HSK.tokenize("我喜欢".b).map(&:text), "bytes, as Net::HTTP gives them"
  end

  def test_analysis_finds_the_level_that_covers_the_text
    result = HSK.analyze("我喜欢学习汉语。他每天都在图书馆看书。")
    assert_equal 1, result.level
    assert_in_delta 1.0, result.coverage[7]
    assert_equal result.words.length, result.levels.values.sum
    assert_equal 6, HSK.analyze("我", standard: :old).coverage.keys.max
    assert_nil HSK.analyze("").level
  end

  def test_characters_get_the_level_of_their_first_word
    assert_equal 1, HSK::Dictionary.character_level("我")
    assert_equal 1, HSK::Dictionary.character_level("學"), "traditional"
    assert_equal({ 1 => 5 }, HSK.analyze("我學習中文").characters)
  end

  def test_pinyin_and_anki_export
    assert_equal "我(wǒ)都(dōu)喜欢(xǐ huan)。", HSK.pinyin("我都喜欢。")
    assert_equal "<ruby>我<rt>wǒ</rt></ruby>&lt;", HSK.pinyin("我<", format: :html)
    rows = HSK::Anki.tsv("他想参加考试。", above: 1).split("\n").map { |row| row.split("\t") }
    refute_empty rows
    assert(rows.all? { |row| row.length == 4 && row[3].delete_prefix("HSK").to_i > 1 })
    assert_equal "东西\tdōng xi\tthing; stuff; person\tHSK1", HSK::Anki.tsv("东西", above: 0)
    assert_equal "HSK7-9", HSK::Anki.tsv("营销", above: 6, standard: :newest).split("\t").last
  end

  def test_cli
    out = StringIO.new
    assert_equal 0, HSK::CLI.run(["analyze", "-f", "json", "我喜欢魑魅"], out:)
    data = JSON.parse(out.string)
    assert_equal "new", data["standard"]
    assert_equal 2, data["levels"]["outside"]

    _, err = capture_io { assert_equal 2, HSK::CLI.run(["-s", "bogus", "我"], out:) }
    assert_match(/invalid argument/, err)
    _, err = capture_io { assert_equal 1, HSK::CLI.run(%w[lookup 魑魅], out:) }
    assert_match(/no HSK words/, err)

    out = StringIO.new
    assert_equal 0, HSK::CLI.run(["export", "-a", "6", "我"], out:)
    assert_empty out.string
  end

  def test_cli_without_a_utf8_locale
    exe = File.expand_path("../exe/hsk", __dir__)
    output = IO.popen({ "LANG" => "C", "LC_ALL" => "C" }, [RbConfig.ruby, exe, "pinyin", "-"], "r+b") do |io|
      io.write("还没")
      io.close_write
      io.read
    end
    assert_equal "还(hái)没(méi)\n", output.force_encoding(Encoding::UTF_8)
  end
end
