module Limits
  class Checker
    include ApplicationHelper

    attr_reader :from,
                :to,
                :limit_type,
                :date,
                :amount_in_cents,
                :errors,
                :process_now,
                :include_full_available_account_balance,
                :obj_id_being_edited,
                :user

    def initialize(
      from:,
      to: nil,
      limit_type:,
      date: Date.current,
      amount_in_cents:,
      process_now:,
      include_full_available_account_balance: false,
      obj_id_being_edited: nil,
      user: nil
    )
      @from = from
      @to = to
      @limit_type = limit_type
      @amount_in_cents = amount_in_cents
      @date = date
      @process_now = process_now
      @include_full_available_account_balance =
        include_full_available_account_balance
      @obj_id_being_edited = obj_id_being_edited
      @user = user
      @errors = []
      validate
    end

    def validate
      return if limit_type.in?(LimitRestriction::UNLIMITED_LIMIT_TYPES)
      if limit_type.to_s.in?(LimitRestriction::LIMITED_LIMIT_TYPES)
        send("validate_#{limit_type}")
      else
        @errors << { limit_type: 'Is not able to be checked' }
      end
    end

    def insufficient_funds?
      errors.include?({ amount_in_cents: nsf_copy })
    end

    def velocity_obj
      case limit_type
      when LimitRestriction::WIRE_KEY
        Velocities::Wire
      when LimitRestriction::MRDC_KEY
        Velocities::Mrdc
      when LimitRestriction::ACH_CREDIT_KEY
        Velocities::AchCredit
      when LimitRestriction::ACH_DEBIT_KEY
        Velocities::AchDebit
      when LimitRestriction::ASTRA_ACH_CREDIT_KEY
        Velocities::AstraAchCredit
      when LimitRestriction::ASTRA_ACH_DEBIT_KEY
        Velocities::AstraAchDebit
      when LimitRestriction::CHECK_ISSUE_KEY
        Velocities::CheckIssue
      when LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
        Velocities::AutomationAchCredit
      when LimitRestriction::ZETA_PAY_KEY
        Velocities::ZetaPay
      end.new(
        account: fake.account,
        from: from,
        process_now: process_now,
        ignored_object_ids: [obj_id_being_edited],
        include_full_available_account_balance:
          include_full_available_account_balance,
        user: user
      )
    end

    def validate_check_issue
      if from.is_a?(Counterparty)
        @errors << {
          from_id: 'Checks can only be issued from your Zeta account.'
        }
      end

      return if errors.present?

      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.include?(velocity_obj.class::NSF)
        @errors << { amount_in_cents: nsf_copy }
      elsif issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your check-issuing limit for #{nice_date}."
        }
      end
    end

    def validate_wire
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.include?(velocity_obj.class::NSF)
        @errors << { amount_in_cents: nsf_copy }
      elsif issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your wire limit for #{nice_date}."
        }
      end
    end

    def validate_mrdc
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.created_at.to_date
        )
      if issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your check deposit limit for #{nice_date}."
        }
      end
    end

    def validate_ach_credit
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your outgoing transfer limit for #{nice_date}."
        }
      end
    end

    def validate_ach_debit
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your incoming transfer limit for #{nice_date}."
        }
      end
    end

    def validate_astra_ach_credit
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your outgoing transfer limit for #{nice_date}."
        }
      end
    end

    def validate_astra_ach_debit
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your incoming transfer limit for #{nice_date}."
        }
      end
    end

    def validate_automation_ach_credit
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.present?
        key =
          issues
            .flat_map(&:keys)
            .filter { |k| k.in?(%i[day week month]) }
            .sort
            .first

        if key.present?
          # From must be an account for automation ACH credit
          limit =
            from
              .limit_restrictions
              .find_by(period: key, limit_type: limit_type)
              &.amount_in_cents
          @errors << {
            amount_in_cents:
              "Sorry, this is over your automation transfer limit of #{cents_to_dollars_string(limit)}."
          }
        else
          @errors << {
            amount_in_cents:
              "Sorry, this is over your automation transfer limit for #{nice_date}."
          }
        end
      end
    end

    def validate_zeta_pay
      issues =
        velocity_obj.validate_amount(
          amount_in_cents: fake.amount_in_cents,
          process_on: fake.process_on
        )
      if issues.present?
        @errors << {
          amount_in_cents:
            "Sorry, this is over your Zeta Pay limit for #{nice_date}."
        }
      end
    end

    private

    def nsf_copy
      "#{include_full_available_account_balance ? 'Your account' : from.nickname} balance is #{
        cents_to_dollars_string(available_from_balance)
      }, and is not enough to send this #{payment_method} today."
    end

    def payment_method
      case fake.provider
      when Transfer::CHECK_ISSUE_KEY
        'check'
      when Transfer::ACH_KEY
        'ACH transfer'
      when Transfer::ASTRA_KEY
        'Astra transfer'
      when Transfer::WIRE_KEY
        'wire transfer'
      else
        'transfer'
      end
    end

    def fake
      @fake ||=
        if limit_type == 'mrdc'
          CheckDeposit.new(
            account: from.is_a?(Account) ? from : from.account,
            amount_in_cents: amount_in_cents,
            created_at: date
          )
        else
          Transfer
            .new(
              from: from,
              to: to,
              amount_in_cents: amount_in_cents,
              process_on: date
            )
            .tap do |xfer|
              xfer.ensure_account_id_is_set
              xfer.ensure_provider_and_limit
            end
        end
    end

    def nice_date
      @nice_date ||= date.strftime('%m/%d/%Y')
    end

    def available_from_balance
      @available_from_balance ||=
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
  end
end
