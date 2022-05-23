module Mutations
  module Admin
    class EditEnabledBankFeatures < BaseMutation
      description 'Edit an existing cx complaint'

      argument :account_id, ID, required: true
      argument :feature, Types::Enum::BankFeaturesType, required: true

      field :ok,
            Boolean,
            null: true,
            description: 'Whether it completed successfully'
      field :errors,
            [Types::ErrorType],
            null: true,
            description:
              'Any errors from attemptying to modify enabled bank features'

      def resolve(account_id:, feature:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = Account.find_by(id: account_id)

        unless account.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('account', 'could not be found')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::EditEnabledBankFeatures',
          params: {
            account_id: account.id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        features = account.enabled_bank_features

        if features.include?(feature)
          features.delete_if { |e| e == feature }
        else
          features.append(feature)
        end

        if account.update(enabled_bank_features: features)
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [error_response('feature', 'could not be updated')]
          )
        end
      end
    end
  end
end
