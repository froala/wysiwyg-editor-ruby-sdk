require 'test_helper'
require_relative '../example/app'
require 'rails/test_help'

# Drives the example app the way the editor does.
class ExampleTest < ActionDispatch::IntegrationTest
  setup do
    @root = Dir.mktmpdir
    @tmp = Dir.mktmpdir
    root = Pathname(@root)
    @original_root = Rails.application.config.root
    Rails.application.config.root = root
  end

  teardown do
    Rails.application.config.root = @original_root
    FileUtils.remove_entry(@root)
    FileUtils.remove_entry(@tmp)
  end

  test 'the page loads' do
    get '/'
    assert_response :success
    assert_equal 'text/html', response.media_type
    assert_select 'script[src$="/js/froala_editor.pkgd.min.js"]'
    refute_includes response.body, '<%'
  end

  test 'uploads, lists and deletes an image' do
    post '/upload_image', params: { file: image('photo.png', '80x60') }
    assert_response :success
    link = response.parsed_body['link']
    assert_match %r{\A/uploads/images/[\w-]+\.png\z}, link
    assert_path_exists saved(link)

    get '/load_images'
    assert_equal [{ 'url' => link }], response.parsed_body

    post '/delete_image', params: { src: link }
    assert_equal 'true', response.body
    refute_path_exists saved(link)
  end

  test 'uploads and deletes a file with its content unchanged' do
    post '/upload_file', params: { file: text('notes.txt', "h\u00e9llo\r\n") }
    link = response.parsed_body['link']
    assert_equal "h\u00e9llo\r\n".b, File.binread(saved(link))

    post '/delete_file', params: { src: link }
    refute_path_exists saved(link)
  end

  test 'uploads a video' do
    post '/upload_video', params: { file: upload('clip.mp4', 'video/mp4', 'not really a video') }
    assert_path_exists saved(response.parsed_body['link'])
  end

  test 'resizes an image' do
    post '/upload_image_resize', params: { file: image('photo.png', '800x600') }
    assert_response :success
    assert_equal [300, 225], MiniMagick::Image.open(saved(response.parsed_body['link'])).dimensions
  end

  test 'runs a custom validation' do
    post '/upload_image_validation', params: { file: image('wide.png', '80x60') }
    assert_response :bad_request
    assert_equal 'Image is not square', response.parsed_body['error']

    post '/upload_image_validation', params: { file: image('square.png', '60x60') }
    assert_response :success
  end

  test 'rejects an extension that is not allowed and saves nothing' do
    post '/upload_image', params: { file: text('notes.txt', 'hello') }
    assert_response :bad_request
    assert_empty Dir["#{@root}/**/*"]
  end

  test 'a delete cannot leave the upload folder' do
    outside = File.join(@root, 'secret.txt')
    File.write(outside, 'keep me')
    post '/delete_file', params: { src: '/uploads/files/../../../secret.txt' }
    assert_equal 'false', response.body
    assert_path_exists outside
  end

  test 'signs an S3 upload' do
    get '/s3_signature'
    assert_response :success
    assert_match(/\A\h{64}\z/, response.parsed_body['params']['x-amz-signature'])
  end

  private

  def saved(link)
    File.join(@root, 'public', link)
  end

  def upload(name, type, content)
    path = File.join(@tmp, name)
    File.binwrite(path, content)
    Rack::Test::UploadedFile.new(path, type, true)
  end

  def text(name, content)
    upload(name, 'text/plain', content)
  end

  def image(name, size)
    path = File.join(@tmp, name)
    MiniMagick.convert { |c| c.size(size) << 'xc:red' << path }
    Rack::Test::UploadedFile.new(path, 'image/png', true)
  end
end
