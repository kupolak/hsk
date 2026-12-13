# frozen_string_literal: true

require_relative "lib/hsk/version"

Gem::Specification.new do |spec|
  spec.name = "hsk"
  spec.version = HSK::VERSION
  spec.authors = ["Jakub Polak"]
  spec.summary = "Chinese text analyzer and difficulty classifier for HSK levels (HSK 2.0 and 3.0)"
  spec.description = "Word and character levels, pinyin, text difficulty and Anki export, from the complete HSK vocabulary lists."
  spec.homepage = "https://github.com/kupolak/hsk"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.files = Dir["lib/**/*", "exe/*", "LICENSE", "README.md", "data/LICENSE-complete-hsk-vocabulary"]
  spec.bindir = "exe"
  spec.executables = ["hsk"]
  spec.require_paths = ["lib"]
  spec.metadata["rubygems_mfa_required"] = "true"
end
