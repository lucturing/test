module Mutations
  class ChargeSubscription < BaseMutation
    description 'Create a household and billing account to a subscription plan'

    argument :subscription_id,
             ID,
             required: true,
             description:
               'The ID of the subscription to immediately process the charge'
    argument :idempotency_key,
             String,
             required: true,
             description: 'The idempotency key to prevent double charging'

    field :subscription, Types::BillingSubscriptionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(subscription_id:, idempotency_key:)
      unless current_user
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      subscription =
        Subscription
          .where(subscriber: current_user.households)
          .find_by(id: subscription_id)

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

      # check if the subscription has already been charged, if so return it
      if invoice = subscription.last_billed_invoice
        if invoice.completed?
          return OpenStruct.new(subscription: subscription, errors: [])
        end

        # if the subscription has a last invoice thats in billing error, try and charge it again.
        processor =
          SubscriptionInvoices::Processor.new(
            invoice: subscription.last_billed_invoice
          )
        processor.process
        if processor.invoice.completed?
          log_event(
            name: 'subscription-force-charged',
            data: {
              subscription_id: subscription.id,
              invoice_id: processor.invoice.id
            }
          )

          # we collected, so we're good to go
          return OpenStruct.new(subscription: subscription.reload, errors: [])
        else
          log_event(
            name: 'subscription-force-charged-failure',
            data: {
              subscription_id: subscription.id,
              invoice_id: processor.invoice.id
            }
          )

          # billing failed, return error
          return(
            OpenStruct.new(
              subscription: nil,
              errors: [
                error_response(
                  'id',
                  'You have a past due invoice that could not be charged. Please contact your Concierge.'
                )
              ]
            )
          )
        end
      end

      # after this point, there is no previous invoice, so continue with the upcoming one.
      invoice = subscription.next_invoice
      unless invoice
        subscription.create_subscription_invoices
        subscription.reload
        invoice = subscription.next_invoice
      end

      unless invoice
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'id',
                "Sorry, you're invoice could not be generated. Please contact your Concierge."
              )
            ]
          )
        )
      end

      # this invoice was already paid by someting - so return good to go.
      if invoice.completed?
        return OpenStruct.new(subscription: subscription, errors: [])
      end

      processor =
        SubscriptionInvoices::Processor.new(
          invoice: invoice,
          no_invoice_creator: true
        )
      processor.process

      unless processor.invoice.completed?
        log_event(
          name: 'subscription-force-charged-failure',
          data: {
            subscription_id: subscription.id,
            invoice_id: processor.invoice.id
          }
        )
        return(
          OpenStruct.new(
            subscription: nil,
            errors: [
              error_response(
                'id',
                'Your invoice could not be charged. Please contact your Concierge.'
              )
            ]
          )
        )
      end

      log_event(
        name: 'subscription-force-charged',
        data: {
          subscription_id: subscription.id,
          invoice_id: processor.invoice.id
        }
      )

      invoice.reload.update(
        original_date_of_billing: invoice.date_of_billing,
        date_of_billing: Date.today
      )
      subscription.reload.update(
        first_billing_date: Date.today,
        free_trial_ends_on: Date.today,
        original_first_billing_date: subscription.first_billing_date,
        original_free_trial_ends_on: subscription.free_trial_ends_on,
        force_billed_at: Time.current,
        force_billed_by_user_id: current_user.id
      )

      # We told the processor not to generate the next invoice so we could
      # mutate the first billing date and generate the invoice after updating
      subscription.create_subscription_invoices

      OpenStruct.new(subscription: subscription.reload, errors: [])
    end
  end
end
