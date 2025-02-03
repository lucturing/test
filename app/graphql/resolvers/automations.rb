module Resolvers
  class Automations < BaseResolver
    description 'Returns all automations for given accounts'

    argument :account_ids, [ID], required: true
    argument :subaccount_id,
             ID,
             required: false,
             description: 'Filter by automations targeting a subaccount'

    type Types::AutomationGroupsType, null: true

    def resolve(account_ids:, subaccount_id: nil)
      unless current_user.present?
        return(
          OpenStruct.new(
            paychecks: ::Automation.none,
            smart_bills: ::Bill.none,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      subaccount = Subaccount.active.where(account_id: account_ids).find_by(id: subaccount_id)

      paychecks = current_user
                  .automations
                  .paychecks
                  .not_deleted
                  .where(account_id: account_ids)

      paychecks = paychecks.targeting(subaccount) if subaccount

      automations = current_user
                    .automations
                    .not_deleted
                    .where(account_id: account_ids)

      automations = automations.targeting(subaccount) if subaccount

      OpenStruct.new(
        paychecks:
          paychecks.to_a,
        automations:
          automations.to_a,
        smart_bills:
          ::Bills::FindByAccountIds.new(
            user: current_user,
            account_ids:,
            reserve_modes: 'smart'
          ).results,
        errors: []
      )
    end
  end
end
