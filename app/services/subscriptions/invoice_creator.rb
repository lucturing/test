module Subscriptions
  class InvoiceCreator
    attr_reader :subscription

    def initialize(subscription:)
      @subscription = subscription
    end

    def process
      existing =
        SubscriptionInvoice.find_by(
          subscription: subscription,
          date_of_billing: billing_dates.first
        )
      return existing if existing

      subscription.subscription_invoices.create(
        amount_in_cents: subscription.amount_in_cents,
        date_of_billing: billing_dates.first,
        status: SubscriptionInvoice::PENDING_KEY,
        account: subscription.billing_account
      )
    end

    def billing_dates
      RecurringSchedule.new(
        obj:
          OpenStruct.new(
            frequency: subscription.subscription_plan.frequency,
            day_one: subscription.first_billing_date.day,
            month_one: subscription.first_billing_date.month,
            starts_on: subscription.first_billing_date
          )
      ).list
    end
  end
end
