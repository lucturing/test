module Subscriptions
  class InvoiceCreator
    attr_reader :subscription

    delegate :billing_dates,
             :billing_account,
             :amount_in_cents,
             :subscription_plan,
             :first_billing_date,
             :active?,
             to: :subscription

    def initialize(subscription:)
      @subscription = subscription
    end

    def process
      return nil unless active?
      existing =
        SubscriptionInvoice.find_by(
          subscription: subscription,
          date_of_billing: billing_dates.first
        )
      return existing if existing

      begin
        subscription.subscription_invoices.create(
          amount_in_cents: amount_in_cents,
          date_of_billing: billing_dates.first,
          status: SubscriptionInvoice::PENDING_KEY,
          account: billing_account
        )
      rescue ActiveRecord::RecordNotUnique
        SubscriptionInvoice.find_by(
          subscription: subscription,
          date_of_billing: billing_dates.first
        )
      end
    end

    def billing_dates
      RecurringSchedule
        .new(
          obj:
            OpenStruct.new(
              frequency: subscription_plan.frequency,
              day_one: first_billing_date.day,
              month_one: first_billing_date.month,
              starts_on: first_billing_date
            )
        )
        .list
        .select { |d| d > Date.current }
    end
  end
end
