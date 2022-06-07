module Transactions
  class Editor
    attr_reader :tx, :params, :errors, :editor

    def initialize(tx:, params:, editor:)
      @tx = tx
      @params = OpenStruct.new(params)
      @editor = editor
      @errors = []
    end

    def process
      update_name if params.name&.present?
      update_category if params.category_id
      clear_bill_payment if params.clear_bill_payment
      clear_subaccount if params.clear_subaccount
      if params.bill_payment_id || params.subaccount_id || params.subaccount_id
        handle_spent_from
      end
    end

    def update_name
      tx.update(name: params.name, name_editor_id: editor.id)
    end

    def update_category
      new_category = editor.categories.find_by(id: params.category_id)
      return false unless new_category
      tx.update(category: new_category, category_editor_id: editor.id)
      applied_rule = tx.applied_rules.find_by(rule_type: 'category')
      if applied_rule && applied_rule.result_object&.id != new_category.id
        tx.remove_rule(applied_rule)
      end
    end

    def clear_subaccount
      if revert_from_goal(goal: tx.goal)
        tx.update(spend_from_editor: editor)
        applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_goal')
        tx.remove_rule(applied_rule) if applied_rule
      end
    end

    def clear_bill_payment
      if tx.bill_payment.paid?
        @errors << {
          field: 'bill_payment_id',
          error:
            'This transaction cannot be unassociated from a directly paid bill payment.'
        }
      else
        ActiveRecord::Base.transaction do
          tx.bill_payment.update(transaction_appeared_at: nil)
          tx.update(bill_payment_id: nil, spend_from_editor: editor)
        end
        applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_bill')
        tx.remove_rule(applied_rule) if applied_rule
      end
    end

    def handle_spent_from
      subaccount_swap =
        tx.subaccount_id && params.subaccount_id &&
          tx.subaccount_id != params.subaccount_id
      payment_swap =
        tx.bill_payment_id && params.bill_payment_id &&
          tx.bill_payment_id != params.bill_payment_id

      goal_to_payment = tx.subaccount_id && params.bill_payment_id
      payment_to_goal = tx.bill_payment_id && params.subaccount_id

      too_much_spend_from = params.bill_payment_id && params.subaccount_id
      if too_much_spend_from
        @errors << {
          field: 'bill_payment_id',
          error: "A transaction can't belong to both a goal and a bill payment"
        }
      elsif subaccount_swap
        handle_subaccount_swap
      elsif payment_swap
        handle_payment_swap
      elsif goal_to_payment
        handle_goal_to_payment_swap
      elsif payment_to_goal
        handle_payment_to_subaccount_swap
      elsif !tx.subaccount_id && params.subaccount_id
        handle_new_goal_assignment
      elsif !tx.bill_payment_id && params.bill_payment_id
        handle_new_payment_assignment
      end
      tx.update(spend_from_editor: editor)
    end

    def validate_new_goal
      if tx.credit?
        @errors << {
          field: 'id',
          error:
            "Credit transactions can't be applied directly to a goal. Please transfer funds instead."
        }
      end
      unless new_goal
        @errors << { field: 'goal_id', error: 'That goal could not be found' }
      end
      return if @errors.present?
      if !new_goal.active?
        @errors << { field: 'goal_id', error: 'That goal has been archived' }
      end
    end

    def handle_new_goal_assignment
      validate_new_goal
      return false if @errors.present?
      apply_to_goal(goal: new_goal)
    end

    def handle_subaccount_swap
      validate_new_goal
      return false if @errors.present?

      if tx.goal.active?
        ActiveRecord::Base.transaction do
          apply_to_goal(goal: new_goal) if revert_from_goal(goal: tx.goal)
        end
      else
        apply_to_goal(goal: new_goal)
      end
      applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_goal')
      if applied_rule && applied_rule.result_object&.id != new_goal.id
        tx.remove_rule(applied_rule)
      end
    end

    def revert_from_goal(goal:)
      if tx.transfer_id || tx.credit?
        @errors << {
          field: 'goal_id',
          error:
            "You can't unassociate from that goal. This transaction is from a transfer to that goal."
        }
        return false
      end
      reverter = Transactions::SubaccountAdjuster.new(tx: tx, goal: tx.goal)
      reverter.revert

      if reverter.errors.present?
        @errors << reverter.errors
        false
      else
        true
      end
    end

    def apply_to_goal(goal:)
      applier = Transactions::SubaccountAdjuster.new(tx: tx, goal: goal)
      applier.apply
      if applier.errors.present?
        @errors << applier.errors
        false
      else
        true
      end
    end

    def new_goal
      return nil unless params.subaccount_id
      @goal ||= editor.goals.find_by(id: params.subaccount_id)
    end

    def new_payment
      return nil unless params.bill_payment_id
      @bill_payment ||=
        BillPayment.find_by(
          account: editor.accounts,
          id: params.bill_payment_id
        )
    end

    def handle_new_payment_assignment
      validate_new_payment
      return false if @errors.present?

      ActiveRecord::Base.transaction do
        if tx.update(bill_payment_id: new_payment.id)
          new_payment.update(transaction_appeared_at: tx.occurred_at)
        end
      end
    end

    def handle_payment_swap
      validate_new_payment
      if tx.bill_payment.paid?
        @errors << {
          field: 'bill_payment_id',
          error:
            'This transaction cannot be unassociated from a directly paid bill payment.'
        }
      end
      return false if @errors.present?

      tx.bill_payment.update(transaction_appeared_at: nil)
      handle_new_payment_assignment

      applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_bill')
      if applied_rule && applied_rule.result_object&.id != new_payment.bill.id
        tx.remove_rule(applied_rule)
      end
    end

    def validate_new_payment
      if tx.credit?
        @errors << {
          field: 'id',
          error: "Credit transactions can't be applied to a bill payment."
        }
      end
      unless new_payment
        @errors << {
          field: 'bill_payment_id',
          error: 'That payment could not be found'
        }
      end
      return if @errors.present?
      if new_payment.trans.present?
        @errors << {
          field: 'bill_payment_id',
          error: 'That payment is already associated with a transaction'
        }
      end

      if new_payment.payable? && new_payment.paid?
        @errors << {
          field: 'bill_payment_id',
          error:
            'That payment was directly paid and cannot be associated manually'
        }
      end
    end

    def handle_goal_to_payment_swap
      validate_new_payment
      return false if @errors.present?

      ActiveRecord::Base.transaction do
        handle_new_payment_assignment if revert_from_goal(goal: tx.goal)
      end
      applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_goal')
      tx.remove_rule(applied_rule) if applied_rule
    end

    def handle_payment_to_subaccount_swap
      validate_new_goal
      return false if @errors.present?

      ActiveRecord::Base.transaction do
        if tx.bill_payment.update(transaction_appeared_at: nil)
          apply_to_goal(goal: new_goal) if tx.update(bill_payment_id: nil)
        end
      end
      applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_bill')
      tx.remove_rule(applied_rule) if applied_rule
    end
  end
end
