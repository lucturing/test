module Mutations
  class AttachAsset < BaseMutation
    description 'Attaches an S3 keyed asset to a parent object'

    argument :asset,
             Types::Input::AssetInputType,
             required: true,
             description:
               'An image or other file to attach to the parent object'
    argument :parent_type, Types::Enum::AssetParentType, required: true
    argument :parent_id,
             ID,
             required: true,
             description: 'The ID of the parent object to attach asset to'

    # TODO: Update this to include memories, not just profiles, when they exist
    field :parent, Types::ProfileType, null: true
    field :asset, Types::AssetType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(asset:, parent_type:, parent_id:)
      unless current_user
        return(
          OpenStruct.new(
            asset: nil,
            parent: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless asset&.key.present? && asset&.type.present?
        return(
          OpenStruct.new(
            asset: nil,
            parent: nil,
            errors: [
              error_response(
                'asset',
                'must define values for both key and type'
              )
            ]
          )
        )
      end

      parent = parent_type.constantize.find(parent_id)

      asset =
        Asset.new(
          key: asset.key,
          format: asset.type,
          parent: parent,
          creator: current_user
        )

      if asset.save
        if should_delete_others?(parent_type)
          Asset
            .where(parent: parent, deleted_at: nil)
            .where.not(id: asset.id)
            .update_all(
              deleted_at: Time.current,
              deleted_by_id: current_user.id,
              deleted_by_type: current_user.class.name
            )
        end

        return OpenStruct.new(asset: asset, parent: parent.reload, errors: [])
      else
        return(
          OpenStruct.new(asset: nil, parent: nil, errors: model_errors(asset))
        )
      end
    rescue NoMethodError
      return(
        OpenStruct.new(
          asset: nil,
          parent: nil,
          errors: [
            error_response(:parent_type, "Invalid parent_type #{parent_type}")
          ]
        )
      )
    end

    def should_delete_others?(parent_type)
      { Profile.name => true }[parent_type]
    end
  end
end
