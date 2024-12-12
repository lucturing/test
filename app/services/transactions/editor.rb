module Transactions
  class Editor
    attr_reader :tx,
                :params,
                :errors,
                :editor,
                :legacy_for_goal,
                :allow_partial_tagging

    def initialize(tx:,
                   params: {},
                   editor: nil,
                   legacy_for_goal: false,
                   allow_partial_tagging: false)

      @tx = tx
      @params = OpenStruct.new(params)
      @editor = editor
      @legacy_for_goal = legacy_for_goal
      @allow_partial_tagging = allow_partial_tagging
      @errors = []
    end

    def process
      update_name if params.name&.present?
      update_category if params.category_id
      clear_bill_payment if params.clear_bill_payment
      clear_subaccount if params.clear_subaccount
      unless params.bill_payment_id || params.goal_id || params.subaccount_id
        return
      end

      handle_spent_from
    end

    def update_name
      tx.update(name: params.name, name_editor_id: editor&.id)
    end

    def update_category
      requested_category =
        Category.for_user(editor || tx.account.owners.first).find_by(id: params.category_id)

      return false unless requested_category.present?

      new_category =
        if tx.account.team.id == requested_category.team_id
          requested_category
        else
          tx.account.team.new_or_existing_category(
            name: requested_category.name,
            grouping: requested_category.grouping,
            custom: requested_category.custom
          )
        end
      return false unless new_category&.persisted?

      tx.update(category: new_category, category_editor_id: editor&.id)

      applied_rule =
        tx.applied_rules.where(rule_type: %w[category card_category]).first
      unless applied_rule && applied_rule.result_object&.id != new_category.id
        return
      end

      tx.remove_rule(applied_rule)
    end

    def clear_subaccount
      unless tx.subaccount && revert_from_subaccount(subaccount: tx.subaccount)
        return
      end

      tx.update(spend_from_editor: editor) if editor
      applied_rule = tx.applied_rules.find_by(rule_type: %w[spend_from_goal
                                                            spend_from_subaccount
                                                            spend_from_bill])
      tx.remove_rule(applied_rule) if applied_rule
    end

    def clear_bill_payment
      return if tx.reload.bill_payment.blank?

      if tx.bill_payment.paid?
        @errors << {
          field: 'bill_payment_id',
          error:
            'This transaction cannot be unassociated from a directly paid bill payment.'
        }
      else
        ActiveRecord::Base.transaction do
          if tx.bill_payment.reload.trans.where.not(id: tx.id).empty?
            tx.bill_payment.update(transaction_appeared_at: nil)
          end
          tx.update(bill_payment_id: nil, spend_from_editor: editor)
        end

        if tx.subaccount&.active?
          revert_from_subaccount(subaccount: tx.subaccount)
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
      subaccount_to_payment = tx.subaccount_id && params.bill_payment_id
      payment_to_subaccount = tx.bill_payment_id && params.subaccount_id

      too_much_spend_from = params.bill_payment_id && params.subaccount_id
      if too_much_spend_from && !new_subaccount.is_a?(BillReserve)
        @errors << {
          field: 'bill_payment_id',
          error:
            "A transaction can't belong to both a #{new_subaccount_type} and a bill payment"
        }
      elsif subaccount_swap
        handle_subaccount_swap
      elsif payment_swap
        handle_payment_swap
      elsif subaccount_to_payment
        handle_subaccount_to_payment_swap
      elsif payment_to_subaccount
        handle_payment_to_subaccount_swap
      elsif !tx.bill_payment_id && params.bill_payment_id
        # must be before subaccount
        handle_new_payment_assignment
      elsif !tx.subaccount_id && params.subaccount_id
        handle_new_subaccount_assignment
      elsif params.envelope_amount_in_cents != tx.envelope_amount_in_cents
        handle_envelope_amount_change
      end
      tx.update(spend_from_editor: editor)
    end

    def validate_new_subaccount
      if tx.credit?
        @errors << {
          field: 'id',
          error:
            "Credit transactions can't be applied directly to a #{new_subaccount_type}. Please transfer funds instead."
        }
      end
      unless new_subaccount
        @errors << {
          field: new_subaccount_id_field,
          error: "That #{new_subaccount_type} could not be found"
        }
      end
      return if @errors.present?

      return if new_subaccount.active?

      @errors << {
        field: new_subaccount_id_field,
        error: "That #{new_subaccount_type} has been archived"
      }
    end

    def handle_new_subaccount_assignment
      validate_new_subaccount
      return false if @errors.present?

      apply_to_subaccount(
        subaccount: new_subaccount,
        envelope_amount_in_cents: params.envelope_amount_in_cents
      )
    end

    def handle_subaccount_swap
      validate_new_subaccount
      return false if @errors.present?

      if tx.subaccount.active?
        ActiveRecord::Base.transaction do
          if revert_from_subaccount(subaccount: tx.subaccount)
            apply_to_subaccount(
              subaccount: new_subaccount,
              envelope_amount_in_cents: params.envelope_amount_in_cents
            )
          end
        end
      else
        apply_to_subaccount(subaccount: new_subaccount,
                            envelope_amount_in_cents: params.envelope_amount_in_cents)
      end

      applied_rule = tx.applied_rules.find_by(rule_type: %w[spend_from_goal
                                                            spend_from_subaccount])
      unless applied_rule && applied_rule.result_object&.id != new_subaccount.id
        return
      end

      tx.remove_rule(applied_rule)
    end

    # subaccount isnt changing but contribution amount is.
    def handle_envelope_amount_change
      subaccount = tx.subaccount.reload
      old_amt = tx.envelope_amount_in_cents
      new_amt = params.envelope_amount_in_cents
      return unless tx.subaccount.active?

      ActiveRecord::Base.transaction do
        if new_amt < 0
          # this is a debit
          if new_amt.abs > old_amt.abs
            # we are going to debit more so need to balance check
            if subaccount.balance_in_cents < (new_amt.abs - old_amt.abs)
              # there arent enough funds in the subaccount to cover the change.
              @errors << {
                field: 'envelope_amount_in_cents',
                error: 'This subaccount does not have enough funds to cover the change.'
              }
              return
            end
          else
            # we are debiting less so its not an issue on balance check.
          end
        else
          # its a zero-amount or a credit so no need to balance check.
        end

        if revert_from_subaccount(subaccount:)
          if new_amt.zero?
            # no need to apply a new amount - we're just unassigning.
            return
          end

          apply_to_subaccount(
            subaccount:,
            envelope_amount_in_cents: params.envelope_amount_in_cents
          )
        end
      end
    end

    def revert_from_subaccount(subaccount:)
      allowed = if tx.transfer_id
                  false
                elsif tx.check_deposit_id
                  # because of the incremental release cycle it has to revert
                  # # need this case above credit? below.
                  true
                elsif tx.credit?
                  # $0 amounts are allowed to revert their prior amounts
                  tx.amount_in_cents.zero?
                else
                  true
                end

      unless allowed
        existing_type = tx.subaccount&.type&.for_user_messaging || 'subaccount'
        @errors << {
          field: new_subaccount_id_field,
          error:
            "You can't unassociate from that #{existing_type}. This transaction is from a transfer to that #{existing_type}."
        }
        return false
      end

      reverter =
        Transactions::SubaccountAdjuster.new(tx:, subaccount: tx.subaccount)
      reverter.revert

      if reverter.errors.present?
        handle_adjuster_error(reverter)
        false
      else
        true
      end
    end

    def apply_to_subaccount(
      subaccount:,
      envelope_amount_in_cents: nil,
      allow_partial: allow_partial_tagging,
      bypass_association_check: false
    )
      applier =
        Transactions::SubaccountAdjuster.new(tx:, subaccount:)
      amt = envelope_amount_in_cents || tx.amount_in_cents

      # only allow partials on debits.
      if amt < 0 && (subaccount.balance_in_cents < amt.abs && allow_partial)
        # use whatever is left in the subaccount allowing splitting.
        amt = subaccount.balance_in_cents * -1 # (debit amount)
      end

      applier.apply(envelope_amount_in_cents: amt,
                    bypass_association_check:,
                    allow_credit: true)
      if applier.errors.present?
        handle_adjuster_error(applier)
        false
      else
        true
      end
    end

    def new_subaccount
      return nil unless params.subaccount_id

      @subaccount ||= tx.account.subaccounts.find_by(id: params.subaccount_id)
    end

    def new_payment
      return nil unless params.bill_payment_id

      @bill_payment ||=
        BillPayment.find_by(
          account: tx.account,
          id: params.bill_payment_id
        )
    end

    def handle_new_payment_assignment
      validate_new_payment
      return false if @errors.present?

      ActiveRecord::Base.transaction do
        tag_it = true
        bill = new_payment.bill

        if bill&.manual_reserve? && bill&.bill_reserve&.active?
          applied = apply_to_subaccount(
            subaccount: bill.bill_reserve,
            envelope_amount_in_cents: params.envelope_amount_in_cents || tx.amount_in_cents
          )
          # if we couldnt apply to the flex reserve account, dont tag the trans to the payment
          return unless applied
        end

        if tx.update(bill_payment_id: new_payment.id) && !new_payment.transaction_appeared_at?
          new_payment.update(transaction_appeared_at: tx.occurred_at)
          new_payment.bill.create_upcoming_payments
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

      if tx.subaccount&.active?
        revert_from_subaccount(subaccount: tx.subaccount)
      end

      if tx.bill_payment.reload.trans.where.not(id: tx.id).empty?
        tx.bill_payment.update(transaction_appeared_at: nil)
      end
      handle_new_payment_assignment

      applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_bill')
      unless applied_rule && applied_rule.result_object&.id != new_payment.bill.id
        return
      end

      tx.remove_rule(applied_rule)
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

      return unless new_payment.payable? && new_payment.paid?

      @errors << {
        field: 'bill_payment_id',
        error:
          'That payment was directly paid and cannot be associated manually'
      }
    end

    def handle_subaccount_to_payment_swap
      validate_new_payment
      return false if @errors.present?

      ActiveRecord::Base.transaction do
        if revert_from_subaccount(subaccount: tx.goal)
          handle_new_payment_assignment
        end
      end

      applied_rule = tx.applied_rules.find_by(rule_type: %w[spend_from_goal
                                                            spend_from_subaccount])
      tx.remove_rule(applied_rule) if applied_rule
    end

    def handle_payment_to_subaccount_swap
      validate_new_subaccount
      return false if @errors.present?

      ActiveRecord::Base.transaction do
        update_bp_timestamp =
          tx.bill_payment.reload.trans.where.not(id: tx.id).exists? ||
          tx.bill_payment.update(transaction_appeared_at: nil)
        if update_bp_timestamp && tx.update(bill_payment_id: nil)
          apply_to_subaccount(subaccount: new_subaccount)
        end
      end
      applied_rule = tx.applied_rules.find_by(rule_type: 'spend_from_bill')
      tx.remove_rule(applied_rule) if applied_rule
    end

    def new_subaccount_type
      return 'goal' if legacy_for_goal

      new_subaccount&.type&.for_user_messaging || 'subaccount'
    end

    def new_subaccount_id_field
      return 'goal_id' if legacy_for_goal

      'subaccount_id'
    end

    def handle_adjuster_error(adjuster)
      adjuster.errors.each do |error|
        if error.is_a?(Hash)
          error.each { |key, value| @errors << { field: key, error: value } }
        else
          @errors << error
        end
      end
    end
  end
end
