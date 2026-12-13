# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
require_relative "../lib/hsk"

class HSKTest < Minitest::Test
  def test_looks_up_words_by_simplified_and_traditional_form
    assert_equal 1, HSK.level("爱好")
    assert_equal 3, HSK.level("爱好", standard: :old)
    assert_equal "爱好", HSK.lookup("愛好").word
    assert_equal "ài hào", HSK::Dictionary.pinyin("爱好")
    assert_nil HSK.lookup("不存在的词语")
  end

  def test_tokenizes_by_the_longest_listed_word
    assert_equal %w[我 喜欢 学习 汉语 。], HSK.tokenize("我喜欢学习汉语。").map(&:text)
    assert_equal ["Hello", " ", "世界"], HSK.tokenize("Hello 世界").map(&:text)
    assert_equal %w[我 在 學習 中文 ，], HSK.tokenize("我在學習中文，").map(&:text), "traditional text"
    assert_equal ["2024", "年", "😀"], HSK.tokenize("2024年😀").map(&:text)
  end

  def test_analysis_finds_the_level_that_covers_the_text
    result = HSK.analyze("我喜欢学习汉语。他每天都在图书馆看书。")
    assert_operator result.level, :<=, 3
    assert_in_delta 1.0, result.coverage[7]
    assert_equal result.words.length, result.levels.values.sum
    assert_nil HSK.analyze("").level
  end

  def test_characters_get_the_level_of_their_first_word
    assert_equal 1, HSK::Dictionary.character_level("我")
  end

  def test_pinyin_and_anki_export
    assert_equal "我(wǒ)喜欢(xǐ huan)。", HSK.pinyin("我喜欢。")
    assert_equal "<ruby>我<rt>wǒ</rt></ruby>&lt;", HSK.pinyin("我<", format: :html)
    rows = HSK::Anki.tsv("他想参加考试。", above: 1).split("\n").map { |row| row.split("\t") }
    assert(rows.all? { |row| row.length == 4 && row[3].delete_prefix("HSK").to_i > 1 })
  end

  def test_cli_reports_as_json
    out = StringIO.new
    assert_equal 0, HSK::CLI.run(["analyze", "-f", "json", "我喜欢汉语"], out:)
    assert_equal "new", JSON.parse(out.string)["standard"]
    _, err = capture_io { assert_equal 2, HSK::CLI.run(["-s", "bogus", "我"], out:) }
    assert_match(/invalid argument/, err)
  end
end
