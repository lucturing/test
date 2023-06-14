module Paychecks
  class Suggestor
    attr_reader :account, :frequency

    def initialize(account:, frequency:)
      @account = account
      @frequency = frequency
    end

    def suggestions
      account
        .bills
        .flex
        .active
        .map do |bill|
          OpenStruct.new(
            to: bill.bill_reserve,
            amount_in_cents: amount_in_cents_for(bill)
          )
        end
    end

    private

    def amount_in_cents_for(obj)
      if obj.is_a?(Bill)
        denominator =
          denominator_mapping.dig(frequency.to_s, obj.frequency.to_s) || 1
        (obj.amount_in_cents.to_f / denominator).ceil
      else
        obj.amount_in_cents
      end
    end

    # mapping of paycheck frequencies as top level keys with
    # the subobject being the frequency of the bill
    def denominator_mapping
      @denominator_mapping ||=
        {
          weekly: {
            weekly: 1,
            every_other_week: 2,
            semi_monthly: 2,
            monthly: 4,
            every_other_month: 8,
            quarterly: 13,
            semi_yearly: 26,
            yearly: 52
          }.stringify_keys,
          every_other_week: {
            weekly: 0.5,
            every_other_week: 1,
            semi_monthly: 2,
            monthly: 2,
            every_other_month: 4,
            quarterly: 6,
            semi_yearly: 13,
            yearly: 26
          }.stringify_keys,
          semi_monthly: {
            weekly: 0.4,
            every_other_week: 0.67,
            semi_monthly: 1,
            monthly: 2,
            every_other_month: 4,
            quarterly: 6,
            semi_yearly: 12,
            yearly: 24
          }.stringify_keys,
          monthly: {
            weekly: 0.2,
            every_other_week: 0.33,
            semi_monthly: 0.5,
            monthly: 1,
            every_other_month: 2,
            quarterly: 3,
            semi_yearly: 6,
            yearly: 12
          }.stringify_keys
        }.stringify_keys
    end
  end
end
