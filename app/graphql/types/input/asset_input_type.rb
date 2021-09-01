module Types
  module Input
    class AssetInputType < Types::BaseInputObject
      argument :url,
               String,
               required: true,
               description: 'URL of uploaded asset'
      argument :type,
               String,
               required: false,
               description: 'type of asset this URL points to (ex: image)'
    end
  end
end
