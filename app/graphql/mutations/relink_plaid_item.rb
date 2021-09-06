module Mutations
  class RelinkPlaidItem < BaseMutation
    description 'Relink a Plaid Item - Counterparty or ExternalAccount'

    argument :obj_id,
             ID,
             required: true,
             description: 'The id of the object being relinked'
    argument :obj_type,
             String,
             required: true,
             description:
               'The class of the object being relinked, e.g. Counterparty or ExternalAccount'
    argument :metadata_json,
             String,
             required: true,
             description:
               'A JSON stringified object from Plaid Link about the relinked account'

    field :obj,
          Types::Union::LinkableItemType,
          null: true,
          description: 'The object that was relinked'
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'An errors that have occurred'

    def resolve(metadata_json:, obj_id:, obj_type:)
      unless current_user
        return(
          OpenStruct.new(
            obj: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      data = JSON.parse(metadata_json).merge('obj_id' => obj_id)

      handler =
        if obj_type == 'Counterparty'
          Counterparties::Relinker
        elsif obj_type == 'ExternalAccount'
          ExternalAccounts::Relinker
        end&.new(params: data, user: current_user)

      if handler
        handler.process
        OpenStruct.new(obj: handler.obj, errors: [])
      else
        OpenStruct.new(
          obj: nil,
          errors: [error_response('object_type', "doesn't have a handler")]
        )
      end
    end
  end
end
