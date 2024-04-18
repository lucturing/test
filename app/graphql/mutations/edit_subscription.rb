module Mutations
  class EditSubscription < BaseMutation
    description 'Edit a subscription'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the subscription to edit'
    argument :billing_account_id, ID, required: false

    field :subscription, Types::BillingSubscriptionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, billing_account_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      subscription =
        Subscription.where(subscriber: current_user.households).find_by(id: id)

      unless subscription
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      unless subscription.active?
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'id',
                'That subscription has already been canceled. Please re-subscribe to continue.'
              )
            ]
          )
        )
      end

      account = current_user.accounts.find_by(id: billing_account_id)
      unless account
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'billing_account_id',
                "Sorry, we couldn't find that account."
              )
            ]
          )
        )
      end

      if account.closed? || account.pending_close?
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'billing_account_id',
                'Sorry, an account cannot be closed or awaiting closure to be used for billing.'
              )
            ]
          )
        )
      end

      if billing_account_id &&
           billing_account_id != subscription.billing_account_id
        unless subscription
                 .subscriber
                 .accounts
                 .map(&:id)
                 .include?(billing_account_id.to_i)
          return(
            OpenStruct.new(
              subscription: nil,
              errors: [
                error_response(
                  'billing_account_id',
                  'Sorry, we can only bill accounts that are in the subscribed household.'
                )
              ]
            )
          )
        end
        log_event(
          name: 'subscription-billing-account-updated',
          data: {
            subscription_id: subscription.id,
            new_account_id: account.id,
            original_account_id: subscription.billing_account_id
          }
        )

        subscription.update(billing_account: account)

        # this needs to be sure to include invoices that are in a billing error state
        subscription
          .subscription_invoices
          .processable
          .map { |i| i.update(account: account) }
      end

      OpenStruct.new(subscription: subscription, errors: [])
    end
  end
end
