module Accounts
  class RiskEvaluator
    AGE_THRESHOLD = 30

    RECENT_RANGE_DAYS = 30
    RECENT_BALANCE_THRESHOLD_IN_CENTS = 500_000

    MIN_FUNDING_DEPOSITS = 20_000_00

    attr_reader :account, :assessments

    def initialize(account:)
      @account = account
      @assessments = {}
    end

    def process
      run_assessment
      assessments
    end

    def run_assessment
      @assessments[:account_maturity_passes] = mature_account?

      @assessments[:recent_balance_avg] = recent_balance_avg
      @assessments[:recent_balance_passes] = meets_recent_balance?

      @assessments[:dir_dep_sum] = dir_dep_sum
      @assessments[:known_good_transfer_funds_sum] =
        known_good_transfer_funds_sum
      @assessments[:pending_good_transfer_funds_sum] =
        pending_good_transfer_funds_sum
      @assessments[:known_good_funds_deposit_sum] = known_good_funds_deposit_sum
      @assessments[:min_funding_passes] = meets_min_funding?

      @assessments[:risk_score] = derived_risk
    end

    def is_team_or_cab?
      cohort_ids = account.users.map(&:cohort_id).uniq
      cohort_ids.include?(4) || cohort_ids.include?(1)
    end

    def derived_risk
      return Accounts::RiskUpdater::LOWEST_RISK if is_team_or_cab?
      if [mature_account?, meets_recent_balance?, meets_min_funding?].uniq == [
           true
         ]
        Accounts::RiskUpdater::LOWEST_RISK
      else
        Accounts::RiskUpdater::STANDARD_RISK
      end
    end

    def mature_account?
      account.created_at < AGE_THRESHOLD.days.ago
    end

    def meets_recent_balance?
      recent_balance_avg >= RECENT_BALANCE_THRESHOLD_IN_CENTS
    end

    def meets_min_funding?
      known_good_funds_deposit_sum >= MIN_FUNDING_DEPOSITS
    end

    def known_good_funds_deposit_sum
      dir_dep_sum + known_good_transfer_funds_sum
    end

    def recent_balance_avg
      return @recent_balance_avg if @recent_balance_avg
      snaps =
        BalanceSnapshot.where(
          recorded_at:
            RECENT_RANGE_DAYS.days.ago.beginning_of_day..Time.current,
          obj: account
        )
      sum = snaps.sum(:current_balance).to_f
      count = snaps.count

      return 0 if count == 0
      @recent_balance_avg = (sum / count).to_f.round
    end

    def dir_dep_sum
      @dir_dep_sum ||=
        account.trans.real.credit.direct_deposit.sum(:amount_in_cents)
    end

    def pending_good_transfer_funds_sum
      @pending_good_transfer_funds_sum ||=
        base_xfers_query
          .where(
            'processed_at > ? and transaction_appeared_at > ?',
            30.days.ago,
            30.days.ago
          )
          .sum(:amount_in_cents)
    end

    def known_good_transfer_funds_sum
      base_xfers_query
        .where(
          'processed_at < ? and transaction_appeared_at < ?',
          30.days.ago,
          30.days.ago
        )
        .sum(:amount_in_cents)
    end

    private

    def base_xfers_query
      base_xfers_query =
        Transfer
          .where(from_type: 'Counterparty', account: account)
          .processed
          .not_canceled
          .not_errored
    end
  end
end
