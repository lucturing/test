module Types
  module Enum
    class ImageType < Base
      graphql_name 'ImageType'
      description 'File extensions of images that can be uploaded'

      value 'png'
      value 'jpg'
      value 'jpeg'
      value 'gif'
      value 'tiff'
    end
  end
end
