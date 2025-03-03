module TransferrableValidations
  include ApplicationHelper

  PIERMONT_ROUTING_NUMBER = '026015053'.freeze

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
      unless obj_for_type(
        type: from_type,
        id: from_id,
        direction: :from,
        is_automation: false
      ).present?
        @errors << OBJ_TYPE_ERRORS[:from_id]
      end
    else
      @errors << OBJ_TYPE_ERRORS[:from_type]
    end
    return unless from_type == 'Counterparty' && from&.context == 'paysomeone'

    @errors << {
      field: 'from_type',
      error: "Sorry, you can't pull funds from that account"
    }
  end

  def validate_to
    if valid_type(type: to_type)
      unless obj_for_type(
        type: to_type,
        id: to_id,
        direction: :to,
        is_automation:
          begin
            transfer ? transfer.source.is_a?(AutomationInstance) : false
          rescue NameError
            false
          end
      ).present?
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

  def validate_astra_card
    if @obj.astra_withdrawal?
      fee =
        if try(:astra_withdrawal_fee_eligible?)
          InternalAdjustments::ChargeCreator.new(source: @obj).chargable_amount
        else
          0
        end
      if amount_in_cents + fee < Transfer::ASTRA_WITHDRAWAL_MINIMUM
        @errors << {
          field: 'amount_in_cents',
          error:
            "Minimum transfer amount is #{cents_to_dollars_string(Transfer::ASTRA_WITHDRAWAL_MINIMUM)}"
        }
      elsif to.astra_status != Astra::Utils::ACTIVE_CARD_STATUS
        @errors << {
          field: 'to_id',
          error:
            'This card has not yet been approved for Instant Transfers. Please try again in a few hours.'
        }
      end

      if @obj.astra_deposit?
        # check utilization
        day_util = Cards::UtilizationQuery.new(card: to,
                                               base_date: limit_check_date)
        if day_util.remaining_velocity < amount_in_cents
          @errors << {
            field: 'amount_in_cents',
            error: "This transfer will exceed your card limit on #{limit_check_date.strftime('%B %-d')}. Either edit the amount or move it to another day."
          }
        end

        if to.limit_restrictions.find_by(period: LimitRestriction::PERIOD_MONTH)
          month_util = Cards::UtilizationQuery.new(card: to,
                                                   base_date: limit_check_date,
                                                   period: LimitRestriction::PERIOD_MONTH)
          if month_util.remaining_velocity < amount_in_cents
            @errors << {
              field: 'amount_in_cents',
              error: "This transfer will exceed your card limit on #{limit_check_date.strftime('%B %-d')}. Either edit the amount or move it to another day."
            }
          end
        end
      end
    end

    return unless @obj.astra_deposit?

    if amount_in_cents < Transfer::ASTRA_DEPOSIT_MINIMUM
      @errors << {
        field: 'amount_in_cents',
        error:
          "Minimum transfer amount is #{cents_to_dollars_string(Transfer::ASTRA_DEPOSIT_MINIMUM)}"
      }
    elsif from.astra_status != Astra::Utils::ACTIVE_CARD_STATUS
      @errors << {
        field: 'from_id',
        error:
          'This card has not yet been approved for Instant Transfers. Please try again in a few hours.'
      }
    end
  end

  def validate_counterparty_risk_limitations
    # Piermont's ACH processing issues between their own fintechs have caused significant loss for
    # Zeta, so we're blocking all ACH pulls from Piermont accounts for now regardless of risk score
    if from.is_a?(Counterparty) &&
       from.cached_routing_number == PIERMONT_ROUTING_NUMBER
      @errors << {
        field: 'amount_in_cents',
        error:
          'Incoming transfers from this linked account are not supported. To transfer into Zeta, log in to the other institution to create the transfer.'
      }
      return
    end

    return unless requires_high_risk_limitations?

    # stop microdeposit counterparty ach_pulls
    if from.plaid_institution_id.nil? && from.astra_id.nil?
      @errors << {
        field: 'amount_in_cents',
        error:
          'Linked account is not fully supported by the Plaid network. To transfer into Zeta, log in to the other institution to create the transfer.'
      }
      return
    end

    # if this transfer exceeds the risk level limit (separate from account level limits)
    # then stop the transfer.
    if amount_in_cents > Transfer::HIGH_RISK_ACH_LIMIT_IN_CENTS
      @errors << {
        field: 'amount_in_cents',
        error:
          "This transfer will exceed your limit on #{limit_check_date.strftime('%B %-d')}. Please contact your Concierge for more information."
      }
      return
    end

    back_date =
      BankingDaysFrom.new(
        from: process_on.to_date,
        days_to_add: Counterparties::RiskUpdater::XFER_DAYS_AGO,
        historical: true
      ).calculate

    # Get the xfers in range that are from high risk sources
    # disregard canceled, returned or error
    high_risk_xfers =
      Transfer
      .where(
        from:
          from.creator.counterparties.high_risk.where.not(context: 'astra')
      )
      .where(process_on: 1.month.ago..Date.today)
      .where.not(
        status: [
          Transfer::CANCELED_STATUS,
          Transfer::ERRORED_STATUS,
          Transfer::RETURNED_STATUS
        ]
      )
      .select do |xfer|
        [
          xfer.transaction_appeared_at&.to_date,
          xfer.completion_estimate&.to_date,
          xfer.processed_at&.to_date
        ].compact.max >= back_date
      end

    # If there isnt a sibling to this transfer, no need to validate date velocity
    return unless high_risk_xfers.present?

    last_sibling_transfer = high_risk_xfers.sort_by(&:process_on).last

    # in order of importance - if its sent & cleared takes priority
    # if its not cleared, then when the completion estimate is expected
    # if completion estimate isnt set for some reason, fall back to process on date
    date_to_factor =
      last_sibling_transfer.transaction_appeared_at ||
      last_sibling_transfer.completion_estimate ||
      last_sibling_transfer.process_on

    # needs to go + days into the future
    next_eligible_date =
      BankingDaysFrom.new(
        from: date_to_factor,
        days_to_add: Counterparties::RiskUpdater::XFER_DAYS_AGO * -1,
        historical: true
      ).calculate

    high_risk_sum = high_risk_xfers.sum(&:amount_in_cents)

    # if this transfers process on date (adjusted to business day) is before the
    # next eligibility date, raise an error.
    if (high_risk_sum + amount_in_cents) >
       Transfer::HIGH_RISK_ACH_LIMIT_IN_CENTS
      @errors << {
        field: 'amount_in_cents',
        error:
          "Sorry, your linked #{from.nickname || ''} account cannot be used for another transfer until #{next_eligible_date ? next_eligible_date.strftime('%B %-d') : 'a future date'}. Please contact your Concierge for more information."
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
    elsif amount_in_cents.negative?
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
            "This transfer will exceed your limit on #{limit_check_date.strftime('%B %-d')}. Either edit the amount or move it to another day."
        }
      end
    end
    if try(:fee_eligible?) &&
       # Bill payments are not checked for NSF - happens at processing
       !@obj.try(:from_bill_payment?)
      fee_amount =
        InternalAdjustments::ChargeCreator.new(source: @obj).chargable_amount
      if amount_in_cents + fee_amount > from_balance_in_cents
        @errors << {
          field: 'amount_in_cents',
          error:
            "#{from.nickname} balance is #{
              cents_to_dollars_string(from_balance_in_cents)
            }, and not enough for this transfer and its fee."
        }
      end
    elsif try(:process_now) &&
          # No balance check for astra deposits. Counterparty is a debit card
          !@obj.from.try(:astra?)
      if amount_in_cents > from_balance_in_cents
        @errors << {
          field: 'amount_in_cents',
          error:
            "#{from.nickname} balance is #{
              cents_to_dollars_string(from_balance_in_cents)
            }, and not enough for this transfer."
        }
      end
    end
  end

  def validate_process_on
    @obj.process_on.present? && @obj.process_on >= Date.current
  end

  def validate_conflicts
    return unless subject_to_transfer_limit?

    obj.ensure_provider_and_limit unless obj.provider
    return unless obj.limit_type

    checker = Accounts::TransferConflictChecker.new(obj:)
    return true if checker.valid?

    first_conflict = checker.conflicts[0]
    @errors << { field: 'amount_in_cents', error: first_conflict.values.first }
  end

  def subject_to_transfer_limit?
    if obj.internal_book? || (obj.bypass_ach_limit? && obj.internal_ach?)
      return false
    end

    if obj.external_book? && (user.id.in?(from.user_ids) && user.id.in?(to.user_ids))
      return false
    end

    true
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
