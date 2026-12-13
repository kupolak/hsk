# frozen_string_literal: true

module HSK
  # Splits Chinese text into words by forward maximum matching against the HSK lists: in a run of Han characters the
  # longest listed word wins and an unlisted character stands alone; runs of Latin letters or digits, spaces and single
  # other characters (punctuation, emoji) are tokens of their own.
  # ponytail: dictionary matching only, no statistical segmenter; words outside the lists split into single characters.
  module Tokenizer
    RUNS = /\p{Han}+|(?:\p{Latin}|\p{N})+|\s+|\X/m

    Token = Struct.new(:text, :entry) do
      def han? = text.match?(HSK::HAN)
    end

    # Text in any encoding Ruby can convert (GBK, Big5, UTF-16...) is read as UTF-8; bytes with no encoding (an HTTP
    # body, a file read without a locale) are taken to be UTF-8.
    def self.tokenize(text)
      text = text.to_s
      text = text.dup.force_encoding(Encoding::UTF_8) if [Encoding::BINARY, Encoding::US_ASCII].include?(text.encoding)
      text.encode(Encoding::UTF_8).scan(RUNS).flat_map { |run| run.match?(/\A\p{Han}/) ? split(run.chars) : [Token.new(run, nil)] }
    end

    # Characters as an array, so each slice is cheap (indexing a UTF-8 string by character is not).
    def self.split(chars)
      tokens = []
      i = 0
      while i < chars.length
        word = [Dictionary.longest, chars.length - i].min.downto(2).lazy.map { |n| chars[i, n].join }.find { |w| Dictionary.include?(w) }
        word ||= chars[i]
        tokens << Token.new(word, Dictionary.lookup(word))
        i += word.length
      end
      tokens
    end
  end
end
