module BillPayments
  class Creator
    attr_reader :errors, :bp

    def initialize
      @errors = []
    end

    def set_error(field, value)
      @errors << { field: field, error: value }
    end

    def create(params:, user:, account:)
      d = OpenStruct.new(params)
      bcp = d.bill_counterparty

      set_error('user', 'Must be present') unless user.present?
      unless user.tp_person_id.present?
        set_error('user', 'Is not ready to make bill payments')
      end
      set_error('account', 'Must be present') unless account.present?
      set_error('bill_counterparty', 'Must be present') unless bcp.present?

      unless bcp.tp_id.present?
        set_error(
          'bill_counterparty',
          'Is not yet registered to receive payments'
        )
      end

      unless user.accounts.pluck(:id).include?(bcp.account_id)
        set_error('bill_counterparty', 'Cannot be accessed by the user')
      end

      return nil if @errors.present?

      @bp =
        BillPayment.new(
          creator: user,
          account: account,
          bill_counterparty: bcp,
          amount_in_cents: d.amount_in_cents,
          memo: d.memo,
          send_date: d.send_date,
          due_date: d.due_date || d.send_date
        )

      bp.save

      unless bp.persisted?
        bp.errors.messages.map { |attr, val| set_error(attr.to_s, val) }
        return bp
      end

      response = Treasury::BillPayment.new.create(params: tp_params)

      if response.data&.id.present?
        bp.update(
          tp_id: response.data.id,
          processed_at: Time.now.utc,
          tp_error: nil,
          tp_status: response.data.status,
          deliver_by_date: response.data.deliver_by_date
        )
      else
        if response.data.error.present?
          err = response.data.error.to_s
          if err.include?('cannot be made on start date')
            if bp.send_date <= Date.today
              cutoff_time = Time.parse("#{bp.send_date} 15:00:00.000Z")
              set_error(
                'start_date',
                "It's past today's cut-off time, this will need scheduled for the next business day"
              )
            else
              set_error(
                'start_date',
                "This can't be scheduled for a Saturday, Sunday, or a holiday."
              )
            end
          else
            set_error('amount_in_cents', 'Could not be scheduled')
          end
        else
          set_error('amount_in_cents', 'Could not be scheduled')
        end
        bp.destroy
      end
      bp
    end

    def tp_params
      {
        account_id: bp.account.tp_id,
        amount: '%.2f' % (bp.amount_in_cents.to_f / 100),
        billpay_counterparty_id: bp.bill_counterparty.tp_id,
        memo: bp.memo,
        person_id: bp.creator.tp_person_id,
        start_date: bp.send_date
      }
    end
  end
end
