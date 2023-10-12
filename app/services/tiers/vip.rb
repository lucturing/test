module Tiers
  class Vip
    FEATURES = [Bank::MRDC_FEATURE, Bank::WIRES_FEATURE]
    DD_TIER = 'direct_deposit'
    DD_TIER_MINIMUM_IN_CENTS = 1000_00
    AVG_BALANCE_MINIMUM_IN_CENTS = 5_000_00

    attr_reader :account, :affected_month, :affected_year, :base_date

    def initialize(
      account:,
      affected_month: Time.current.month,
      affected_year: Time.current.year
    )
      @account = account
      @affected_month = affected_month
      @affected_year = affected_year
      @base_date = Date.parse("#{affected_year}-#{affected_month}-01")
    end

    def current_snapshot
      @affected_snapshot ||=
        begin
          MonthlyAccountSnapshot.find_or_create_by(
            account: account,
            month: base_date.month,
            year: base_date.year
          )
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          MonthlyAccountSnapshot.find_or_create_by(
            account: account,
            month: base_date.month,
            year: base_date.year
          )
        end
    end

    def next_snapshot
      @next_snapshot ||=
        begin
          MonthlyAccountSnapshot.find_or_create_by(
            account: account,
            month: (base_date + 1.month).month,
            year: (base_date + 1.month).year
          )
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          MonthlyAccountSnapshot.find_or_create_by(
            account: account,
            month: (base_date + 1.month).month,
            year: (base_date + 1.month).year
          )
        end
    end

    def previous_snapshot
      @previous_snapshot ||=
        begin
          MonthlyAccountSnapshot.find_or_create_by(
            account: account,
            month: (base_date - 1.month).month,
            year: (base_date - 1.month).year
          )
        rescue ActiveRecord::RecordNotUnique, PG::UniqueViolation
          MonthlyAccountSnapshot.find_or_create_by(
            account: account,
            month: (base_date - 1.month).month,
            year: (base_date - 1.month).year
          )
        end
    end

    # As of right now, is there sufficient DD in this month?
    def qualifies_for_direct_deposit
      @qualifies_for_direct_deposit ||=
        Tran
          .direct_deposit
          .credit
          .where(account: account, occurred_at: base_date.all_month)
          .sum(:amount_in_cents) >= DD_TIER_MINIMUM_IN_CENTS
    end

    # as of right now, did last month meet AVG Balance requirements?
    def qualifies_for_avg_balance
      return false unless previous_snapshot
      @qualifies_for_avg_balance ||=
        previous_snapshot.avg_daily_balance_in_cents.to_i >=
          AVG_BALANCE_MINIMUM_IN_CENTS
    end

    def enable_if_qualifies
      return if account.closed?
      already_vip = false

      # DD Payroll is checked within the month of base_date, this month gets flagged vip
      # and next month gets the interest rate applied.
      if qualifies_for_direct_deposit
        already_vip = current_snapshot.is_vip?
        current_snapshot.update(is_vip: true)
        next_snapshot.update(
          is_vip: true,
          dd_payroll: next_snapshot.dd_payroll || true,
          dd_payroll_set_at: next_snapshot.dd_payroll_set_at || Time.current,
          interest_rate:
            account.interest_eligible ? Account::DD_TIER_INTEREST_RATE : 0
        )
      end

      # AVG Bal is set at the start of the month, so it applies to this month only, not next.
      # this month gets flagged vip and gets updated interest.
      if qualifies_for_avg_balance
        already_vip = current_snapshot.is_vip?
        current_snapshot.update(
          is_vip: true,
          avg_daily_balance_enabled: true,
          avg_daily_balance_enabled_at: Time.current,
          interest_rate:
            account.interest_eligible ? Account::DD_TIER_INTEREST_RATE : 0
        )
      end

      # exit if was already vip so we dont re-notify or anything.
      return true if already_vip

      # exit if the user doenst qualify for VIP
      unless qualifies_for_direct_deposit || qualifies_for_avg_balance
        return false
      end

      account.owners.each do |owner|
        Referrals::Vip.new(user: owner, team: account.team).enable
      end

      account.update_card_limits

      FEATURES.map do |feature|
        account.bank_features.find_by(name: feature).enable!
      end

      if !previous_snapshot.is_vip? && account.interest_eligible
        account.owners.map do |owner|
          ActivityEvent.create(
            user: owner,
            event: Activity::Vip::Enabled::EVENT,
            meta: {
              team_id: account&.team&.id,
              tran_id: account.trans.credit.direct_deposit.last&.id,
              account_id: account.id,
              avg_balance_qualified: qualifies_for_avg_balance
            }
          )
        end
      end
    end

    def disable
      FEATURES.map do |feature|
        account.bank_features.find_by(name: feature).disable!
      end

      # Any user set limits on cards that are over the risk score shift max need reset
      physical_card_limit_max = account.bank.standard_day_physical_card_limit
      virtual_card_limit_max = account.bank.standard_day_virtual_card_limit
      LimitRestriction
        .where(limited_object: account.cards)
        .where.not(user_set_limit_at: nil)
        .map do |lr|
          max =
            if lr.limited_object.physical?
              physical_card_limit_max
            else
              virtual_card_limit_max
            end
          lr.update(user_set_limit_at: nil) if lr.amount_in_cents > max
        end

      account.update_card_limits

      account.owners.each do |owner|
        Referrals::Vip.new(user: owner, team: account.team).disable

        ActivityEvent.create(
          user: owner,
          event: Activity::Vip::Disabled::EVENT,
          meta: {
            account_id: account.id,
            team_id: account&.team&.id
          }
        )
      end
    end
  end
end
