module Transactions
  class Upserter
    attr_reader :data, :account

    def initialize(data:, account:)
      @data = OpenStruct.new(data)
      @account = account
    end

    def process
      tx = Tran.find_by(account: account, tp_id: data.id)

      if tx
        tx.update(params_from_data)
      else
        params = params_from_data
        params[:transfer_id] = matched_ach&.id
        params[:goal_id] = goal&.id
        tx = Tran.create(params)
        Goals::Adjuster.new(tx: tx).process if tx.persisted? && tx.goal_id
      end
      tx
    end

    def matched_ach
      return nil unless data.ach_id
      @matched_ach ||= Transfer.find_by(tp_id: data.ach_id)
    end

    def goal
      return nil unless matched_ach
      if matched_ach.from.is_a?(Goal)
        matched_ach.from
      elsif matched_ach.to.is_a?(Goal)
        matched_ach.to
      else
        # just in case...
        nil
      end
    end

    def params_from_data
      {
        account_balance_in_cents: (BigDecimal(data.balance) * 100).to_i,
        amount_in_cents: (BigDecimal(data.amount) * 100).to_i,
        check_number: data.check_number,
        description: data.desc,
        fingerprint: data.fingerprint,
        name: data.summary,
        occurred_at: DateTime.parse(data.date),
        pending: false,
        tp_type: data.type || 'purchase',
        wire: data.wire,
        account: account,
        tp_ach_id: data.ach_id,
        tp_check_id: data.check_id,
        tp_wire_id: data.wire_id,
        tp_id: data.id
      }
    end
  end
end
