module Subscriptions
  class Creator
    attr_reader :household,
                :subscription_plan,
                :subscription,
                :errors,
                :charger,
                :first_invoice

    def initialize(
      household:,
      subscription_plan:,
      billing_account: nil,
      first_billing_date: nil
    )
      @household = household
      @subscription_plan = subscription_plan
      @billing_account = billing_account
      @first_billing_date = first_billing_date
      @errors = []
    end

    def process
      if household
           .subscriptions
           .active
           .where(subscription_plan: subscription_plan)
           .exists?
        @errors << {
          field: 'billing_account',
          error: 'You already have an active subscription to this plan.'
        }
        return false
      end

      unless subscription.save
        @errors = subscription.errors
        return false
      end

      if subscription_plan.bill_immediately?
        @first_invoice = subscription.reload.subscription_invoices.first
        if first_invoice
          @charger = SubscriptionInvoices::Processor.new(invoice: first_invoice)
          charger.process

          unless charger.invoice.completed?
            @errors << {
              field: 'billing_account',
              error:
                'We were unable to process your subscription payment at this time. Please ensure you have enough funds and try again.'
            }
            return false
          end
        else
          @errors << {
            field: 'billing_account',
            error:
              'We were unable to process your subscription payment at this time. Please contact your Concierge.'
          }
          return false
        end
      end
      Subscriptions::ZetaPlusFeatureManager.new(subscription: subscription)
        .enable
    end

    def subscription
      @subscription ||=
        Subscription.new(
          billing_account: billing_account,
          subscription_plan: subscription_plan,
          amount_in_cents: subscription_plan.amount_in_cents,
          free_trial_ends_on: first_billing_date,
          first_billing_date: first_billing_date,
          status: 'active',
          subscriber: household
        )
    end

    private

    def billing_account
      @billing_account ||=
        household.accounts.open.joint.first || household.accounts.open.last
    end

    # this is potentially preset by #initialize on purpose. see Subscriptions::PlanChanger
    def first_billing_date
      @first_billing_date ||= subscription_plan.calc_billing_start_date
    end
  end
end
