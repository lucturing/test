module FboMigration
  class SubaccountBalanceReplenisher
    attr_reader :account, :errors, :transfers

    def initialize(account:)
      @account = account
      @errors = []
      @transfers = []
    end

    def process
      create_transfers_for_subaccounts
      errors.empty?
    end

    def all_subaccounts_replenished?
      (transfers || []).count == subaccounts.count
    end

    private

    def create_transfers_for_subaccounts
      @transfers =
        subaccounts.map { |sa| break unless create_replenishment_book_xfer(sa) }
    end

    def subaccounts
      @subaccounts ||=
        account
          .subaccounts
          .active
          .filter do |sa|
            sa.migrated_from.present? &&
              !sa.migrated_from.balance_in_cents_at_close.zero?
          end
          .sort_by { |sa| -sa.migrated_from.balance_in_cents_at_close }
    end

    def create_replenishment_book_xfer(subaccount)
      xfer_amount = subaccount.migrated_from.balance_in_cents_at_close
      if xfer_amount.zero? || account.balances.checking_balance < xfer_amount
        return false
      end

      Transfers::Creator
        .new(
          data: {
            amount_in_cents: xfer_amount,
            from_type: account.class.name,
            from_id: account.id,
            to_type: subaccount.class.name,
            to_id: subaccount.id,
            service: Transfer::DEFAULT_SERVICE,
            process_on: Date.current,
            process_now: true
          },
          user: account.primary_user
        )
        .tap do |creator|
          creator.create
          errors << creator.errors.first if creator.errors.present?
        end
    end
  end
end
