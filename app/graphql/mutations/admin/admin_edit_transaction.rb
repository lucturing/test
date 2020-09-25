module Mutations
  module Admin
    class AdminEditTransaction < BaseMutation
      description 'Edit a transaction'

      argument :id, ID, required: true
      argument :name, String, required: false

      field :transaction, Types::TransactionType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, name: nil)
        unless current_admin
          return(
            OpenStruct.new(
              transaction: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        t = Tran.find_by(id: id)
        unless t
          return(
            OpenStruct.new(
              transaction: nil, errors: [error_response('id', 'does not exist')]
            )
          )
        end
        AdminLog.create(
          action: 'Mutations::Admin::AdminEditTransaction',
          params: { id: id, name: name },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        t.update(name: name) if name.present?

        OpenStruct.new(transaction: t, errors: [])
      end
    end
  end
end
