module BillPayments
  class Creator
    attr_reader :errors, :bp

    def initialize
      @errors = []
    end

    def set_error(field, value)
      @errors << { field: field, error: value }
    end

    def create(params:, user:, account:, from:)
      d = OpenStruct.new(params)
      bcp = d.bill_counterparty

      set_error('user', 'Must be present') unless user.present?
      set_error('account', 'Must be present') unless account.present?
      set_error('bill_counterparty', 'Must be present') unless bcp.present?

      if d.amount_in_cents < 500
        set_error(
          'amount_in_cents',
          'Amount must be at least $5 for us to send this check on your behalf.'
        )
      end

      if d.amount_in_cents > 1_000_000
        set_error(
          'amount_in_cents',
          'Amount exceeds the $10,000 limit for mailing a check.'
        )
      end

      return nil if @errors.present?

      unless user.owner_id_for_account(account).present?
        set_error('user', 'Is not ready to make bill payments')
      end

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
          due_date: d.due_date || d.send_date,
          context: d.context,
          from: from
        )

      bp.save

      unless bp.persisted?
        bp.errors.messages.map { |attr, val| set_error(attr.to_s, val) }
        return bp
      end

      response = bp.vault_client.bill_payment_api.create(params: bp.tp_params)

      if response.data&.id.present?
        bp.update_from_tp_data(response.data)
      else
        if response.data.error.present?
          err = response.data.error.to_s
          if err.include?(Registerer::DATE_BASED_ERROR)
            if bp.send_date <= Date.today
              cutoff_time = Time.parse("#{bp.send_date} 15:00:00.000Z")
              set_error(
                'start_date',
                "It's past today's cut-off time, this will need scheduled for the next business day"
              )
            else
              set_error(
                'start_date',
                'This payment cannot be scheduled for a weekend or a bank holiday. Please change the payment date and try again.'
              )
            end
          elsif err.downcase.include?(Registerer::LIMIT_ERROR)
            set_error(
              'amount_in_cents',
              'Amount exceeds the limit for mailing a check.'
            )
          else
            ErrorLog.create(
              source: bcp,
              message:
                "Bill payment registration error - #{err} - #{
                  response.data.to_s
                }",
              location: 'BillPayments::Creator#create'
            )
            set_error('amount_in_cents', 'Payment could not be scheduled.')
          end
        else
          ErrorLog.create(
            source: bcp,
            message: "Bill payment registration error - #{response.data.to_s}",
            location: 'BillPayments::Creator#create'
          )
          set_error('amount_in_cents', 'Payment could not be scheduled.')
        end
        bp.destroy
      end
      bp
    end
  end
end
