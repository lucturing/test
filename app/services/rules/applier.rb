module Rules
  class Applier
    attr_reader :tx, :rule

    delegate :effect, to: :rule

    def initialize(tx:, rule:)
      @tx = tx
      @rule = rule
    end

    def process
      case rule.rule_type
      when 'category'
        apply_category
      when 'spend_from_bill', 'spend_from_goal', 'spend_from_subaccount'
        apply_spend_from
      else
        nil
      end
      tx
    end

    def apply_category
      return false if tx.category_editor_id # dont override user settings
      effect.map do |attribute, value|
        if attribute == 'category_id'
          if Category.where(id: value).exists?
            begin
              tx.update(
                category_id: value,
                applied_rule_ids:
                  (tx.applied_rule_ids.map(&:to_i) + [rule.id]).uniq.compact
              )
            rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
              return false
            end
          else
            ErrorLog.create(
              location: "#{self.class.name}#apply_category",
              data: effect,
              message: 'Category no longer exists',
              source: rule
            )
            rule.update(deleted_at: Time.current)
          end
        end
      end
    end

    def apply_spend_from
      return false if tx.pending? || tx.archived_at

      # do an idempotency key check - purpose of which is to ensure that spend from is
      # only applied once despite race conditions
      begin
        ikey =
          IdempotencyKey.create(
            key: "tx-#{tx.id}-apply-spend-from",
            location: "#{self.class}#apply_spend_from"
          )
      rescue ActiveRecord::RecordNotUnique
        return false
      end

      effect.map do |attribute, value|
        if attribute == 'bill_id'
          apply_to_bill(bill_id: value)
        elsif attribute.in? %w[subaccount_id goal_id]
          apply_to_subaccount(subaccount_id: value)
        end
      end
    end

    def apply_to_bill(bill_id:)
      if tx.bill_payment_id || tx.subaccount_id || tx.credit? ||
           tx.spend_from_editor_id
        return false
      end

      bill = Bill.where(creator_id: tx.account.user_ids).find_by(id: bill_id)
      return unless bill && bill.active?

      bp = bill.upcoming_or_uncashed_bill_payments.order(:due_date).first
      return unless bp && bp.trans.empty?

      ActiveRecord::Base.transaction do
        begin
          tx.update(
            bill_payment_id: bp.id,
            applied_rule_ids:
              (tx.applied_rule_ids.map(&:to_i) + [rule.id]).uniq.compact
          )
        rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
          return false
        end
        bp.update(transaction_appeared_at: tx.created_at)
      end
    end

    def apply_to_subaccount(subaccount_id:)
      if tx.subaccount_id || tx.bill_payment_id || tx.spend_from_editor_id
        return false
      end
      subaccount =
        Subaccount
          .where(creator_id: tx.account.user_ids)
          .find_by(id: subaccount_id)
      return unless subaccount && subaccount.active?
      li = nil

      ActiveRecord::Base.transaction do
        if tx.amount_in_cents < 0
          return false if tx.amount_in_cents.abs > subaccount.balance_in_cents
          li =
            subaccount.ledger_items.create(
              source: tx,
              credit_amount_in_cents: 0,
              debit_amount_in_cents: tx.amount_in_cents.abs,
              ending_balance_in_cents:
                subaccount.reload.balance_in_cents - tx.amount_in_cents.abs
            )
        else
          li =
            subaccount.ledger_items.create(
              source: tx,
              credit_amount_in_cents: tx.amount_in_cents.abs,
              debit_amount_in_cents: 0,
              ending_balance_in_cents:
                subaccount.reload.balance_in_cents + tx.amount_in_cents.abs
            )
        end

        if li.persisted?
          begin
            tx.update(
              subaccount_id: subaccount.id,
              applied_rule_ids:
                (tx.applied_rule_ids.map(&:to_i) + [rule.id]).uniq.compact
            )
          rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
            li.destroy
          end
        else
          false
        end
      end
    end
  end
end
