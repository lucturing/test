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

    def snapshotter
      @snapshotter ||= Accounts::BalanceSnapshotter.new(account: account)
    end

    def process
      snapshotter.capture
      account.reload
      if account.closed?
        record_account_closure
        return true
      end
      capture_balances

      handle_dd_tier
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
      MonthlyAccountSnapshot.find_by(
        account: account,
        month: Time.current.month,
        year: Time.current.year
      )
    end

    def record_account_closure
      unless current_snapshot.starting_recorded_at
        current_snapshot.update(
          starting_available_balance_in_cents:
            snapshotter.balances.total_balance,
          starting_current_balance_in_cents:
            snapshotter.balances.total_current_balance,
          starting_recorded_at: Time.current
        )
      end

      unless current_snapshot.ending_recorded_at
        current_snapshot.update(
          ending_available_balance_in_cents: snapshotter.balances.total_balance,
          ending_current_balance_in_cents:
            snapshotter.balances.total_current_balance,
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

    def handle_dd_tier
      # this is run in the new month, so assess this month based on last month's
      # data and qualifications
      vip_manager =
        Tiers::Vip.new(
          account: account,
          affected_month: Time.current.month,
          affected_year: Time.current.year
        )

      vip_manager.enable_if_qualifies

      # was VIP last month but isnt this month, so run disablement
      if vip_manager.previous_snapshot.is_vip? &&
           !vip_manager.affected_snapshot.is_vip?
        vip_manager.disable
      end
    end

    def capture_balances
      unless previous_snapshot.ending_recorded_at
        previous_snapshot.update(
          ending_available_balance_in_cents: snapshotter.balances.total_balance,
          ending_current_balance_in_cents:
            snapshotter.balances.total_current_balance,
          ending_recorded_at: Time.current
        )
      end

      unless previous_snapshot.avg_daily_balance_in_cents_recorded_at
        snaps =
          account.balance_snapshots.where(recorded_at: 1.month.ago.all_month)
        if snaps.present?
          days_in_month = 1.month.ago.end_of_month.day
          daily_avg = snaps.sum(:eod_source_balance_in_cents) / days_in_month

          previous_snapshot.update(
            avg_daily_balance_in_cents: daily_avg,
            avg_daily_balance_in_cents_recorded_at: Time.current
          )
        end
      end

      unless current_snapshot.starting_recorded_at
        current_snapshot.update(
          starting_available_balance_in_cents:
            snapshotter.balances.total_balance,
          starting_current_balance_in_cents:
            snapshotter.balances.total_current_balance,
          starting_recorded_at: Time.current
        )
      end
    end
  end
end
