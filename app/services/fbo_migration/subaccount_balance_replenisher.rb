module FboMigration
  class SubaccountBalanceReplenisher
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      subaccounts.each { |sa| create_replenishment_book_xfer(sa) }
      true
    end

    private

    def subaccounts
      @subaccounts ||=
        account.subaccounts.active.filter { |sa| sa.migrated_from.present? }
    end

    def create_replenishment_book_xfer(subaccount)
      migrated_from = subaccount.migrated_from

      Transfers::Creator
        .new(
          data: {
            amount_in_cents: migrated_from.balance_in_cents_at_close,
            from_type: account.class.name,
            from_id: account.id,
            to_type: subaccount.class.name,
            to_id: subaccount.id,
            process_on: Date.current,
            process_now: true
          },
          user: account.primary_user
        )
        .tap { |creator| creator.create }
    end
  end
end
