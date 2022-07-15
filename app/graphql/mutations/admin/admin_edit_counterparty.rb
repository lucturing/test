module Mutations
  module Admin
    class AdminEditCounterparty < BaseMutation
      description 'Edit a counterparty'

      argument :id, ID, required: true
      argument :risk_score, String, required: false

      field :counterparty, Types::AdminCounterpartyType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, risk_score: nil)
        unless current_admin.present?
          return(
            OpenStruct.new(
              counterparty: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id: id,
            risk_score: risk_score
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        cp = Counterparty.find_by(id: id)

        unless cp.present?
          return(
            OpenStruct.new(
              counterparty: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if risk_score.present?
          if risk_score.in?(Counterparty::RISK_SCORES)
            cp.update_risk_score(
              risk_score,
              risk_overrider: current_admin,
              bypass_override_lockout: true
            )
          else
            return(
              OpenStruct.new(
                counterparty: cp,
                errors: [
                  error_response('risk_score', 'Is not a valid risk score.')
                ]
              )
            )
          end
        end

        OpenStruct.new(counterparty: cp, errors: [])
      end
    end
  end
end
