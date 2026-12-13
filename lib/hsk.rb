# frozen_string_literal: true

require_relative "hsk/version"

# Chinese text against the HSK word lists: word and character levels, pinyin, how hard a text is, and Anki export.
#   HSK.level("爱好")              # => 1 (HSK 3.0)
#   HSK.analyze("我喜欢学习汉语。").level
#   HSK.pinyin("我喜欢学习汉语。")  # => "我(wǒ)喜欢(xǐ huan)学习(xué xí)汉语(Hàn yǔ)。"
module HSK
  HAN = /\p{Han}/
  class << self
    # :new (HSK 3.0, the default), :old (HSK 2.0) or :newest.
    attr_writer :standard

    def standard = @standard || :new
    def lookup(word) = Dictionary.lookup(word)
    def level(word, standard: self.standard) = Dictionary.level(word, standard:)
    def analyze(text, **options) = Analysis.new(text, **options)
    def pinyin(text, format: :text) = Pinyin.annotate(text, format:)
    def tokenize(text) = Tokenizer.tokenize(text)
  end
end

require_relative "hsk/dictionary"
require_relative "hsk/tokenizer"
require_relative "hsk/analysis"
require_relative "hsk/pinyin"
require_relative "hsk/anki"
require_relative "hsk/cli"
