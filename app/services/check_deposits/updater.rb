module CheckDeposits
  class Updater
    attr_accessor :deposit, :previous_status

    def initialize(check_deposit:)
      @deposit = check_deposit
    end

    def tp_data
      @tp_data ||=
        if HiddenTemple::Client.online?
          OpenStruct.new(
            HiddenTemple::CheckDeposit.new(check_deposit: deposit).retrieve
          )
        else
          deposit.upstream_data
        end
    end

    # if the check deposit was created in the last 5 mins, we're still waiting on initial errors from
    # CheckAlt and TP. Using 5 mins to allow for user uploading check images time.
    def newly_created?
      (Time.current - 5.minutes) < deposit.created_at
    end

    def process
      @previous_status = deposit.tp_status

      return false unless tp_data && tp_data['status'].present?

      deposit.tp_status = tp_data['status']

      # I've seen amount come through as nil randomly
      deposit.amount_in_cents =
        (BigDecimal(tp_data['amount']) * 100).to_i if tp_data['amount']
      deposit.tp_error = tp_data['error']
      deposit.sent_at = Time.current if deposit.tp_status == 'sent' &&
        !deposit.sent_at

      deposit.save
      deposit.update_release_status
      return true if deposit.no_error_notify
      return true unless status_changed?

      notifier =
        CheckDeposits::Responders::StatusChangeNotifier.new(
          check_deposit: deposit
        )

      if deposit.tp_status == 'error'
        notifier.process unless newly_created?
        CheckDeposits::Responders::AccountLockChecker.new(
          check_deposit: deposit
        ).process
      else
        notifier.process
      end
    end

    private

    def status_changed?
      previous_status != deposit.tp_status
    end
  end
end
