module Types
  class ZetaPayeeType < BaseObject
    description 'A ZetaPay recipient'
    field :id, ID, null: true
    field :name, String, null: true
    field :first_name, String, null: true
    field :last_name, String, null: true
    field :avatar, Types::AssetType, null: true
    def avatar
      object&.profile&.avatar
    end
    field :zeta_tag, String, null: true
    def zeta_tag
      object&.zeta_tags.active&.name
    end
  end
end
