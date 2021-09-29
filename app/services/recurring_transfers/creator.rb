module RecurringTransfers
  class Creator
    include ::TransferrableDisbursements
    include ::TransferrableLookup
    include ::TransferrableValidations
    include ::SchedulingValidations

    attr_reader :data, :user, :obj, :errors, :no_notify, :bill_info_notification

    delegate :from_id, :from_type, :to_id, :to_type, :amount_in_cents, to: :data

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
      validate_schedule
      validate_crossbank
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
            if to_type == 'Account'
              obj.to.issue_cards unless obj.to.cards_issued?
            elsif to_type == 'Goal'
              account = obj.creator.accounts.last
              account.issue_cards unless account.cards_issued?
            end
          end

          if !no_notify && obj.creator.partner &&
               (from_type == 'Goal' || to_type == 'Goal')
            ActivityEvent.create(
              event: Activity::Goals::RecurringTransferCreated::EVENT,
              user: obj.creator.partner,
              meta: {
                id: to_type == 'Goal' ? to_id : from_id,
                recurring_transfer_id: obj.id
              }
            )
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
