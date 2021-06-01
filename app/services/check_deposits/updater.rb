module CheckDeposits
  class Updater
    attr_accessor :obj

    def initialize(check_deposit:)
      @obj = check_deposit
    end

    def tp_data
      @tp_data ||=
        if HiddenTemple::Client.online?
          OpenStruct.new(HiddenTemple::Check.new(check_deposit: obj).retrieve)
        else
          check_deposit.vault_client.check_deposit_api.get(id: obj.tp_id).data
        end
    end

    def process
      tp_data # invoke the query to the remote
      previous_status = obj.tp_status

      return false unless tp_data && tp_data['status'].present?

      obj.update(
        tp_status: tp_data['status'],
        amount_in_cents: (BigDecimal(tp_data['amount']) * 100).to_i,
        tp_error: tp_data['error']
      )

      return true if obj.no_error_notify

      if previous_status != 'error' && obj.tp_status == 'error'
        ActivityEvent.create(
          user: obj.creator,
          event: Activity::CheckDeposits::DepositError::EVENT,
          meta: { id: obj.id }
        )
        if obj.creator.partner
          ActivityEvent.create(
            user: obj.creator.partner,
            event: Activity::CheckDeposits::DepositError::EVENT,
            meta: { id: obj.id }
          )
        end
      elsif previous_status != 'returned' && obj.tp_status == 'returned'
        ActivityEvent.create(
          user: obj.creator,
          event: Activity::CheckDeposits::ReturnedError::EVENT,
          meta: { id: obj.id }
        )
        if obj.creator.partner
          ActivityEvent.create(
            user: obj.creator.partner,
            event: Activity::CheckDeposits::ReturnedError::EVENT,
            meta: { id: obj.id }
          )
        end
      end
    end
  end
end
