module Mutations
  class RemoveAsset < BaseMutation
    description 'Marks an S3 keyed asset that belongs to a parent object as deleted'

    argument :parent_type, Types::Enum::AssetParentType, required: true
    argument :parent_id,
             ID,
             required: true,
             description: 'The ID of the parent object to delete asset from'

    field :parent, Types::Union::AssetParent, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(parent_type:, parent_id:)
      unless current_user
        return(
          OpenStruct.new(
            pin: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      parent = parent_type.constantize.find(parent_id)

      Asset
        .where(parent:, deleted_at: nil)
        .update_all(
          deleted_at: Time.current,
          deleted_by_id: current_user.id,
          deleted_by_type: current_user.class.name,
          updated_at: Time.current
        )
      OpenStruct.new(parent: parent.reload, errors: [])
    rescue NoMethodError
      (
        OpenStruct.new(
          parent: nil,
          errors: [
            error_response(:parent_type, "Invalid parent_type #{parent_type}")
          ]
        )
      )
    end
  end
end
