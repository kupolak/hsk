# frozen_string_literal: true

require "cgi/escape"

module HSK
  # Pinyin over the words of a text, in the word's HSK reading: as HTML ruby, or as "词(cí)" plain text.
  # Words outside the lists get none.
  module Pinyin
    def self.annotate(text, format: :text)
      Tokenizer.tokenize(text).map do |token|
        pinyin = token.entry&.pinyin&.first
        next(format == :html ? CGI.escapeHTML(token.text) : token.text) unless pinyin

        format == :html ? "<ruby>#{CGI.escapeHTML(token.text)}<rt>#{CGI.escapeHTML(pinyin)}</rt></ruby>" : "#{token.text}(#{pinyin})"
      end.join
    end
  end
end
