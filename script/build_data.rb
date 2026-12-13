#!/usr/bin/env ruby
# frozen_string_literal: true

# Builds lib/hsk/data/words.json from data/complete.min.json (drkameleon/complete-hsk-vocabulary, MIT).
# Each word keeps its levels in the three standards, pinyin, meanings, traditional forms, parts of speech and frequency rank.
#   ruby script/build_data.rb
require "json"

STANDARDS = { "o" => "old", "n" => "new", "t" => "newest" }.freeze
root = File.expand_path("..", __dir__)
words = JSON.parse(File.read(File.join(root, "data/complete.min.json"))).to_h do |entry|
  forms = entry["f"]
  levels = entry["l"].each_with_object({}) { |tag, out| out[STANDARDS.fetch(tag[0])] = [out[STANDARDS.fetch(tag[0])], tag[1..].to_i].compact.min }
  [entry["s"], { "l" => levels, "p" => forms.map { |form| form.dig("i", "y") }.uniq, "m" => forms.flat_map { |form| form["m"] }.uniq,
                 "t" => (forms.map { |form| form["t"] } - [entry["s"]]).uniq, "pos" => entry["p"], "q" => entry["q"] }]
end
File.write(File.join(root, "lib/hsk/data/words.json"), JSON.generate(words))
puts "#{words.size} words"
