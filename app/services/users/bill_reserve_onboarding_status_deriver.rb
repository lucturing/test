module Users
  class BillReserveOnboardingStatusDeriver
    NO_BILLS = 'no_bills'
    ONE_BILL = 'one_bill'
    UNFUNDED_BILLS = 'unfunded_bills'
    FUNDS_PENDING = 'funds_pending'
    BILL_IDENTIFIER = 'bill_identifier'
    AUTOMATION_PLUS = 'automation_plus'

    attr_reader :user, :account

    def initialize(user:, account:)
      @user = user
      @account = account
    end

    def status
      if account_in_initial_funding_window?
        return NO_BILLS if active_bills.empty?
        # The prompts below are available to the account IF it is NOT funded or it’s been less than 14 days since funding. They are listed in priority order and only one prompt should appear at a time.
        # Priority 1: Add another bill prompt
        # As a user with one bill, I should be prompted to pay more.
        # Trigger: The account has one single bill AND (the account IS NOT funded OR funding is less than 14 days ago)
        # Copy: One down, more to go. Add your next bill now.
        # Target:
        # If the user has identified bills, go to the billing identifier ELSE go to add bill manually flow.
        # Dismiss: When the account has more than 1 bill.
        return ONE_BILL if active_bills.one?

        # Priority 2: Fund bills prompt
        # As a user with more than one unfunded bill, I'm prompted to catch up on the bills
        # Trigger: The account has more than one unfunded bill AND (the account IS NOT funded or funding is less than 14 days ago).
        # Copy: Cycles between these two
        # Plan ahead! Add funds to cover upcoming bills.
        # Alternative: Avoid missed payments! Add funds now to stay on top of your bills.
        # Target:  Select bills to fund page [ENG-8374]
        # Dismiss: When bills are caught up.
        if active_bills.many? && active_bills.count(&:underfunded_breadline?).positive?
          return UNFUNDED_BILLS
        end
        # Priority 3: Funds are on the way prompt
        # As a user with a pending bill disbursement transfer, I am prompted to update my bill payment information.
        # Trigger: Transfer that targets bills is pending OR in progress OR funds are held AND account not subscribed
        # Copy: Funds are on the way! Update each bill provider to avoid missed payments.
        # Target: Transfer details.
        # Dismiss: When catchup transfer funds are
        # released OR
        # returned OR
        # canceled.

        return FUNDS_PENDING if account.bill_reserve_fund_pending?

        # Priority 4: Bill Identifier
        # As a user with identified bills, I am prompted to add them.
        # Trigger: The user's counterparty has identified bills AND (the account IS NOT funded OR funding is less than 14 days ago)
        # Copy: We spotted more bills! Add them to Bill Reserve to stay organized.
        # Target: Bill identifier - “We found your bills”  Banking: Bills
        # Dismiss:
        # When the user adds bills from the identifier.
        # Mark the FTE as seen if the user taps the “x”.
        return BILL_IDENTIFIER if account.bill_suggestions_exist?
      end
      # Priority 5: Automation+ prompt:
      # There is no change here, but we should test to see if it still works. ENG-8293 .
      # !hasAutomation && !hideFte && !hasUserSeen(zetaPlusFteName);
      if !account.active_automation_exists? && !user.seen_fte?(
        FTE::Names.bill_automation_setup(account.id)
      )
        return AUTOMATION_PLUS
      end

      ''.presence
    end

    def account_in_initial_funding_window?
      @account_in_initial_funding_window ||= !account.initially_funded_at? || account.initially_funded_at.after?(14.days.ago)
    end

    def active_bills
      account.bills.active
    end
  end
end
