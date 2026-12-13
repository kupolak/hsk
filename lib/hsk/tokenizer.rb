# frozen_string_literal: true

module HSK
  # Splits Chinese text into words by forward maximum matching against the HSK lists: at each position the longest
  # listed word wins, an unlisted Han character stands alone, and runs of Latin letters, digits or punctuation stay whole.
  # ponytail: dictionary matching only, no statistical segmenter; words outside the lists split into single characters.
  module Tokenizer
    Token = Struct.new(:text, :entry) do
      def han? = text.match?(HSK::HAN)
      def word? = han? || text.match?(/\p{L}|\p{N}/)
    end

    def self.tokenize(text)
      text = text.to_s
      tokens = []
      i = 0
      while i < text.length
        if text[i].match?(HSK::HAN)
          length = [Dictionary.longest, text.length - i].min.downto(2).find { |n| Dictionary.include?(text[i, n]) } || 1
          tokens << Token.new(text[i, length], Dictionary.lookup(text[i, length]))
        else
          length = text[i..][/\A(?:[\p{Latin}\p{N}]+|\s+|.)/m].length
          tokens << Token.new(text[i, length], nil)
        end
        i += length
      end
      tokens
    end
  end
end
