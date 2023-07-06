module Paychecks
  class Suggestor
    attr_reader :account, :frequency, :excluded_paycheck_ids

    def initialize(account:, frequency:, excluded_paycheck_ids: [])
      @account = account
      @frequency = frequency # paycheck frequency
      @excluded_paycheck_ids = excluded_paycheck_ids
    end

    def suggestions
      account
        .bills
        .flex
        .active
        .map do |bill|
          Suggestors::Bill.new(
            bill: bill,
            pay_frequency: frequency,
            excluded_paycheck_ids: excluded_paycheck_ids
          ).suggestion
        end +
        account
          .goals
          .active
          .map do |goal|
            Suggestors::Goal.new(
              goal: goal,
              pay_frequency: frequency,
              excluded_paycheck_ids: excluded_paycheck_ids
            ).suggestion
          end
    end
  end
end
