module Mutations
  class DeleteAsset < BaseMutation
    description 'Deletes an asset from its parent object'

    argument :id, ID, required: true, description: 'ID of the asset to delete'

    field :parent, Types::Union::AssetParent, null: true
    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            parent: nil,
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      asset = Asset.find_by(id: id)
      unless asset
        return(
          OpenStruct.new(
            parent: nil,
            ok: false,
            errors: [error_response('id', 'That asset could not be found')]
          )
        )
      end

      if asset.can_be_deleted_by?(current_user)
        asset.update(deleted_at: Time.current, deleted_by: current_user)
        if asset.parent && asset.parent.is_a?(Tran)
          Conversation
            .where(source: asset.parent)
            .map do |convo|
              convo
                .comments
                .where(asset_key: asset.key)
                .update_all(asset_type: 'deleted')
            end
        end

        return OpenStruct.new(parent: asset.parent.reload, errors: [], ok: true)
      else
        return(
          OpenStruct.new(
            parent: nil,
            ok: false,
            errors: [
              error_response('id', 'You do not have permission to delete that.')
            ]
          )
        )
      end
    end
  end
end
