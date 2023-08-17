module Resolvers
  class Automations < BaseResolver
    description 'Returns all automations for given accounts'

    argument :account_ids, [ID], required: true

    type Types::AutomationGroupsType, null: true

    def resolve(account_ids:)
      unless current_user.present?
        return(
          OpenStruct.new(
            paychecks: Automation.none,
            smart_bills: Bill.none,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      return(
        OpenStruct.new(
          paychecks:
            current_user
              .automations
              .paychecks
              .not_deleted
              .where(account_id: account_ids)
              .to_a,
          automations:
            current_user
              .automations
              .not_deleted
              .where(account_id: account_ids)
              .to_a,
          smart_bills:
            ::Bills::FindByAccountIds.new(
              user: current_user,
              account_ids: account_ids,
              reserve_modes: 'smart'
            ).results,
          errors: []
        )
      )
    end
  end
end
