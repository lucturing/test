module FTE
  class Names
    BILL_RESERVE_AUTOMATION_SETUP_FTE = 'billReserveAutomationSetup'.freeze
    BILL_RESERVE_CATCHUP_FTE = 'billReserveCatchUpPromptDismissed'.freeze

    class << self
      def all
        [
          BILL_RESERVE_AUTOMATION_SETUP_FTE,
          BILL_RESERVE_CATCHUP_FTE
        ]
      end

      def for_account(fte_name, account_id)
        "#{fte_name}.#{account_id}"
      end

      def bill_automation_catchup(account_id)
        for_account(BILL_RESERVE_CATCHUP_FTE, account_id)
      end

      def bill_automation_setup(account_id)
        for_account(BILL_RESERVE_AUTOMATION_SETUP_FTE, account_id)
      end
    end
  end
end
