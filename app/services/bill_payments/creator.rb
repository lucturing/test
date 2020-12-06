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

      set_error('user', 'must be present') unless user.present?
      set_error('account', 'must be present') unless account.present?
      set_error('bill_counterparty', 'must be present') unless bcp.present?

      unless user.accounts.pluck(:id).include?(bcp.account_id)
        set_error('bill_counterparty', 'cannot be accessed by the user')
      end

      return nil if @errors.present?

      @bp =
        BillPayment.new(
          creator: user,
          account: account,
          bill_counterparty: bcp,
          amount_in_cents: d.amount_in_cents,
          memo: d.memo,
          send_date: d.send_date
        )

      bp.save

      unless bp.persisted?
        bp.errors.messages.map { |attr, val| set_error(attr.to_s, val) }
        return nil
      end

      response = Treasury::BillPayment.new.create(params: tp_params)

      if response.success? && response.data&.id.present?
        bp.update(
          tp_id: response.data.id,
          processed_at: Time.now.utc,
          tp_error: nil,
          tp_status: response.data.status
        )
      else
        bp.update(
          processed_at: Time.now.utc,
          tp_error: response.data.error,
          status: response.data.status
        )
        set_error('amount_in_cents', 'could not be registered in tp')
      end
      bp
    end

    def tp_params
      {
        account_id: bp.account.tp_id,
        amount: (bp.amount_in_cents.to_f / 100).to_s,
        billpay_counterparty_id: bp.bill_counterparty.tp_id,
        memo: bp.memo,
        person_id: bp.user.tp_person_id,
        start_date: bp.send_date
      }
    end
  end
end
