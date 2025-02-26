module Users
  class BillReserveOnboardingStatusDeriver
    NO_BILLS = 'no_bills'.freeze
    ONE_BILL = 'one_bill'.freeze
    UNFUNDED_BILLS = 'unfunded_bills'.freeze
    FUNDS_PENDING = 'funds_pending'.freeze
    BILL_IDENTIFIER = 'bill_identifier'.freeze
    AUTOMATION_PLUS = 'automation_plus'.freeze
    CATCH_UP = 'catch_up'.freeze

    attr_reader :user, :account

    def initialize(account:, user: nil)
      @user = user
      @account = account
    end

    def status
      if account_in_initial_funding_window? && initial_funding_status
        return initial_funding_status
      end
      return AUTOMATION_PLUS if show_automation_plus_fte?
      return CATCH_UP if show_catch_up_fte?

      ''.presence
    end

    private

    def initial_funding_status
      @initial_funding_status ||= begin
        return NO_BILLS if active_bills.empty?
        return ONE_BILL if active_bills.one?
        return UNFUNDED_BILLS if show_unfunded_fte?
        return FUNDS_PENDING if account.bill_reserve_fund_pending?

        BILL_IDENTIFIER if account.bill_suggestions_exist?
      end
    end

    def account_in_initial_funding_window?
      @account_in_initial_funding_window ||=
        !account.initially_funded_at? ||
        account.initially_funded_at.after?(14.days.ago)
    end

    def active_bills
      @active_bills ||= account.bills.active
    end

    def show_unfunded_fte?
      !account.active_automation_exists? && active_bills.many? && active_bills
        .count(&:underfunded_breadline?)
        .positive?
    end

    def show_automation_plus_fte?
      if user.present?
        !account.active_automation_exists? && !user.seen_fte?(
          FTE::Names.bill_automation_setup(account.id)
        )
      else
        !account.active_automation_exists?
      end
    end

    def show_catch_up_fte?
      if user&.present?
        dismissed_at = user.preferences.fetch(
          FTE::Names.bill_automation_catchup(account.id), nil
        )
        begin
          if dismissed_at.present? && DateTime.parse(dismissed_at).after?(5.days.ago)
            return false
          end
        rescue Date::Error
          # If the date is invalid, we assume the user has not dismissed the prompt
        end
      end

      account.active_automation_exists? && active_bills
        .count(&:underfunded_breadline?)
        .positive?
    end
  end
end
