ENV['RAILS_ENV'] = 'test'
Warning[:deprecated] = true

require 'minitest/autorun'
require 'fileutils'
require 'tmpdir'

# A deprecation raised by the SDK's own code fails the run, so the next Ruby
# release doesn't come as a surprise.
SDK_LIB = File.expand_path('../lib', __dir__)
module FailOnSdkWarnings
  def warn(message, category: nil, **)
    raise "Deprecated in this Ruby: #{message}" if category == :deprecated && message.include?(SDK_LIB)

    super
  end
end
Warning.extend(FailOnSdkWarnings)
