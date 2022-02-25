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

      return nil if @errors.present?

      unless user.owner_id_for_account(account).present?
        set_error('user', 'Is not ready to make bill payments')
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

      bp
    end
  end
end
