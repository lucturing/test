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

  # Only transfers from a counterparty with high risk, ignore internal ach
  # books, and any ACH to a counterparty (paysomeone)
  def requires_high_risk_limitations?
    return false if ENV['DISABLE_CP_RISK_GATE'] == 'true'
    return false unless subject_to_transfer_limit?
    from.is_a?(Counterparty) && from.high_risk?
  end

  def validate_counterparty_risk_limitations
    return unless requires_high_risk_limitations?

    # if this transfer exceeds the risk level limit (separate from account level limits)
    # then stop the transfer.
    if amount_in_cents > Transfer::HIGH_RISK_ACH_LIMIT_IN_CENTS
      @errors << {
        field: 'amount_in_cents',
        error:
          "This transfer will exceed your limit on #{limit_check_date.strftime('%B %e')}"
      }
    end

    # Get the most recent (by process on) transfer that is from the same source
    # should include any that are hold, pending, or sent. disregard canceled, returned or error
    last_sibling_transfer =
      Transfer
        .where(from: from)
        .where.not(
          status: [
            Transfer::CANCELED_STATUS,
            Transfer::ERRORED_STATUS,
            Transfer::RETURNED_STATUS
          ]
        )
        .order(:process_on)
        .last

    # If there isnt a sibling to this transfer, no need to validate date velocity
    return unless last_sibling_transfer.present?

    # in order of importance - if its sent & cleared takes priority
    # if its not cleared, then when the completion estimate is expected
    # if completion estimate isnt set for some reason, fall back to process on date
    date_to_factor =
      last_sibling_transfer.transaction_appeared_at ||
        last_sibling_transfer.completion_estimate ||
        last_sibling_transfer.process_on

    # the first day a subsequent transfer can be scheduled
    next_eligible_date =
      BankingDaysFrom.new(
        from: date_to_factor,
        days_to_add: Counterparties::RiskUpdater::XFER_DAYS_AGO * -1,
        historical: true
      ).calculate

    # if this transfers process on date (adjusted to business day) is before the
    # next eligibility date, raise an error.
    if limit_check_date < next_eligible_date
      @errors << {
        field: 'amount_in_cents',
        error:
          "Sorry, your linked #{from.nickname || ''} account cannot be used for another transfer until #{next_eligible_date ? next_eligible_date.strftime('%B %e') : 'a future date'}. Please contact your Concierge for more information."
      }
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
    if obj.internal_book? || (obj.bypass_ach_limit? && obj.internal_ach?)
      return false
    end
    if obj.external_book?
      return false if user.id.in?(from.user_ids) && user.id.in?(to.user_ids)
    end
    return true
  end

  def from_balance_in_cents
    @from_balance_in_cents ||=
      if from.is_a?(Account)
        bal_presenter = Accounts::BalancePresenter.new(account: from)
        if include_full_available_account_balance
          bal_presenter.balance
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
