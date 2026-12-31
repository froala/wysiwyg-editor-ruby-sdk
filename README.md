# Froala WYSIWYG Editor Ruby SDK

Easing the [Froala WYSIWYG HTML Editor](https://github.com/froala/wysiwyg-editor) server side integration in Ruby projects.


## Supported versions

| SDK | Ruby | Tested on |
| --- | --- | --- |
| 6.0 | 3.4 and later | 3.4 and 4.0 |
| 5.x | no minimum declared; can't load in a Rails app on 4.0 | |

The SDK saves files relative to `Rails.root`, so it needs a Rails app. It's tested on Rails 8.1.


## Setup Instructions

Add this to your Gemfile:

```ruby
gem "froala-editor-sdk"
```

and run `bundle install`.

Resizing images needs [ImageMagick](https://imagemagick.org) on the server.


## Upgrading from 5.x

- Ruby 3.4 or later is required. On an older Ruby, stay on 5.x.
- Run `bundle update froala-editor-sdk`. If your Gemfile pins the SDK to 5.x, change that first.
- MiniMagick moves from 4.x to 5.x. If your app calls MiniMagick itself, for example in a custom validation, check its [changelog](https://github.com/minimagick/minimagick/releases) for what changed.


## Quick start - Image Upload

1. Define upload route in `routes.rb` file.

   ```ruby
   post '/upload_image' => 'upload#upload_image', :as => :upload_image
   ```

2. Tell editor to upload to the specified route in your JS.

   ```javascript
   new FroalaEditor('#editor', {
     imageUploadURL: '/upload_image'
   });
   ```

3. In your controller define an action to store the uploaded file.

   ```ruby
   def upload_image
     render :json => FroalaEditorSDK::Image.upload(params, "public/uploads/images/", file_access_path: "/uploads/images/")
   end
   ```

   `file_access_path` is the URL of the folder the file is saved in. The editor uses it to show the image.

## Example App

[`example/app.rb`](example/app.rb) is a small Rails app with image, file and video uploads, resize, validation, the image manager, deletes and S3 signing. From a clone of this repository:

```bash
bundle install
bundle exec rackup example/config.ru -p 3000
```

Then open http://localhost:3000. To run the tests, use `bundle exec rake test`.

## Dependencies

The following Ruby gems are used:

- mime-types
- mini_magick
- wysiwyg-rails


## Documentation

- [Official documentation](https://www.froala.com/wysiwyg-editor/docs/sdks/ruby)


## Help

- Found a bug or have some suggestions? Just submit an issue.
- Having trouble with your integration? [Contact Froala Support team](http://froala.dev/wysiwyg-editor/contact).


## License

The Froala WYSIWYG Editor Ruby SDK is licensed under MIT license. However, in order to use Froala WYSIWYG HTML Editor plugin you should purchase a license for it.

Froala Editor has [3 different licenses](http://froala.com/wysiwyg-editor/pricing) for commercial use. For details please see [License Agreement](http://froala.com/wysiwyg-editor/terms).
