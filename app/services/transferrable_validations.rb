module TransferrableValidations
  include ApplicationHelper

  OBJ_TYPE_ERRORS = {
    from_id: {
      field: 'from_id',
      error: 'could not be found'
    },
    from_type: {
      field: 'from_type',
      error: 'is not valid for transfers'
    },
    to_id: {
      field: 'to_id',
      error: 'could not be found'
    },
    to_type: {
      field: 'to_type',
      error: 'is not valid for transfers'
    }
  }

  def validate_from
    if valid_type(type: from_type)
      unless obj_for_type(type: from_type, id: from_id).present?
        @errors << OBJ_TYPE_ERRORS[:from_id]
      end
    else
      @errors << OBJ_TYPE_ERRORS[:from_type]
    end
    if from_type == 'Counterparty' && from&.context == 'paysomeone'
      @errors << {
        field: 'from_type',
        error: "Sorry, you can't pull funds from that account"
      }
    end
  end

  def validate_to
    if valid_type(type: to_type)
      unless obj_for_type(type: to_type, id: to_id).present?
        @errors << OBJ_TYPE_ERRORS[:to_id]
      end
    else
      @errors << OBJ_TYPE_ERRORS[:to_type]
    end
  end

  def validate_crossbank
    return if from_type == 'Counterparty' || to_type == 'Counterparty'

    return if from_type == 'Account' && to_type == 'Account'
    xfer_type =
      if from.is_a?(Account) && to.is_a?(Subaccount)
        :account_to_subaccount
      elsif from.is_a?(Subaccount) && to.is_a?(Account)
        :subaccount_to_account
      elsif from.is_a?(Subaccount) && to.is_a?(Subaccount)
        :subaccount_to_subaccount
      end

    fallback_name = "that team's"
    from_team = from.team&.name || fallback_name
    to_team = to.team&.name || fallback_name

    if xfer_type == :account_to_subaccount
      return if from.id == to.account_id # allow account to its goals
      @errors << {
        field: 'from_id',
        error:
          "You can't transfer from #{from_team} ATS to #{to_team} #{friendly_to_type.pluralize}. Please change the account and try again."
      }
    elsif xfer_type == :subaccount_to_account
      return if from.account_id == to.id # allow goal to its parent account
      @errors << {
        field: 'from_id',
        error:
          "You can't transfer from #{from_team} #{friendly_from_type.pluralize} to #{to_team} ATS. Please change the account and try again."
      }
    elsif xfer_type == :subaccount_to_subaccount
      return if from.account_id == to.account_id # allow goal to goal on same account
      return if from.account.bank_client == to.account.bank_client # allow same-bank
      @errors << {
        field: 'from_id',
        error:
          "You can't transfer from #{from_team} #{friendly_from_type.pluralize} to #{to_team} #{friendly_to_type.pluralize}. Please change the account and try again."
      }
    end
  end

  def valid_type(type:)
    type.in? ::RecurringTransfer::VALID_RELATIONSHIP_CLASSES
  end

  def limit_checker
    @limit_checker ||=
      Limits::Checker.new(
        from: @obj.from,
        to: @obj.to,
        limit_type: @obj.limit_type,
        amount_in_cents: @obj.amount_in_cents,
        date: limit_check_date,
        process_now: @obj.respond_to?(:process_now) ? @obj.process_now : false
      )
  end

  def limit_check_date
    @limit_check_date ||=
      if @obj.respond_to?(:process_on)
        @obj.process_on
      else
        @obj.schedule_calc.list.first
      end
  end

  def validate_amount
    if amount_in_cents.nil?
      @errors << { field: 'amount_in_cents', error: "can't be nil" }
    elsif amount_in_cents.zero?
      @errors << { field: 'amount_in_cents', error: "can't be zero" }
    elsif amount_in_cents < 0
      @errors << {
        field: 'amount_in_cents',
        error: 'must be a positive integer'
      }
    elsif subject_to_transfer_limit?
      # NSF is handled below, ignoring here
      if !limit_checker.insufficient_funds? && limit_checker.errors.present?
        @errors << {
          field: 'amount_in_cents',
          error:
            "This transfer will exceed your limit on #{limit_check_date.strftime('%B %e')}. Either edit the amount or move it to another day."
        }
      end
    end
    if try(:process_now) && amount_in_cents > from_balance_in_cents
      @errors << {
        field: 'amount_in_cents',
        error:
          "#{from.nickname} balance is #{
            cents_to_dollars_string(from_balance_in_cents)
          }, and not enough for this transfer."
      }
    end
  end

  def validate_process_on
    @obj.process_on.present? && @obj.process_on >= Date.current
  end

  def validate_conflicts
    return unless subject_to_transfer_limit?
    obj.ensure_provider_and_limit unless obj.provider
    return unless obj.limit_type
    checker = Accounts::TransferConflictChecker.new(obj: obj)
    return true if checker.valid?
    first_conflict = checker.conflicts[0]
    @errors << { field: 'amount_in_cents', error: first_conflict.values.first }
  end

  def subject_to_transfer_limit?
    return false if obj.bypass_ach_limit? && obj.internal_ach?

    !obj.internal_book?
  end

  def from_balance_in_cents
    @from_balance_in_cents ||=
      if from.is_a?(Account)
        bal_presenter = Accounts::BalancePresenter.new(account: from)
        if include_smart_reserve_balance
          bal_presenter.checking_balance
        else
          bal_presenter.available_checking_balance
        end
      elsif from.is_a?(Subaccount)
        from.balance_in_cents
      else
        0
      end
  end

  def from
    from_type.constantize.find_by(id: from_id)
  end

  def to
    to_type.constantize.find_by(id: to_id)
  end

  private

  def friendly_from_type
    @friendly_from_type ||= from_type.for_user_messaging
  end

  def friendly_to_type
    @friendly_to_type ||= to_type.for_user_messaging
  end
end
