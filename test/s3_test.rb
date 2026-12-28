require 'test_helper'
require 'base64'
require 'open3'
require 'rbconfig'
require 'froala-editor-sdk/s3'

class S3Test < Minitest::Test
  # Frozen, as values read from ENV are.
  OPTIONS = {
    bucket: 'my-bucket',
    region: 'eu-west-1',
    keyStart: 'uploads/',
    acl: 'public-read',
    accessKey: 'AKIDEXAMPLE',
    secretKey: 'wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY'
  }.each_value(&:freeze).freeze

  def data_hash(overrides = {})
    FroalaEditorSDK::S3.data_hash(OPTIONS.merge(overrides))
  end

  def test_signature_follows_aws_signature_v4
    params = data_hash[:params]
    date = params[:'x-amz-date'][0, 8]

    key = ['eu-west-1', 's3', 'aws4_request'].inject(hmac("AWS4#{OPTIONS[:secretKey]}", date)) { |k, part| hmac(k, part) }

    assert_equal hmac(key, params[:policy]).unpack1('H*'), params[:'x-amz-signature']
    assert_equal "AKIDEXAMPLE/#{date}/eu-west-1/s3/aws4_request", params[:'x-amz-credential']
  end

  def test_policy_is_one_line_of_base64_json
    encoded = data_hash[:params][:policy]
    policy = JSON.parse(Base64.strict_decode64(encoded))

    assert_includes policy['conditions'], { 'bucket' => 'my-bucket' }
    assert_includes policy['conditions'], ['starts-with', '$key', 'uploads/']
    assert_in_delta Time.now + 10 * 60 * 60, Time.iso8601(policy['expiration']), 60
    assert policy['expiration'].end_with?('Z')
  end

  # The two zones are 26 hours apart, so at least one is on another day than UTC.
  def test_dates_are_utc
    original = ENV['TZ']
    %w[WEST+12 EAST-14].each do |zone|
      ENV['TZ'] = zone
      before = Time.now.utc.strftime('%Y%m%d')
      date = data_hash[:params][:'x-amz-date']
      after = Time.now.utc.strftime('%Y%m%d')
      assert_includes ["#{before}T000000Z", "#{after}T000000Z"], date, zone
    end
  ensure
    ENV['TZ'] = original
  end

  def test_region
    assert_equal 's3-eu-west-1', data_hash[:region]
    assert_equal 's3', data_hash(region: nil)[:region]
    assert_equal 's3', data_hash(region: 's3')[:region]
  end

  # In its own process, since the other tests load Rails and would hide a missing require.
  def test_works_without_rails
    script = "require 'froala-editor-sdk/s3'; print FroalaEditorSDK::S3.data_hash(accessKey: 'a', secretKey: 'b')[:region]"
    output, status = Open3.capture2e(RbConfig.ruby, '-I', SDK_LIB, '-e', script)

    assert status.success?, output
    assert_equal 's3', output
  end

  private

  def hmac(key, data)
    OpenSSL::HMAC.digest('SHA256', key, data)
  end
end
