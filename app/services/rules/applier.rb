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
      when 'category', 'card_category'
        apply_category
      when 'spend_from_bill', 'spend_from_goal', 'spend_from_subaccount', 'card_spend_from_goal'
        apply_spend_from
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
            rule.update(deleted_at: Time.current)
          end
        end
      end
    end

    def apply_spend_from
      return false if tx.archived_at
      return false if tx.transfer&.involves_subaccount?
      return false if tx.check_deposit && tx.check_deposit.to.is_a?(Subaccount)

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
        elsif attribute == 'goal_id'
          unless tx.subaccount_id.present?
            apply_to_subaccount(subaccount_id: value)
          end
        elsif attribute == 'subaccount_id'
          # split bill vs goal
          obj = Subaccount.find_by(id: value)
          if obj.is_a?(BillReserve)
            apply_to_bill(bill_id: obj.bill_id)
          elsif obj
            apply_to_subaccount(subaccount_id: value)
          end
        end
      end
    end

    def apply_to_bill(bill_id:)
      if tx.bill_payment_id || tx.subaccount_id || tx.credit? ||
         tx.spend_from_editor_id
        return false
      end

      bill = Bill.find_by(id: bill_id, account: tx.account)
      return unless bill && bill.active?

      bp = Transactions::BillAssignment.new(transaction: tx,
                                            bill:).matching_payment
      return unless bp

      ActiveRecord::Base.transaction do
        tag_it = true
        if bill.manual_reserve? && bill.bill_reserve.active?
          editor = Transactions::Editor.new(tx:)

          # dont tag debit transactions to bill reserves with zero balance
          return if tx.debit? && bill.bill_reserve.balance_in_cents.zero?

          applied = editor.apply_to_subaccount(
            subaccount: bill.bill_reserve,
            allow_partial: true
          )

          unless applied
            ErrorLog.create(
              source: tx,
              location: "#{self.class}#apply_to_bill",
              data: {
                id: tx.id,
                subaccount_id: bill.bill_reserve.id,
                editor_errors: editor.errors
              },
              message:
                'Transaction was not assigned to the correct subaccount'
            )
            tag_it = false
          end
        end

        return unless tag_it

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
      if tx.subaccount_id || tx.bill_payment_id || tx.spend_from_editor_id ||
         tx.amount_in_cents >= 0
        return false
      end

      subaccount =
        Subaccount
        .where(creator_id: tx.account.user_ids)
        .find_by(id: subaccount_id)
      return unless subaccount && subaccount.active?

      li = nil

      ActiveRecord::Base.transaction do
        editor = Transactions::Editor.new(tx:)
        applied = editor.apply_to_subaccount(
          subaccount:,
          allow_partial: true
        )

        if applied
          begin
            tx.update(
              subaccount:, # be sure that its associated.
              applied_rule_ids:
                (tx.applied_rule_ids.map(&:to_i) + [rule.id]).uniq.compact
            )
          rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
            li.destroy
          end
        else
          ErrorLog.create(
            source: tx,
            location: "#{self.class}#apply_to_subaccount",
            data: {
              id: tx.id,
              subaccount_id: subaccount.id,
              editor_errors: editor.errors
            },
            message:
              'Transaction was not assigned to the correct subaccount'
          )
          false
        end
      end
    end
  end
end
