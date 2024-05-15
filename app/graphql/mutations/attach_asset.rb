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
    argument :note,
             String,
             required: false,
             description: 'A note to attach to the asset, e.g. a memory tagline'

    field :parent, Types::Union::AssetParent, null: true
    field :asset, Types::AssetType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(asset:, parent_type:, parent_id:, note: nil)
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

      unless parent_type.in?(Asset::VALID_PARENT_TYPES)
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

      parent = parent_type.constantize.find(parent_id)

      allowed =
        if parent.is_a?(Profile) && parent.user_id == current_user.id
          true
        elsif parent.is_a?(Tran) &&
              parent.account.user_ids.include?(current_user.id)
          true
        elsif parent.is_a?(Team) && parent.members.include?(current_user)
          true
        elsif parent.is_a?(Companion) &&
              parent.account.user_ids.include?(current_user.id)
          true
        else
          false
        end

      unless allowed
        return(
          OpenStruct.new(
            asset: nil,
            parent: nil,
            errors: [
              error_response(
                :parent_id,
                "Sorry, you aren't allowed to do that."
              )
            ]
          )
        )
      end

      asset =
        Asset.new(
          key: asset.key,
          format: asset.type,
          parent: parent,
          creator: current_user,
          note: note ? note.truncate(254) : note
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
    end

    def should_delete_others?(parent_type)
      { Profile.name => true, Team.name => true, Companion.name => true }[
        parent_type
      ]
    end
  end
end
