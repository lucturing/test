module FTE
  class Names
    BILL_RESERVE_AUTOMATION_SETUP_FTE = 'billReserveAutomationSetup'.freeze

    class << self
      def all
        [
          BILL_RESERVE_AUTOMATION_SETUP_FTE
        ]
      end

      def for_account(fte_name, account_id)
        "#{fte_name}.#{account_id}"
      end

      def bill_automation_setup(account_id)
        for_account(BILL_RESERVE_AUTOMATION_SETUP_FTE, account_id)
      end
    end
  end
end
