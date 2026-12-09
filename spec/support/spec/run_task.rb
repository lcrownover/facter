# frozen_string_literal: true

require 'json'
require 'open3'
require 'rbconfig'

# Runs a task script from tasks/ with the given parameters on stdin and
# returns [parsed JSON output, process status].
def run_task(task, params)
  script = File.expand_path("../../../tasks/#{task}.rb", __dir__)
  stdout, stderr, status = Open3.capture3(RbConfig.ruby, script, stdin_data: params.to_json)
  raise "#{task} wrote to stderr: #{stderr}" unless stderr.empty?

  [JSON.parse(stdout), status]
end
