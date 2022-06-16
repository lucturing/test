module Mutations
  module Admin
    class AdminEditAccount < BaseMutation
      description 'Edit an account'

      argument :id, ID, required: true
      argument :closure_reason, String, required: false
      argument :losses, [Types::Input::LossRecordInputType], required: false

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, closure_reason: nil, losses: [])
        unless current_admin.present?
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        account = ::Account.find_by(id: id)

        unless account.present?
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if losses.present?
          loss_records =
            losses.map do |params|
              account
                .loss_records
                .find_or_initialize_by(category: params[:category])
                .update!(loss_in_cents: params[:loss_in_cents])
            end
        end

        if closure_reason.present?
          account.update(closure_reason: closure_reason)
        end

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
