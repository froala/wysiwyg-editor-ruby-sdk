# A small Rails app that uses every part of the SDK. Run it from the repository root:
#
#   bundle install
#   bundle exec rackup example/config.ru -p 3000
#
# Uploads are saved under example/public/uploads.

require 'action_controller/railtie'
require 'froala-editor-sdk'

class ExampleApp < Rails::Application
  config.root = __dir__
  config.load_defaults Rails::VERSION::STRING.to_f
  config.eager_load = false
  config.secret_key_base = 'example-only'
  config.public_file_server.enabled = true
  config.logger = Logger.new($stdout, level: Logger::WARN)
  config.hosts.clear

  routes.append do
    root to: 'example#index'
    post '/upload_image' => 'example#upload_image'
    post '/upload_image_resize' => 'example#upload_image_resize'
    post '/upload_image_validation' => 'example#upload_image_validation'
    get '/load_images' => 'example#load_images'
    post '/delete_image' => 'example#delete_image'
    post '/upload_file' => 'example#upload_file'
    post '/delete_file' => 'example#delete_file'
    post '/upload_video' => 'example#upload_video'
    get '/s3_signature' => 'example#s3_signature'
  end
end

ExampleApp.initialize!

class ExampleController < ActionController::Base
  # The sample page doesn't send a CSRF token. Keep the check on in a real app.
  skip_forgery_protection
  prepend_view_path __dir__

  IMAGES = { path: 'public/uploads/images/', url: '/uploads/images/' }.freeze
  FILES  = { path: 'public/uploads/files/',  url: '/uploads/files/' }.freeze
  VIDEOS = { path: 'public/uploads/videos/', url: '/uploads/videos/' }.freeze

  # A rejected upload answers with a 400, so the editor shows its upload error.
  rescue_from(RuntimeError) { |e| render json: { error: e.message }, status: :bad_request }

  def index
    render template: 'index', layout: false
  end

  def upload_image
    render json: FroalaEditorSDK::Image.upload(params, IMAGES[:path], file_access_path: IMAGES[:url])
  end

  def upload_image_resize
    render json: FroalaEditorSDK::Image.upload(params, IMAGES[:path],
                                               file_access_path: IMAGES[:url],
                                               resize: { width: 300, height: 300 })
  end

  # Accepts square images only.
  def upload_image_validation
    square = proc do |file, _type|
      image = MiniMagick::Image.open(file)
      raise 'Image is not square' if image.width != image.height
    end
    render json: FroalaEditorSDK::Image.upload(params, IMAGES[:path],
                                               file_access_path: IMAGES[:url],
                                               validation: square)
  end

  def load_images
    render json: FroalaEditorSDK::Image.load_images("#{Rails.root.join(IMAGES[:path])}/",
                                                    file_access_path: IMAGES[:url])
  end

  def delete_image
    render json: FroalaEditorSDK::Image.delete(params[:src], IMAGES[:path])
  end

  def upload_file
    render json: FroalaEditorSDK::File.upload(params, FILES[:path], file_access_path: FILES[:url])
  end

  def delete_file
    render json: FroalaEditorSDK::File.delete(params[:src], FILES[:path])
  end

  def upload_video
    render json: FroalaEditorSDK::Video.upload(params, VIDEOS[:path], file_access_path: VIDEOS[:url])
  end

  # Set these variables to try a real upload to S3.
  def s3_signature
    render json: FroalaEditorSDK::S3.data_hash(
      bucket: ENV['AWS_BUCKET'] || 'bucket',
      region: ENV['AWS_REGION'] || 'us-east-1',
      keyStart: 'uploads/',
      acl: 'public-read',
      accessKey: ENV['AWS_ACCESS_KEY_ID'] || 'access-key',
      secretKey: ENV['AWS_SECRET_ACCESS_KEY'] || 'secret-key'
    )
  end
end
