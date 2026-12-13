# frozen_string_literal: true

module HSK
  # Splits Chinese text into words by forward maximum matching against the HSK lists: in a run of Han characters the
  # longest listed word wins and an unlisted character stands alone; runs of Latin letters or digits, spaces and single
  # other characters (punctuation, emoji) are tokens of their own.
  # ponytail: dictionary matching only, no statistical segmenter; words outside the lists split into single characters.
  module Tokenizer
    RUNS = /\p{Han}+|[\p{Latin}\p{N}]+|\s+|\X/m

    Token = Struct.new(:text, :entry) do
      def han? = text.match?(HSK::HAN)
      def word? = han? || text.match?(/\p{L}|\p{N}/)
    end

    def self.tokenize(text)
      text.to_s.scan(RUNS).flat_map { |run| run.match?(/\A\p{Han}/) ? split(run.chars) : [Token.new(run, nil)] }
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
