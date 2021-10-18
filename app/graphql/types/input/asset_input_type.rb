module Types
  module Input
    class AssetInputType < Types::BaseInputObject
      argument :key,
               String,
               required: false,
               description: 'Key used to reference uploaded asset'
      argument :type,
               Types::Enum::AssetType,
               required: false,
               description: 'type of asset this URL points to (ex: image)'
    end
  end
end
