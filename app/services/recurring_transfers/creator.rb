module RecurringTransfers
  class Creator
    include ::TransferrableLookup
    include ::TransferrableValidations

    attr_reader :data_obj,
                :user,
                :obj,
                :errors,
                :no_notify,
                :bill_info_notification

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             to: :data_obj

    alias recurring_transfer obj

    def initialize(
      data:, user:, no_notify: false, bill_info_notification: false
    )
      @data_obj = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @no_notify = no_notify
      @bill_info_notification = bill_info_notification
      @errors = []
      build
      self
    end

    def build
      attrs = data_obj.to_h
      attrs[:starts_at] = DateTime.parse(attrs[:starts_at]) if attrs[:starts_at]
      @obj = RecurringTransfer.new(attrs)
      @obj.frequency = obj.frequency&.downcase
    end

    def create
      validate_from
      validate_to
      validate_schedule
      validate_amount

      if errors.empty?
        validate_conflicts unless obj.book?
        return obj unless errors.empty?

        if (from_type == 'Goal' || to_type == 'Goal')
          obj.skip_notification = true
        end
        obj.save if obj.valid?

        if !obj.persisted?
          obj.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        else
          if bill_info_notification &&
               RecurringTransfer.where(
                 creator: [obj.creator, obj.creator.partner].compact
               ).empty?
            ActivityEvent.create(
              event: Activity::Transfers::BillInfoTransferCreated::EVENT,
              user: obj.creator.partner,
              meta: { id: obj.id }
            )
          elsif !no_notify && obj.creator.partner &&
                (from_type == 'Goal' || to_type == 'Goal')
            goal_id = from_type == 'Goal' ? from_id : to_id
            ActivityEvent.create(
              event: Activity::Goals::RecurringTransferCreated::EVENT,
              user: obj.creator.partner,
              meta: { id: goal_id }
            )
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
        end
      end
      obj
    end
  end
end
