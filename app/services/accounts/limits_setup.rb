module Accounts
  class LimitsSetup
    DEFAULT_LIMIT_TYPES = %w[ach_credit ach_debit mrdc wire]

    attr_reader :account

    delegate :limit_restrictions, to: :account

    def initialize(account:)
      @account = account
    end

    def process
      DEFAULT_LIMIT_TYPES.map do |type|
        LimitRestriction::VALID_PERIODS.map do |period|
          next if limit_restrictions.exists?(limit_type: type, period: period)

          amount =
            Limits::Finder.amount_for(
              account: account,
              limit_type: type,
              period: period
            )

          creator =
            Limits::Creator.new(
              creator: Admin.system_account,
              params: {
                creator_notes: 'New account limit setting',
                limited_object_id: account.id,
                limited_object_type: account.class,
                limit_type: type,
                period: period,
                amount_in_cents: amount,
                activate_on: Time.current
              }
            )
          creator.create
        end
      end
    end
  end
end
