module Mutations
  class SyncAstraCounterparties < BaseMutation
    description 'Sync Astra card data for funding'

    field :astra_counterparties, [Types::CounterpartyType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            astra_counterparties: [],
            errors: service_errors([{ message: 'User must be signed in' }])
          )
        )
      end

      unless current_user.astra_access_token.present?
        return(
          OpenStruct.new(
            astra_counterparties: [],
            errors:
              service_errors(
                [{ message: 'User has not authorized an intent.' }]
              )
          )
        )
      end

      upserter = Astra::Cards::Upserter.new(user: current_user)
      upserter.process

      OpenStruct.new(
        astra_counterparties:
          current_user
            .reload
            .counterparties
            .active
            .visible
            .astra
            .astra_approved,
        errors: []
      )
    end
  end
end
