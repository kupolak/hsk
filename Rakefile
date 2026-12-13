# frozen_string_literal: true

require "rake/testtask"

Rake::TestTask.new { |task| task.pattern = "test/**/*_test.rb" }
task default: :test

desc "Rebuild lib/hsk/data/words.json from data/complete.min.json"
task(:data) { ruby "script/build_data.rb" }
