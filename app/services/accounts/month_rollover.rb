module Accounts
  class MonthRollover
    class << self
      def enqueue
        accounts_active_this_month
          .pluck(:id)
          .map { |id| Accounts::MonthRolloverJob.perform_later(id: id) }
      end

      def accounts_active_this_month
        Account
          .where(
            closed_at:
              Time.current.beginning_of_month..Time.current.end_of_month
          )
          .or(
            Account.not_closed.where(
              'created_at <= ?',
              Time.current.end_of_month
            )
          )
      end
    end

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def initialize_new_account
      MonthlyAccountSnapshot.create(
        account: account,
        month: Time.current.month,
        year: Time.current.year,
        starting_current_balance_in_cents: 0,
        starting_available_balance_in_cents: 0,
        starting_recorded_at: Time.current
      )
    rescue ActiveRecord::RecordNotUnique
      true
    end

    def record_account_closure
      unless current_snapshot.starting_recorded_at
        current_snapshot.update(
          starting_available_balance_in_cents: balance_data.available_balance,
          starting_current_balance_in_cents: balance_data.current_balance,
          starting_recorded_at: Time.current
        )
      end

      unless current_snapshot.ending_recorded_at
        current_snapshot.update(
          ending_available_balance_in_cents: balance_data.available_balance,
          ending_current_balance_in_cents: balance_data.current_balance,
          ending_recorded_at: Time.current
        )
      end
    end

    def previous_snapshot
      return @previous_snapshot if @previous_snapshot
      args = {
        account: account,
        month: 1.month.ago.month,
        year: 1.month.ago.year
      }
      @previous_snapshot = MonthlyAccountSnapshot.find_by(args)
      return @previous_snapshot if @previous_snapshot
      @previous_snapshot =
        begin
          MonthlyAccountSnapshot.create(args.merge)
        rescue ActiveRecord::RecordNotUnique
          MonthlyAccountSnapshot.find_by(args)
        end
    end

    def current_snapshot
      return @current_snapshot if @current_snapshot
      args = {
        account: account,
        month: Time.current.month,
        year: Time.current.year
      }
      @current_snapshot = MonthlyAccountSnapshot.find_by(args)
      return @current_snapshot if @current_snapshot
      @current_snapshot =
        begin
          MonthlyAccountSnapshot.create(args)
        rescue ActiveRecord::RecordNotUnique
          MonthlyAccountSnapshot.find_by(args)
        end
    end

    def balance_data
      @balance_data ||=
        if account.closed?
          OpenStruct.new(
            available_balance: account.last_available_balance,
            current_balance: account.last_current_balance
          )
        else
          account.raw_balance_data(force_refresh: true)
        end
    end

    def process
      if account.closed?
        record_account_closure
        return true
      end

      unless balance_data.available_balance && balance_data.current_balance
        MonthRolloverJob
          .set(wait_until: 30.seconds.from_now)
          .perform_later(id: account.id)
      end

      unless previous_snapshot.ending_recorded_at
        previous_snapshot.update(
          ending_available_balance_in_cents: balance_data.available_balance,
          ending_current_balance_in_cents: balance_data.current_balance,
          ending_recorded_at: Time.current
        )
      end

      unless current_snapshot.starting_recorded_at
        current_snapshot.update(
          starting_available_balance_in_cents: balance_data.available_balance,
          starting_current_balance_in_cents: balance_data.current_balance,
          starting_recorded_at: Time.current
        )
      end

      handle_dd_tier
    end

    def handle_dd_tier
      unless current_snapshot.dd_payroll
        mgr = Tiers::Manager.new(tier: Tiers::Manager::DD_TIER, obj: account)
        last_month_qualified =
          mgr.qualifier.qualifies?(
            range_start: 1.month.ago.beginning_of_month,
            range_end: 1.month.ago.end_of_month
          )
        mgr.disabler.process unless last_month_qualified
      end
    end
  end
end
