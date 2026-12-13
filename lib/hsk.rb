# frozen_string_literal: true

require_relative "hsk/version"

# Chinese text against the HSK word lists: word and character levels, pinyin, how hard a text is, and Anki export.
#   HSK.level("爱好")              # => 1 (HSK 3.0)
#   HSK.analyze("我喜欢学习汉语。").level
#   HSK.pinyin("我喜欢学习汉语。")  # => "我(wǒ)喜欢(xǐ huan)学习(xué xí)汉语(Hàn yǔ)。"
module HSK
  HAN = /\p{Han}/

  class << self
    # :new (the HSK 3.0 standard of 2021, the default), :newest (the HSK 3.0 syllabus of 2025) or :old (HSK 2.0).
    def standard = @standard || :new
    def standard=(value)
      @standard = Dictionary.key(value).to_sym
    end

    def lookup(word) = Dictionary.lookup(word)
    def level(word, standard: self.standard) = Dictionary.level(word, standard:)
    def analyze(text, **options) = Analysis.new(text, **options)
    def pinyin(text, format: :text) = Pinyin.annotate(text, format:)
    def tokenize(text) = Tokenizer.tokenize(text)

    # How the exams name a level: 7 is the 7-9 band of HSK 3.0.
    def label(level) = level == 7 ? "7-9" : level.to_s
  end
end

require_relative "hsk/dictionary"
require_relative "hsk/tokenizer"
require_relative "hsk/analysis"
require_relative "hsk/pinyin"
require_relative "hsk/anki"
require_relative "hsk/cli"
