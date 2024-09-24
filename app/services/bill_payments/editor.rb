module BillPayments
  class Editor
    include ApplicationHelper
    attr_reader :errors,
                :bill_payment,
                :new_amount_in_cents,
                :new_due_date,
                :new_memo,
                :new_name,
                :new_status,
                :editor

    delegate :bill, :transfer, to: :bill_payment

    def initialize(
      bill_payment:,
      amount_in_cents: nil,
      due_date: nil,
      status: nil,
      memo: nil,
      name: nil,
      editor: ::Admin.system_account
    )
      @bill_payment = bill_payment
      @new_amount_in_cents = amount_in_cents
      @editor = editor || ::Admin.system_account
      @new_memo = memo
      @new_name = name
      @new_due_date = due_date
      @new_status = status
      @errors = []
    end

    def process
      validate
      return false unless errors.blank?

      update_params = {
        amount_in_cents: new_amount_in_cents,
        due_date: new_due_date,
        memo: new_memo.presence,
        status: new_status.presence,
        user_edited_amount:
          new_amount_in_cents.present? ? editor.is_a?(User) : nil,
        user_edited_due_date: new_due_date.present? ? editor.is_a?(User) : nil,
        user_edited_status: new_status.present? ? editor.is_a?(User) : bill_payment.user_edited_status
      }.compact

      sync_transfer if update_params.key?(:amount_in_cents)
      sync_bill if bill.present?

      bill_payment
        .update(update_params)
        .tap do |success|
          if success
            bill.create_upcoming_payments if update_params.key?(:status)
          else
            bill_payment.errors.each do |err|
              errors << ({ field: err.attribute, error: err.full_message })
            end
          end
        end
    end

    private

    def validate
      # Status can be changed if the bill payment is in an errored state (not
      # technically editable. Therefore if only status is being updated, no
      # need to validate anything else. BillPayment handles status validation
      if status_only_changing? && bill_payment.valid_status_change?(new_status)
        return true
      end

      unless bill_payment.reload.editable?
        errors << {
          field: 'id',
          error: 'This bill payment is no longer editable.'
        }
        return false
      end

      unless transfer&.reload.blank? || transfer.editable?
        errors << {
          field: 'id',
          error:
            'This bill payment is no longer editable - it has already been sent.'
        }
        return false
      end

      if status_changing?
        if bill_payment.trans.exists?
          errors << {
            field: 'status',
            error: 'Cannot change the status of a bill payment assigned to a transaction.'
          }
          return false
        end

        unless bill_payment.valid_status_change?(new_status)
          errors << {
            field: 'status',
            error: 'Cannot assign the bill payment an invalid status.'
          }
          return false
        end
      end

      if new_amount_in_cents.present? && new_amount_in_cents < 1
        errors << {
          field: 'amount_in_cents',
          error: 'Must be a positive amount.'
        }
        return false
      end

      if transfer.present? && amount_or_due_date_changing?
        if limit_checker.insufficient_funds?
          errors << {
            field: 'amount_in_cents',
            error:
              "Your current balance is #{cents_to_dollars_string(transfer.account.current_balance)}, and is not enough for this payment."
          }
        elsif limit_checker.errors.present?
          errors << {
            field: 'amount_in_cents',
            error:
              "This payment will exceed your limit for #{(new_due_date || bill_payment.due_date).strftime('%B %-d')}. Either edit the amount or move it to another day."
          }
        end
      end

      unless new_due_date.present? && new_due_date != bill_payment.due_date
        return
      end
      return unless new_due_date.before?(Date.current)

      errors << {
        field: 'due_date',
        error: 'Due date cannot be in the past.'
      }
    end

    def status_only_changing?
      status_changing? &&
        !bill_properties_changing? &&
        !amount_or_due_date_changing?
    end

    def amount_or_due_date_changing?
      (
        new_amount_in_cents.present? &&
          new_amount_in_cents != bill_payment.amount_in_cents
      ) || (new_due_date.present? && new_due_date != bill_payment.due_date)
    end

    def status_changing?
      new_status.present? && new_status != bill_payment.status
    end

    def bill_properties_changing?
      return false unless bill.present?

      (new_name.present? && new_name != bill.name) || (new_memo.present? && new_memo != bill.notes)
    end

    def sync_bill
      bill_params = {
        name: new_name.presence,
        notes: new_memo.presence
      }.compact

      bill.update(bill_params) if bill_params.present?
    end

    def sync_transfer
      valid_status_change = bill_payment.error? && status_only_changing? && bill_payment.valid_status_change?(new_status)
      if !valid_status_change && transfer.present? && !transfer.editable?
        errors << ({ field: 'new_amount_in_cents', error: <<~MSG.squish })
          Your auto-payment has already been#{' '}
          processed and cannot be edited at this time.
        MSG

        return false
      end

      transfer_in_sync =
        if bill.blank?
          true
        elsif bill.reload.autopay?
          create_related_transfer
        else
          cancel_related_transfer
        end

      return false unless transfer_in_sync

      transfer&.update(
        amount_in_cents: new_amount_in_cents || bill_payment.amount_in_cents,
        process_on: new_due_date || bill_payment.due_date,
        notes: new_memo.presence || transfer.notes
      )
      bill_payment.update(payable: bill&.autopay?)
    end

    def create_related_transfer
      return true if transfer.present?

      creator =
        ::BillPayments::RelatedTransferCreator.new(bill_payment:)
      creator.process
      @errors += creator.errors if creator.errors.present?
    end

    def cancel_related_transfer
      return true if transfer.blank?

      if transfer.status != Transfer::CANCELED_STATUS
        transfer.cancel!(
          by_user: editor.present?,
          error_message: 'This bill payment has been canceled.'
        )
      end

      transfer.reload.status == Transfer::CANCELED_STATUS
    end

    def limit_checker
      @limit_checker ||=
        Limits::Checker.new(
          from: bill.from,
          to: bill.counterparty,
          limit_type:
            if bill&.counterparty&.ach?
              LimitRestriction::ACH_CREDIT_KEY
            elsif bill&.counterparty&.check?
              LimitRestriction::CHECK_ISSUE_KEY
            else
              'unknown'
            end,
          date: new_due_date || bill_payment.due_date,
          process_now: false,
          amount_in_cents: new_amount_in_cents || bill_payment.amount_in_cents,
          obj_id_being_edited: transfer&.id
        )
    end
  end
end
