module Mutations
  class CreateSubscription < BaseMutation
    description 'Create a household and billing account to a subscription plan'

    argument :subscription_plan_id,
             ID,
             required: true,
             description: 'The ID of the subscription plan being subscribed to'
    argument :household_id,
             ID,
             required: true,
             description: 'The ID of the household being subscribed'
    argument :billing_account_id,
             ID,
             required: true,
             description: 'The ID of the billing account being subscribed'

    field :subscription, Types::BillingSubscriptionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(subscription_plan_id:, household_id:, billing_account_id:)
      unless current_user
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      household = current_user.households.find_by(id: household_id)
      unless household
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'household_id',
                'Sorry, we could not subscribe your household.'
              )
            ]
          )
        )
      end

      if household.subscriptions.active.present?
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'household_id',
                'It looks like your household already has an active subscription. If this is in error, please contact your Concierge.'
              )
            ]
          )
        )
      end

      if household.subscriptions.active.present?
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'household_id',
                'It looks like your household already has an active subscription. If this is in error, please contact your Concierge.'
              )
            ]
          )
        )
      end

      subscription_plan = SubscriptionPlan.find_by(id: subscription_plan_id)
      unless subscription_plan
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'subscription_plan_id',
                'Sorry, that subscription plan is not currently available.'
              )
            ]
          )
        )
      end
      billing_account = household.accounts.find_by(id: billing_account_id)
      unless billing_account
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'billing_account_id',
                'Sorry, that account cannot be used for billing.'
              )
            ]
          )
        )
      end

      creator =
        Subscriptions::Creator.new(
          household: household,
          subscription_plan: subscription_plan,
          billing_account: billing_account
        )
      creator.process

      if creator.errors.any?
        OpenStruct.new(
          subscription: nil,
          errors:
            creator.errors.map { |e| error_response(e[:field], e[:error]) }
        )
      else
        OpenStruct.new(subscription: creator.subscription, errors: [])
      end
    end
  end
end
