module RecurringTransfers
  class Creator
    include ::TransferrableDisbursements
    include ::TransferrableLookup
    include ::TransferrableValidations
    include ::SchedulingValidations

    attr_reader :data, :user, :obj, :errors, :no_notify, :bill_info_notification

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             :include_full_available_account_balance,
             to: :data

    alias recurring_transfer obj

    def initialize(data:, user:, no_notify: false)
      @data = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @no_notify = no_notify
      @errors = []
      build
      self
    end

    def build
      attrs = data.to_h.except(:disbursements)
      attrs[:starts_at] =
        attrs[:starts_at] ? DateTime.parse(attrs[:starts_at]) : Time.now.utc
      @obj = RecurringTransfer.new(attrs)
      @obj.frequency = obj.frequency&.downcase
      @obj.ensure_account_id_is_set
    end

    def create
      validate_from
      validate_to
      validate_frequency
      validate_schedule
      return if errors.present?
      validate_amount

      if errors.empty?
        validate_conflicts unless obj.internal_book? || obj.external_book?
        return obj unless errors.empty?

        obj.save if obj.valid?

        if !obj.persisted?
          obj
            .errors
            .messages
            .map do |attr, value|
              @errors << { field: attr.to_s, error: value.join(', ') }
            end
        else
          create_disbursements
          obj.reload
          obj.transfers.first.ensure_disbursements if obj.disbursements.present?

          if obj.internal_book? && obj.starts_at <= Time.now.utc
            handle_instant_book_processing
          end

          # issue cards
          if from_type == 'Counterparty'
            account = obj.account
            if !account.cards_issued? &&
                 account.eligible_for_automatic_card_issuance?
              account.issue_cards
            end
            unless account.first_transfer_scheduled_at
              account.update(first_transfer_scheduled_at: Time.current)
            end
          end

          partners = obj.account.users.reject { |u| obj.creator.id == u.id }

          if !no_notify && !partners.empty? &&
               (from_type == 'Goal' || to_type == 'Goal')
            partners.map do |partner|
              ActivityEvent.create(
                event: Activity::Goals::RecurringTransferCreated::EVENT,
                user: partner,
                meta: {
                  id: to_type == 'Goal' ? to_id : from_id,
                  recurring_transfer_id: obj.id
                }
              )
            end
          end
        end
      end
      obj
    end

    def handle_instant_book_processing
      return unless obj.internal_book?
      first_xfer = obj.reload.transfers.first
      return unless first_xfer && first_xfer.can_process_now?
      Transfers::Processor.new(transfer: first_xfer).process
    rescue FailedTransferError => e
      @errors << { field: 'from', error: e.message }
    rescue InsufficientGoalFundsError => e
      @errors << { field: 'amountInCents', error: e.message }
    end
  end
end
