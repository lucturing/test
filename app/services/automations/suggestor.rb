module Automations
  class Suggestor
    attr_reader :account, :frequency, :excluded_automation_ids

    def initialize(account:, frequency:, excluded_automation_ids: [])
      @account = account
      @frequency = frequency # deposit frequency
      @excluded_automation_ids = excluded_automation_ids
    end

    def suggestions
      account
        .bills
        .flex
        .active
        .map do |bill|
          Suggestors::Bill.new(
            bill: bill,
            deposit_frequency: frequency,
            excluded_automation_ids: excluded_automation_ids
          ).suggestion
        end +
        account
          .goals
          .active
          .map do |goal|
            Suggestors::Goal.new(
              goal: goal,
              deposit_frequency: frequency,
              excluded_automation_ids: excluded_automation_ids
            ).suggestion
          end
    end
  end
end
