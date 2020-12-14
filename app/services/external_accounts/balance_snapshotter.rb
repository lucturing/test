module ExternalAccounts
  class BalanceSnapshotter
    attr_accessor :external_account

    def initialize(external_account:)
      @external_account = external_account
    end

    def needs_updated
      # more than an hour ago
      external_account.last_data_update_at.to_i < (Time.now.utc - 1.hour).to_i
    end

    def capture
      external_account.update_from_source if needs_updated
      existing =
        BalanceSnapshot.find_by(
          obj: external_account, recorded_at: Time.now.utc.beginning_of_day
        )
      if existing
        existing.update(current_balance: external_account.balance_in_cents)
      else
        BalanceSnapshot.create(
          obj: external_account,
          recorded_at: Time.now.utc.beginning_of_day,
          current_balance: external_account.balance_in_cents
        )
      end
    rescue ActiveRecord::RecordNotUnique
      BalanceSnapshot.find_by(
        obj: external_account, recorded_at: Time.now.utc.beginning_of_day
      ).update(current_balance: external_account.balance_in_cents)
    end
  end
end
